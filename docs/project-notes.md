# What the alarm tells me

I exported CloudTrail management events and configured a metric filter for failed console sign-ins. I also narrowed a test user's inline S3 policy and later removed the test user and access key.

## Three failures, but how many users?

The alarm counts events across the account. One person mistyping a password three times and three people each failing once produce the same count. The matching CloudTrail events show which identities and source addresses contributed.

A successful sign-in just after the five-minute window can change the decision. If the account owner disputes that success, escalate it as a suspected compromise.

## Checking the two signals

I saw no GuardDuty finding during the lab. GuardDuty has its own detector, Region and observation period. To verify the CloudWatch alarm, match the failed sign-in in the log group to a metric increment, then compare that period's count with the alarm history.
