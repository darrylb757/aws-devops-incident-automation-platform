# Security & Audit Evidence (Financial Services Style)

This project implements controlled, auditable incident remediation using AWS-native services. All actions are traceable with CloudTrail Lake queries and can be reviewed for compliance, incident response, and forensic investigation.

## Key Controls Implemented

### 1) Environment-Based Change Control
- **dev**: fully automated remediation
- **staging**: “notify-first” remediation with a 30-minute wait window before action
- **prod**: manual approval required (human-in-the-loop) before remediation proceeds

This provides practical delivery speed in dev/staging while enforcing strict change control in production.

### 2) Allow-List Enforcement (Tag-Based Guardrail)
Automated remediation is restricted to resources explicitly opted-in via tags (e.g., `Remediation=enabled`). IAM policy conditions enforce this allow-list so automation cannot affect unapproved resources even if an execution is triggered.

### 3) Immutable Audit Trail
All API actions and remediation steps are captured in CloudTrail Lake, supporting:
- Who did what and when
- Which automation executed which API calls
- Whether a human approval occurred (prod)
- Evidence for post-incident review and compliance reporting

---

## CloudTrail Lake Queries (Audit Evidence)

> In the CloudTrail Lake console, select the Event Data Store for this environment and run queries like the following.

### A) Incident trigger evidence — who stopped instances?
Shows all StopInstances events and the actor identity.

```sql
SELECT
  eventTime,
  eventSource,
  eventName,
  userIdentity.arn AS actorArn,
  sourceIPAddress,
  userAgent,
  requestParameters
FROM <EVENT_DATA_STORE>
WHERE eventSource = 'ec2.amazonaws.com'
  AND eventName = 'StopInstances'
ORDER BY eventTime DESC
LIMIT 50;
