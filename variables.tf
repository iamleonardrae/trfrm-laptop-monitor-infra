variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Prefix for all created AWS resources"
  type        = string
  default     = "laptop-monitor"
}

variable "alert_email" {
  description = "Email address for disk alerts and zero-spend budget notifications"
  type        = string
}

variable "disk_threshold_pct" {
  description = "Disk usage percentage that triggers an SNS email alert"
  type        = number
  default     = 85
}

variable "host_name" {
  description = "Host dimension used in the CloudWatch dashboard"
  type        = string
  default     = "my-laptop"
}

variable "metric_namespace" {
  description = "CloudWatch custom metric namespace for laptop telemetry"
  type        = string
  default     = "LaptopMonitor"
}