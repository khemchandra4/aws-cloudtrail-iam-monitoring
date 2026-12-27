terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "AWS Region where the CloudTrail log group, CloudWatch alarm, and SNS topic live."
  type        = string
}

variable "cloudtrail_log_group_name" {
  description = "Existing CloudWatch Logs group receiving CloudTrail management events."
  type        = string
}

variable "alert_email" {
  description = "Optional email endpoint subscribed to the SNS alarm topic (leave empty to configure later)."
  type        = string
  default     = ""
}

variable "failure_threshold" {
  description = "Failed ConsoleLogin count inside one 5-minute window that triggers the alarm."
  type        = number
  default     = 3

  validation {
    condition     = var.failure_threshold >= 1
    error_message = "failure_threshold must be at least 1."
  }
}

variable "name_prefix" {
  description = "Prefix applied to alarm and SNS resources."
  type        = string
  default     = "soc-lab"
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition
  alarm_name = "ConsoleLoginFailureAlarm"
  # Construct the ARN before creating the alarm so both policies can be installed first.
  alarm_arn = "arn:${local.partition}:cloudwatch:${var.aws_region}:${local.account_id}:alarm:${local.alarm_name}"
  alarm_conditions = {
    StringEquals = { "aws:SourceAccount" = local.account_id }
    ArnEquals    = { "aws:SourceArn" = local.alarm_arn }
  }
}

resource "aws_kms_key" "console_login_alerts" {
  description         = "SNS encryption for the console login failure alarm"
  enable_key_rotation = true
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnableAccountIAMPermissions"
        Effect    = "Allow"
        Principal = { AWS = "arn:${local.partition}:iam::${local.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "AllowCloudWatchAlarmEncryption"
        Effect    = "Allow"
        Principal = { Service = "cloudwatch.amazonaws.com" }
        Action    = ["kms:GenerateDataKey*", "kms:Decrypt"]
        Resource  = "*"
        Condition = local.alarm_conditions
      }
    ]
  })
}

resource "aws_sns_topic" "console_login_alerts" {
  name              = "${var.name_prefix}-console-login-alerts"
  kms_master_key_id = aws_kms_key.console_login_alerts.arn
}

resource "aws_sns_topic_policy" "console_login_alerts" {
  arn = aws_sns_topic.console_login_alerts.arn
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowCloudWatchAlarmPublish"
      Effect    = "Allow"
      Principal = { Service = "cloudwatch.amazonaws.com" }
      Action    = "sns:Publish"
      Resource  = aws_sns_topic.console_login_alerts.arn
      Condition = local.alarm_conditions
    }]
  })
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alert_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.console_login_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_cloudwatch_log_metric_filter" "console_login_failures" {
  name           = "ConsoleLoginFailures"
  log_group_name = var.cloudtrail_log_group_name
  pattern        = "{ $.eventName = \"ConsoleLogin\" && $.responseElements.ConsoleLogin = \"Failure\" }"

  metric_transformation {
    name      = "ConsoleLoginFailureCount"
    namespace = "SOCLab"
    value     = "1"
  }
}

resource "aws_cloudwatch_metric_alarm" "console_login_failure_alarm" {
  alarm_name          = local.alarm_name
  alarm_description   = "Triggers when failed AWS ConsoleLogin events reach the configured threshold in 5 minutes. Group matching events by identity and source before escalating."
  namespace           = "SOCLab"
  metric_name         = "ConsoleLoginFailureCount"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = var.failure_threshold
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.console_login_alerts.arn]

  depends_on = [
    aws_cloudwatch_log_metric_filter.console_login_failures,
    aws_sns_topic_policy.console_login_alerts
  ]
}

output "sns_topic_arn" {
  description = "ARN of the encrypted SNS alert topic."
  value       = aws_sns_topic.console_login_alerts.arn
}

output "alarm_name" {
  description = "Name of the CloudWatch ConsoleLogin failure alarm."
  value       = aws_cloudwatch_metric_alarm.console_login_failure_alarm.alarm_name
}
