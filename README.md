# AWS CloudTrail and IAM security lab

I wanted to answer two questions. When should failed console sign-ins trigger an investigation? How much access did a test user have beyond the S3 operations it needed?

## Detection path

```text
CloudTrail management events -> CloudWatch Logs metric filter -> CloudWatch alarm -> SNS topic
```

The filter matches events with `eventName` set to `ConsoleLogin` and `responseElements.ConsoleLogin` set to `Failure`. The example alarm counts matches over one five-minute period and enters `ALARM` at three events. Missing metric data is treated as nonbreaching, so this alarm does not detect a break in log delivery. A response would compare identities, source addresses, and later successful sign-ins.

The [CLI example](scripts/cloudwatch-failed-login-filter.example.sh) expects an existing CloudTrail log group and an SNS topic in the same region. Set `CLOUDTRAIL_LOG_GROUP`, `AWS_REGION` and `SNS_TOPIC_ARN` in the environment. Running it creates or updates a filter and alarm.

The [Region recorded for a console sign-in](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-event-reference-aws-console-sign-in-events.html) depends on the identity and sign-in endpoint. Confirm that the target log group receives `ConsoleLogin` events for the sign-in paths you use. The filter counts failures across identities. Tune the three-failure threshold to the account's usual volume.

The [Terraform example](iac/README.md) also creates an encrypted SNS topic with an optional email subscription. Use one approach per environment because both use the same alarm name. Terraform validation passed locally.

## IAM review

The test identity's inline policy granted `s3:*` on `*`. The screenshot below captures creating that starting policy JSON file.

![Shell command creating starting inline IAM policy with s3:* on all resources](docs/images/01-wide-s3-policy-scope.png)

![Policies attached to the identity, including AWSCloudTrail_FullAccess and the inline S3 policy](docs/images/02-iam-policy-attachments.png)

A separate `AWSCloudTrail_FullAccess` policy remained attached. I flagged it separately because it permits actions such as `cloudtrail:StopLogging`, `DeleteTrail`, and `UpdateTrail` that can disable or alter audit logging.

I narrowed the inline policy to two object operations in one lab bucket. Below is the complete replacement policy document with the bucket name represented by a placeholder.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject"],
      "Resource": "arn:aws:s3:::<LAB_BUCKET_NAME>/*"
    }
  ]
}
```

The screenshots establish the starting permissions only. I would [test the resulting access](docs/iam-policy-scope.md) before drawing conclusions about effective permissions.

## What I learned

I saw no GuardDuty finding during the observation window. The [lab notes](docs/project-notes.md) explain why I would check the detector, region and timing separately from the CloudWatch alarm.
