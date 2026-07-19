# ------------------------------------------------------------
# GuardDuty + Security Hub + CloudTrail — AWS-side equivalent of
# Defender for Cloud + Log Analytics. GuardDuty findings flow into
# Security Hub, which aggregates them alongside CloudTrail-sourced
# compliance findings into one place — the intended "central sink"
# to eventually forward to a SIEM.
# ------------------------------------------------------------

resource "aws_guardduty_detector" "landing_zone" {
  enable = true

  datasources {
    s3_logs {
      enable = true
    }
    kubernetes {
      audit_logs {
        enable = true
      }
    }
    malware_protection {
      scan_ec2_instance_with_findings {
        ebs_volumes {
          enable = true
        }
      }
    }
  }

  tags = {
    Name = "guardduty-landingzone-${var.environment}"
  }
}

resource "aws_securityhub_account" "landing_zone" {
  enable_default_standards = true
}

resource "aws_securityhub_standards_subscription" "cis" {
  standards_arn = "arn:aws:securityhub:${var.aws_region}::standards/cis-aws-foundations-benchmark/v/1.4.0"
  depends_on    = [aws_securityhub_account.landing_zone]
}

resource "aws_s3_bucket" "cloudtrail_logs" {
  bucket = "cloudtrail-logs-landingzone-${var.environment}-${data.aws_caller_identity.current.account_id}"

  tags = {
    Name = "cloudtrail-logs-${var.environment}"
  }
}

resource "aws_s3_bucket_public_access_block" "cloudtrail_logs" {
  bucket                  = aws_s3_bucket.cloudtrail_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail_logs" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.landing_zone.arn
    }
  }
}

resource "aws_kms_key" "landing_zone" {
  description             = "KMS key for landing zone log/secret encryption - ${var.environment}"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = {
    Name = "kms-landingzone-${var.environment}"
  }
}

resource "aws_cloudtrail" "landing_zone" {
  name                          = "trail-landingzone-${var.environment}"
  s3_bucket_name                = aws_s3_bucket.cloudtrail_logs.id
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  kms_key_id                    = aws_kms_key.landing_zone.arn

  depends_on = [aws_s3_bucket_public_access_block.cloudtrail_logs]
}

data "aws_caller_identity" "current" {}
