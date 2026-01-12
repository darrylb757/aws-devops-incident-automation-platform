provider "aws" {
  region = var.region
}

# --- KMS for Terraform state ---
resource "aws_kms_key" "tf_state" {
  description             = "KMS key for Terraform remote state encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true
}

resource "aws_kms_alias" "tf_state" {
  name          = "alias/tf-state"
  target_key_id = aws_kms_key.tf_state.key_id
}

# --- S3 bucket for Terraform remote state ---
resource "aws_s3_bucket" "terraform_state" {
  bucket = "db-project1-terraform-757"
}

resource "aws_s3_bucket_versioning" "terraform_state_versioning" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state_sse" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.tf_state.arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket                  = aws_s3_bucket.terraform_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

data "aws_iam_policy_document" "terraform_state_bucket_policy" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    resources = [
      aws_s3_bucket.terraform_state.arn,
      "${aws_s3_bucket.terraform_state.arn}/*"
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  policy = data.aws_iam_policy_document.terraform_state_bucket_policy.json
}

# --- DynamoDB table for Terraform state locking ---
resource "aws_dynamodb_table" "terraform_lock" {
  name         = "terraform-lock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }
}

# --- KMS for audit logging ---
resource "aws_kms_key" "audit" {
  description             = "KMS key for audit logging (CloudTrail Lake)"
  deletion_window_in_days = 30
  enable_key_rotation     = true
}

resource "aws_kms_alias" "audit" {
  name          = "alias/audit"
  target_key_id = aws_kms_key.audit.key_id
}

# --- CloudTrail Lake Event Data Store ---
resource "aws_cloudtrail_event_data_store" "audit" {
  name                           = "${var.project_name}-audit-eds"
  retention_period               = var.cloudtrail_lake_retention_days
  termination_protection_enabled = true
  multi_region_enabled           = true
  kms_key_id                     = aws_kms_key.audit.arn
}

# --- Read-only policy for audit queries (attach to an IAM role/user you control) ---
resource "aws_iam_policy" "cloudtrail_lake_readonly" {
  name        = "${var.project_name}-cloudtrail-lake-readonly"
  description = "Read-only access to CloudTrail Lake for audit queries"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudtrail:StartQuery",
          "cloudtrail:GetQueryResults",
          "cloudtrail:DescribeQuery",
          "cloudtrail:ListQueries",
          "cloudtrail:ListEventDataStores",
          "cloudtrail:GetEventDataStore"
        ]
        Resource = "*"
      }
    ]
  })
}


