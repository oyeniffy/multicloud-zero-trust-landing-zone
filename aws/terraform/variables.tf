variable "aws_region" {
  description = "AWS region for the landing zone VPC"
  type        = string
  default     = "eu-west-2"
}

variable "environment" {
  description = "Environment name, used in resource naming and tags"
  type        = string
  default     = "dev"
}

variable "owner" {
  description = "Owner tag applied to every resource"
  type        = string
  default     = "oyeniffy"
}

variable "vpc_cidr" {
  description = "CIDR block for the landing zone VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "azs" {
  description = "Availability zones to spread subnets across"
  type        = list(string)
  default     = ["eu-west-2a", "eu-west-2b"]
}

variable "sso_permission_sets" {
  description = "Map of IAM Identity Center permission set names to their managed policy ARNs, for least-privilege role mapping"
  type        = map(string)
  default = {
    "ReadOnlyAuditor"    = "arn:aws:iam::aws:policy/ReadOnlyAccess"
    "WorkloadDeveloper"  = "arn:aws:iam::aws:policy/PowerUserAccess"
  }
}
