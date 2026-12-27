variable "name" {
  description = "Name identifier for the CloudFront distribution"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., prod, staging)"
  type        = string
  default     = "prod"
}

variable "domain_names" {
  description = "List of all subdomains routed through this CDN (e.g., ['api.example.com', 'app.example.com'])"
  type        = list(string)
}

variable "alb_dns_name" {
  description = "DNS name or endpoint of your existing EKS Application Load Balancer"
  type        = string
}

variable "acm_certificate_arn" {
  description = "ARN of the ACM SSL certificate in us-east-1 covering all domain_names"
  type        = string
}

variable "web_acl_arn" {
  description = "ARN of the WAF Web ACL to associate with CloudFront"
  default     = null
  type        = string
}


variable "shared_waf_name" {
  type        = string
  default     = null
  description = "Name of the single shared WAF v2 Web ACL"
}

variable "firehose_cloudfront_stream_arns" {
  type        = map(string)
  description = "Map of CloudFront Firehose stream ARNs from infra-logs"
  default     = {}
}

variable "firehose_waf_stream_arns" {
  type        = map(string)
  description = "Map of WAF Firehose stream ARNs from infra-logs"
  default     = {}
}

variable "realtime_log_config_arn" {
  type        = string
  default     = null
  description = "ARN of the aws_cloudfront_realtime_log_config resource for streaming logs to Firehose"
}

variable "firehose_stream_arn" {
  type        = string
  default     = null
  description = "ARN of the Kinesis Firehose delivery stream for CloudFront logs"
}
