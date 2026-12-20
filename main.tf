# 1. Zero-spend budget alert ($0.01 threshold)
resource "aws_budgets_budget" "zero_spend" {
  name         = "${var.project_name}-zero-spend-guard"
  budget_type  = "COST"
  limit_amount = "0.01"
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }
}

# 2. SNS topic & email subscription
resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# 3. Lambda package, log group (7-day retention), function, and Function URL
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda/handler.py"
  output_path = "${path.module}/.build/handler.zip"
}

resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = local.log_group
  retention_in_days = 7
}

resource "aws_lambda_function" "ingest" {
  function_name    = local.function_name
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  memory_size      = 128
  timeout          = 10

  environment {
    variables = {
      SNS_TOPIC_ARN      = aws_sns_topic.alerts.arn
      DISK_THRESHOLD_PCT = tostring(var.disk_threshold_pct)
      METRIC_NAMESPACE   = var.metric_namespace
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda_logs]
}

resource "aws_lambda_function_url" "ingest_url" {
  function_name      = aws_lambda_function.ingest.function_name
  authorization_type = "AWS_IAM"
}

# 4. CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "laptop" {
  dashboard_name = "${var.project_name}-dashboard"

  dashboard_body = jsonencode({
      widgets = [
        {
          type   = "metric"
          x      = 0
          y      = 0
          width  = 12
          height = 6
          properties = {
            title   = "Disk Used (%)"
            region  = var.aws_region
            stat    = "Average"
            period  = 300
            metrics = [[var.metric_namespace, "DiskUsedPercent", "Host", var.host_name]]
          }
        },
        {
          type   = "metric"
          x      = 12
          y      = 0
          width  = 12
          height = 6
          properties = {
            title   = "Disk Free (GB)"
            region  = var.aws_region
            stat    = "Average"
            period  = 300
            metrics = [[var.metric_namespace, "DiskFreeGB", "Host", var.host_name]]
          }
        },
        {
          type   = "metric"
          x      = 0
          y      = 6
          width  = 8
          height = 6
          properties = {
            region  = var.aws_region
            period  = 300
            stat    = "Average"
            title   = "Data Disk Used (GB)"
            metrics = [[var.metric_namespace, "DataDiskUsedGB", "Host", var.host_name]]
          }
        },
        {
          type   = "metric"
          x      = 8
          y      = 6
          width  = 8
          height = 6
          properties = {
            region  = var.aws_region
            period  = 300
            stat    = "Average"
            title   = "CPU Used (%)"
            metrics = [[var.metric_namespace, "CpuUsedPercent", "Host", var.host_name]]
          }
        },
        {
          type   = "metric"
          x      = 16
          y      = 6
          width  = 8
          height = 6
          properties = {
            region  = var.aws_region
            period  = 300
            stat    = "Average"
            title   = "Memory Used (%)"
            metrics = [[var.metric_namespace, "MemoryUsedPercent", "Host", var.host_name]]
          }
        }
      ]
    })
}