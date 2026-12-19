import json
import os
import boto3

cloudwatch = boto3.client("cloudwatch")
sns = boto3.client("sns")

SNS_TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]
THRESHOLD = float(os.environ.get("DISK_THRESHOLD_PCT", "85"))
NAMESPACE = os.environ.get("METRIC_NAMESPACE", "Personal/LaptopMonitor")


def _optional_float(payload: dict, key: str):
    if key not in payload or payload[key] is None:
        return None
    return float(payload[key])


def lambda_handler(event, context):
    body_raw = event.get("body", "{}")
    try:
        payload = json.loads(body_raw) if isinstance(body_raw, str) else (body_raw or {})
        host = str(payload.get("host", "unknown-laptop")).strip() or "unknown-laptop"
        disk_used_pct = float(payload["disk_used_pct"])
        free_gb = float(payload["free_gb"])
        data_disk_used_gb = _optional_float(payload, "data_disk_used_gb")
        cpu_used_pct = _optional_float(payload, "cpu_used_pct")
        memory_used_pct = _optional_float(payload, "memory_used_pct")
    except (KeyError, TypeError, ValueError, json.JSONDecodeError) as exc:
        return {
            "statusCode": 400,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"status": "invalid_payload", "error": str(exc)}),
        }

    top_processes = payload.get("top_processes") or []
    if not isinstance(top_processes, list):
        top_processes = []

    log_entry = {
        "event": "laptop_telemetry",
        "host": host,
        "disk_used_pct": disk_used_pct,
        "free_gb": free_gb,
        "top_processes": top_processes[:10],
    }
    if data_disk_used_gb is not None:
        log_entry["data_disk_used_gb"] = data_disk_used_gb
    if cpu_used_pct is not None:
        log_entry["cpu_used_pct"] = cpu_used_pct
    if memory_used_pct is not None:
        log_entry["memory_used_pct"] = memory_used_pct
    print(json.dumps(log_entry))

    metric_data = [
        {
            "MetricName": "DiskUsedPercent",
            "Dimensions": [{"Name": "Host", "Value": host}],
            "Value": disk_used_pct,
            "Unit": "Percent",
        },
        {
            "MetricName": "DiskFreeGB",
            "Dimensions": [{"Name": "Host", "Value": host}],
            "Value": free_gb,
            "Unit": "Gigabytes",
        },
    ]

    optional_metrics = [
        ("DataDiskUsedGB", data_disk_used_gb, "Gigabytes"),
        ("CpuUsedPercent", cpu_used_pct, "Percent"),
        ("MemoryUsedPercent", memory_used_pct, "Percent"),
    ]
    for metric_name, value, unit in optional_metrics:
        if value is not None:
            metric_data.append({
                "MetricName": metric_name,
                "Dimensions": [{"Name": "Host", "Value": host}],
                "Value": value,
                "Unit": unit,
            })

    cloudwatch.put_metric_data(
        Namespace=NAMESPACE,
        MetricData=metric_data,
    )

    alert_sent = False
    if disk_used_pct >= THRESHOLD:
        proc_lines = "\n".join(
            f"- {p.get('name')} (PID {p.get('pid')}): CPU {p.get('cpu_pct')}%, MEM {p.get('mem_pct')}%"
            for p in top_processes[:5]
            if isinstance(p, dict)
        )
        sns.publish(
            TopicArn=SNS_TOPIC_ARN,
            Subject=f"[{host}] Disk Usage Alert: {disk_used_pct:.1f}%",
            Message=(
                f"Host: {host}\n"
                f"Disk Used: {disk_used_pct:.1f}% (Threshold: {THRESHOLD}%)\n"
                f"Free Space: {free_gb:.2f} GB\n\n"
                f"Top Processes:\n{proc_lines or 'N/A'}"
            ),
        )
        alert_sent = True

    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps({"status": "ok", "alert_sent": alert_sent}),
    }