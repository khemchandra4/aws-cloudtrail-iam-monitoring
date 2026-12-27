# Verifying the S3 change

The [starting policy](images/01-wide-s3-policy-scope.png) allowed every S3 action. I narrowed it to object reads and writes in the lab bucket. The [attachments](images/02-iam-policy-attachments.png) show a second policy on the same identity.

I would test these cases against disposable objects in an isolated lab. The expected decisions below assume no other grants or explicit denies.

| Request | Expected decision | Reason |
| --- | --- | --- |
| Get a test object from the lab bucket | Allow | Both the action and object path match. |
| Put a test object into the lab bucket | Allow | The replacement includes object writes. |
| List the bucket | Deny | Listing requires a bucket-level permission. |
| Get an object from a second lab bucket | Deny | Its path is outside the grant. |

These are proposed checks. An unexpected decision would lead me to review the identity's other grants, bucket policies and applicable restrictions.
