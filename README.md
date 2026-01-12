
📈 **Evolution of the Platform**

Event-driven AWS DevOps platform that detects infrastructure incidents, orchestrates automated remediation, enforces environment-based controls, and provides audit-ready visibility using Terraform, EventBridge, Step Functions, SSM Automation, and CloudTrail Lake.

This project began as a traditional enterprise AWS infrastructure build focused on provisioning secure, scalable resources using Terraform. While that foundation remains, the platform has evolved to address a more realistic and critical question:

![Architecture Diagram](images/AWSHealingInf.png)

What happens when infrastructure fails in production?

Most infrastructure projects stop at deployment. This platform goes further by introducing event-driven operations, automated remediation, environment-aware controls, and audit-first visibility — capabilities expected in real-world, regulated environments such as financial services, fintech, and healthcare.

🌐 **Phase 1 — Foundational Infrastructure (Day-0 / Day-1)**

The original architecture focused on:

Multi-environment AWS infrastructure (dev / staging / prod)

VPC networking, ALB, Auto Scaling Groups

IAM roles and least-privilege access

Monitoring, alerts, and cost controls

Terraform remote state, locking, and modular design

This phase answers:
“How do we build infrastructure correctly and consistently?”

🌐 **Phase 2 — Operational Automation (Day-2 / Day-3)**

The platform was intentionally extended to support runtime operations, not just provisioning:

Event-driven incident detection using CloudTrail and EventBridge

Workflow orchestration with AWS Step Functions

Automated remediation via AWS Systems Manager Automation (no SSH)

Environment-aware safety controls:

Dev: fully automated remediation

Staging: notify-first, auto-approve after a delay

Prod: manual approval required

Tag-based allow-lists enforced by IAM

Audit-ready visibility using CloudTrail Lake with SQL queries

This phase answers:
“How do we operate, control, and audit infrastructure safely when things break?”

Why This Matters

In regulated environments, automation must be:

✔️Intentional (explicit workflows, not scripts)

✔️Controlled (human-in-the-loop for production)

✔️Auditable (provable actions with timestamps and actors)

✔️Environment-aware (different risk tolerances per environment)

This evolution reflects how modern DevOps and SRE teams design systems that are not only scalable, but resilient, observable, and governable.

**Why each added component exists and business benefit**

**Amazon EventBridge**

*Why*

✔️Infrastructure failures are events, not schedules

Cron-based remediation is brittle and blind

*Benefit*

💰Real-time, event-driven response

💰Decouples detection from remediation logic

💰Scales without polling or constant Lambdas

**AWS Step Functions**

*Why*

✔️Complex remediation needs retries, branching, approvals, and visibility

✔️Lambdas alone become untraceable spaghetti

*Benefit*

💰Visual, auditable workflows

💰Built-in error handling and timeouts

💰Easy to reason about during incidents and audits

**AWS Systems Manager Automation**

*Why*

✔️SSH-based remediation is insecure and unscalable

✔️Scripts running on hosts break compliance models

*Benefit*

💰No inbound access required

💰IAM-controlled actions

💰Repeatable, versioned remediation documents

**Tag-Based Allow-Lists**

*Why*

✔️Automation should never act on resources accidentally

*Benefit*

💰Explicit opt-in per resource

💰Blast radius control enforced by IAM, not human discipline

💰Critical for regulated environments

**Environment-Aware Controls**

*Why*

✔️Dev and prod have different risk tolerances

*Benefit*

💰Fast iteration in dev

💰Guardrails in staging

💰Human approval in production

💰Same codebase, different behavior

**CloudTrail Lake**

*Why*

✔️Logs without queries are useless during audits

*Benefit*

💰SQL queries answer:

💰Who changed what?

💰When?

💰Was remediation automated or approved?

💰Compliance-ready evidence without external tooling