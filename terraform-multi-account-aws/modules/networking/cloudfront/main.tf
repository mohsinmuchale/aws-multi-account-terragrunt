# IAM Role for CloudFront to put logs into Firehose
resource "aws_iam_role" "cloudfront_realtime_logs" {
  count = var.firehose_stream_arn != null ? 1 : 0
  name  = "${var.name}-${var.environment}-cloudfront-realtime-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "cloudfront.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "cloudfront_realtime_logs" {
  count = var.firehose_stream_arn != null ? 1 : 0
  name  = "firehose-delivery-policy"
  role  = aws_iam_role.cloudfront_realtime_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "firehose:PutRecord",
        "firehose:PutRecordBatch"
      ]
      Resource = var.firehose_stream_arn
    }]
  })
}

# Realtime Log Config Resource
resource "aws_cloudfront_realtime_log_config" "main" {
  count         = var.firehose_stream_arn != null ? 1 : 0
  name          = "${var.name}-${var.environment}-realtime-log-config"
  sampling_rate = 100
  fields        = [
    "timestamp", "c-ip", "time-to-first-byte", "sc-status", 
    "cs-method", "cs-host", "cs-uri-stem", "cs-bytes", "sc-bytes"
  ]

  endpoint {
    stream_type = "Kinesis"

    kinesis_stream_config {
      role_arn   = aws_iam_role.cloudfront_realtime_logs[0].arn
      stream_arn = var.firehose_stream_arn
    }
  }
}

resource "aws_cloudfront_distribution" "main" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "CloudFront multi-subdomain CDN for EKS microservices (${var.name}-${var.environment})"
  aliases             = var.domain_names
  default_root_object = ""

  # ATTACHES SHARED WAF WEB ACL
  web_acl_id = var.web_acl_arn

  # Single Origin: EKS Application Load Balancer
  origin {
    domain_name = var.alb_dns_name
    origin_id   = "eks_alb"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "https-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # -------------------------------------------------------
  # BEHAVIOR 1: /api/* (Dynamic Microservice Traffic)
  # -------------------------------------------------------
  ordered_cache_behavior {
    path_pattern           = "/api/*"
    target_origin_id       = "eks_alb"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods  = ["GET", "HEAD"]

    # Managed-CachingDisabled
    cache_policy_id          = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"
    # Managed-AllViewer
    origin_request_policy_id = "216adef6-5c7f-47e4-b989-5492eafa07d3"
    
    # ADDED: Attach Real-Time Logging Configuration
#    realtime_log_config_arn = var.realtime_log_config_arn
#    realtime_log_config_arn = var.firehose_stream_arn != null ? aws_cloudfront_realtime_log_config.main[0].arn : null
  }

  # -------------------------------------------------------
  # DEFAULT BEHAVIOR: Forward dynamic traffic with zero cache
  # -------------------------------------------------------
  default_cache_behavior {
    target_origin_id       = "eks_alb"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true

    allowed_methods = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods  = ["GET", "HEAD"]

    # Managed-CachingDisabled
    cache_policy_id          = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"
    # Managed-AllViewer
    origin_request_policy_id = "216adef6-5c7f-47e4-b989-5492eafa07d3"

    # ADDED: Attach Real-Time Logging Configuration
#    realtime_log_config_arn = var.realtime_log_config_arn
#    realtime_log_config_arn = var.firehose_stream_arn != null ? aws_cloudfront_realtime_log_config.main[0].arn : null
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.acm_certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Name        = "${var.name}-${var.environment}-cdn"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
