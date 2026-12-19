locals {
  function_name = "${var.project_name}-ingest"
  log_group     = "/aws/lambda/${local.function_name}"
}