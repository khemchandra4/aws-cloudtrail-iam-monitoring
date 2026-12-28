# Optional Terraform alarm example

This example creates an encrypted SNS topic, a CloudWatch Logs metric filter, and a CloudWatch alarm for failed `ConsoleLogin` events. It expects an existing CloudWatch Logs group that receives CloudTrail management events in the selected region. Keep input files and state private.

The alarm uses a five-minute period, one evaluation period, and a default threshold of three failed sign-ins. Missing data is treated as nonbreaching, so the alarm does not detect missing log delivery. Compare identities, source addresses, and later successful sign-ins before deciding how to respond.

## Resources and cost

The configuration creates a customer-managed KMS key with automatic rotation, an encrypted SNS topic and topic policy, an optional email subscription, a metric filter, and an alarm. KMS keys, KMS requests, CloudWatch logs, metrics and alarms, and SNS usage can incur charges. An email endpoint supplied through `alert_email` can appear in Terraform state. An empty value creates no subscription.

The alarm and SNS topic must be in the same region. Because IAM `ConsoleLogin` events (`signin.amazonaws.com`) are global events delivered to `us-east-1` unless a multi-region trail forwards them elsewhere, confirm the target log group actually receives `ConsoleLogin` events in that region. The key and topic policies constrain CloudWatch publishing to the current account and constructed alarm ARN, but actual authorization also depends on the deployed policies and environment. Review the generated plan and permissions in the target account.

Before deploying multiple instances in one account/region, note that the example currently hardcodes `ConsoleLoginFailureAlarm`, `ConsoleLoginFailures`, and the `SOCLab` namespace rather than prefixing them with `var.name_prefix`, and relies on the default 30-day KMS key deletion window. For tighter defense-in-depth, you can also add `$.eventSource = "signin.amazonaws.com"` to the metric filter pattern and validate that `failure_threshold` is a whole integer.

## Local checks

Use an isolated working copy and a current Terraform installation compatible with the version constraint. These commands do not provision resources:

```sh
terraform fmt -check
terraform init -backend=false
terraform validate
```

Terraform 1.12.2 and AWS provider 5.100.0 passed these checks with the backend disabled. A live test would also need to confirm the subscription, alarm transition and actual delivery. Review ongoing charges and the key deletion schedule when closing the lab.
