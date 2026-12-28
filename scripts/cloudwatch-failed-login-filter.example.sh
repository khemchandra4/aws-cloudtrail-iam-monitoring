#!/usr/bin/env bash
set -euo pipefail
: "${CLOUDTRAIL_LOG_GROUP:?Provide the CloudTrail log group}"
: "${AWS_REGION:?Provide the alarm region}"
: "${SNS_TOPIC_ARN:?Provide the notification topic}"
[[ $SNS_TOPIC_ARN =~ ^arn:aws[a-z-]*:sns:${AWS_REGION}:[0-9]{12}:[A-Za-z0-9._-]+$ ]] || { echo "Check the SNS topic ARN and region" >&2; exit 1; }

aws logs put-metric-filter \
  --log-group-name "$CLOUDTRAIL_LOG_GROUP" \
  --filter-name 'ConsoleLoginFailures' \
  --filter-pattern '{ $.eventName = "ConsoleLogin" && $.responseElements.ConsoleLogin = "Failure" }' \
  --metric-transformations metricName=ConsoleLoginFailureCount,metricNamespace=SOCLab,metricValue=1 \
  --region "$AWS_REGION"

aws cloudwatch put-metric-alarm \
  --alarm-name 'ConsoleLoginFailureAlarm' \
  --alarm-description 'Alert on three or more failed AWS ConsoleLogin events in five minutes.' \
  --metric-name 'ConsoleLoginFailureCount' \
  --namespace 'SOCLab' \
  --statistic Sum \
  --period 300 \
  --threshold 3 \
  --comparison-operator GreaterThanOrEqualToThreshold \
  --evaluation-periods 1 \
  --alarm-actions "$SNS_TOPIC_ARN" \
  --treat-missing-data notBreaching \
  --region "$AWS_REGION"
