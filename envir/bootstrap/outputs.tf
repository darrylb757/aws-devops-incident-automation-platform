output "terraform_state_bucket" {
  description = "Name of the S3 bucket for Terraform state"
  value       = aws_s3_bucket.terraform_state.id
}

output "terraform_lock_table" {
  description = "Name of the DynamoDB table for Terraform state locking"
  value       = aws_dynamodb_table.terraform_lock.name
}

output "tf_state_kms_key_arn" {
  value = aws_kms_key.tf_state.arn
}

output "audit_kms_key_arn" {
  value = aws_kms_key.audit.arn
}

output "cloudtrail_lake_event_data_store_arn" {
  value = aws_cloudtrail_event_data_store.audit.arn
}

output "cloudtrail_lake_readonly_policy_arn" {
  value = aws_iam_policy.cloudtrail_lake_readonly.arn
}

output "cloudtrail_lake_name" {
  value = aws_cloudtrail_event_data_store.audit.name
}

