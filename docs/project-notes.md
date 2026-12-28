# What the alarm tells me

I exported CloudTrail management events and configured a metric filter for failed console sign-ins. I also narrowed a test user's inline S3 policy and later removed the test user and access key. (No Security Hub findings export is included in this repository.)

## Triage

Three failures could come from one user or three different users. I would group the events by identity and source, then look beyond the alarm window for a success. A user disputing that success would change my response from troubleshooting to escalation.

## Two separate checks

I saw no GuardDuty finding while observing the lab. I would first check the detector's region, status and observation period. For the custom CloudWatch alarm I would follow a matching event through the metric, alarm history and SNS delivery. Neither the presence of a filter nor silence from GuardDuty confirms notification delivery.
