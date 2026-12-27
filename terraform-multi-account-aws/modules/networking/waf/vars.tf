variable "name" {
  description = "Base identifier name for the WAF"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "prod"
}

variable "log_destination_stream_arn" {
  type        = string
  default     = null
  description = "ARN of the Kinesis Firehose delivery stream for WAF logs (must start with aws-waf-logs-)"
}

#variable "realtime_log_config_arn" {
#  type        = string
#  default     = null
#  description = "ARN of the aws_cloudfront_realtime_log_config for Kinesis Firehose log streaming"
#}
