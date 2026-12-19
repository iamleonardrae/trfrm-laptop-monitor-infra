output "function_url" {
  description = "IAM-authenticated Lambda Function URL"
  value       = aws_lambda_function_url.ingest_url.function_url
}

output "collector_access_key_id" {
  description = "Access key ID for the local laptop collector script"
  value       = aws_iam_access_key.collector.id
}

output "collector_secret_access_key" {
  description = "Secret access key for the local laptop collector script"
  value       = aws_iam_access_key.collector.secret
  sensitive   = true
}

output "sns_topic_arn" {
  description = "SNS topic ARN for alerts"
  value       = aws_sns_topic.alerts.arn
}