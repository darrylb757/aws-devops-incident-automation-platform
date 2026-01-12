#############################################
# Incident Automation (DEV)
# EventBridge -> Step Functions -> SSM Automation -> SNS
#############################################

locals {
  project_name  = var.project_name
  sns_topic_arn = module.monitoring.alerts_topic_arn
}

# ----------------------------
# SSM Automation Document
# ----------------------------
resource "aws_ssm_document" "restart_ec2" {
  name            = "${local.project_name}-restart-ec2-dev"
  document_type   = "Automation"
  document_format = "YAML"

  # repo-root/automation-docs/restart-ec2.yaml
  content = file("${path.module}/../../automation-docs/restart-ec2.yaml")
}

# ----------------------------
# IAM Role for SSM Automation to assume
# (permits it to call EC2 start + describe)
# ----------------------------
data "aws_iam_policy_document" "ssm_automation_assume" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["ssm.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "ssm_automation_role" {
  name               = "${local.project_name}-ssm-automation-dev"
  assume_role_policy = data.aws_iam_policy_document.ssm_automation_assume.json
}

resource "aws_iam_role_policy" "ssm_automation_policy" {
  name = "${local.project_name}-ssm-automation-dev"
  role = aws_iam_role.ssm_automation_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "ec2:StartInstances",
          "ec2:DescribeInstances"
        ],
        Resource = "*",
        Condition = {
          StringEquals = {
            "ec2:ResourceTag/Remediation" = "enabled",
            "ec2:ResourceTag/Environment" = "dev"
          }
        }
      }
    ]
  })
}

# ----------------------------
# Step Functions execution role
# (allows StartAutomationExecution, DescribeAutomationExecution, CreateTags, SNS publish)
# ----------------------------
data "aws_iam_policy_document" "sfn_assume" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["states.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "sfn_role" {
  name               = "${local.project_name}-sfn-remediation-dev"
  assume_role_policy = data.aws_iam_policy_document.sfn_assume.json
}

resource "aws_iam_role_policy" "sfn_policy" {
  name = "${local.project_name}-sfn-remediation-dev"
  role = aws_iam_role.sfn_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "ssm:StartAutomationExecution",
          "ssm:DescribeAutomationExecution"
        ],
        Resource = "*"
      },
      {
        Effect = "Allow",
        Action = [
          "ec2:CreateTags"
        ],
        Resource = "*"
      },
      {
        Effect = "Allow",
        Action = [
          "sns:Publish"
        ],
        Resource = local.sns_topic_arn
      }
    ]
  })
}

# ----------------------------
# Step Functions State Machine
# ----------------------------
resource "aws_sfn_state_machine" "remediation" {
  name     = "${local.project_name}-remediation-dev"
  role_arn = aws_iam_role.sfn_role.arn

  # repo-root/step-functions/remediation.asl.json
  definition = file("${path.module}/../../step-functions/remediation.asl.json")
}

# ----------------------------
# EventBridge Rule: Detect StopInstances (CloudTrail API call)
# ----------------------------
resource "aws_cloudwatch_event_rule" "detect_stop_instances" {
  name        = "${local.project_name}-detect-stopinstances-dev"
  description = "Detect StopInstances API calls in DEV and trigger remediation workflow."

  event_pattern = jsonencode({
    "detail-type": ["AWS API Call via CloudTrail"],
    "source": ["aws.ec2"],
    "detail": {
      "eventSource": ["ec2.amazonaws.com"],
      "eventName": ["StopInstances"]
    }
  })
}

# ----------------------------
# IAM Role that EventBridge assumes to start Step Functions execution
# ----------------------------
data "aws_iam_policy_document" "eventbridge_assume" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "eventbridge_to_sfn" {
  name               = "${local.project_name}-eventbridge-to-sfn-dev"
  assume_role_policy = data.aws_iam_policy_document.eventbridge_assume.json
}

resource "aws_iam_role_policy" "eventbridge_to_sfn_policy" {
  name = "${local.project_name}-eventbridge-to-sfn-dev"
  role = aws_iam_role.eventbridge_to_sfn.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect   = "Allow",
        Action   = ["states:StartExecution"],
        Resource = aws_sfn_state_machine.remediation.arn
      }
    ]
  })
}

# ----------------------------
# EventBridge Target: Start the Step Functions state machine
# Pass instanceId + required ARNs/names into the workflow
# ----------------------------
resource "aws_cloudwatch_event_target" "send_to_sfn" {
  rule     = aws_cloudwatch_event_rule.detect_stop_instances.name
  arn      = aws_sfn_state_machine.remediation.arn
  role_arn = aws_iam_role.eventbridge_to_sfn.arn

  input_transformer {
    input_paths = {
      instanceId = "$.detail.requestParameters.instancesSet.items[0].instanceId"
      userArn    = "$.detail.userIdentity.arn"
    }

    input_template = <<EOF
{
  "instanceId": "<instanceId>",
  "actor": "<userArn>",
  "environment": "${var.environment}",
  "snsTopicArn": "${local.sns_topic_arn}",
  "ssmDocumentName": "${aws_ssm_document.restart_ec2.name}",
  "ssmAutomationRoleArn": "${aws_iam_role.ssm_automation_role.arn}"
}
EOF
  }
}


