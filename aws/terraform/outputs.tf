output "vpc_id" {
  description = "ID of the landing zone VPC"
  value       = aws_vpc.landing_zone.id
}

output "transit_gateway_id" {
  description = "ID of the landing zone Transit Gateway"
  value       = aws_ec2_transit_gateway.landing_zone.id
}

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector"
  value       = aws_guardduty_detector.landing_zone.id
}

output "cloudtrail_bucket" {
  description = "S3 bucket receiving CloudTrail logs"
  value       = aws_s3_bucket.cloudtrail_logs.id
}

output "kms_key_arn" {
  description = "KMS key used for log/secret encryption"
  value       = aws_kms_key.landing_zone.arn
}

output "permission_set_arns" {
  description = "Map of permission set name to ARN"
  value       = { for k, v in aws_ssoadmin_permission_set.sets : k => v.arn }
}
