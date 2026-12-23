## Verification & FinOps Proof

![CloudWatch Dashboard](docs/dashboard.png)

### Sanitized Ingestion Payload (`HTTP 200`)
```json
{"status": "ok", "alert_sent": false}
{"event": "laptop_telemetry", "host": "my-laptop", "disk_used_pct": 37.14, "free_gb": 289.44, "data_disk_used_gb": 170.99, "cpu_used_pct": 0.8, "memory_used_pct": 57.7, "top_processes": ["<redacted-10-entries>"]}
```

### Lifecycle & Cost Control
- **Verified:** 5 sample runs ingested into CloudWatch (`LaptopMonitor` namespace, `ap-southeast-1`) with a `\$0.01` AWS Budgets guard.
- **Teardown:** Local `launchd` unloaded and AWS stack destroyed via `terraform destroy` after verification to keep ongoing spend at `\$0.00`.
