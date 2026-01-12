variable "region" {
  description = "AWS Region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name prefix"
  type        = string
  default     = "self-healing-platform"
}

variable "cloudtrail_lake_retention_days" {
  description = "CloudTrail Lake retention period in days"
  type        = number
  default     = 90
}


