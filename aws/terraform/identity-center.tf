# ------------------------------------------------------------
# IAM Identity Center (SSO) — least-privilege permission sets,
# no standing IAM user access keys. This is the AWS-side "verify
# explicitly + least privilege" Zero Trust control, equivalent to
# Entra ID Conditional Access on the Azure side.
#
# NOTE: IAM Identity Center must already be enabled for the AWS
# Organization (one-time console/CLI step, not idempotently
# manageable via a fresh `terraform apply` if it's not already on -
# see README for the one-off `aws sso-admin` bootstrap command).
# ------------------------------------------------------------

data "aws_ssoadmin_instances" "landing_zone" {}

resource "aws_ssoadmin_permission_set" "sets" {
  for_each = var.sso_permission_sets

  name             = each.key
  instance_arn     = tolist(data.aws_ssoadmin_instances.landing_zone.arns)[0]
  session_duration = "PT4H" # Zero Trust: short-lived sessions, re-auth required every 4 hours

  tags = {
    Name = each.key
  }
}

resource "aws_ssoadmin_managed_policy_attachment" "sets" {
  for_each = var.sso_permission_sets

  instance_arn       = tolist(data.aws_ssoadmin_instances.landing_zone.arns)[0]
  managed_policy_arn = each.value
  permission_set_arn = aws_ssoadmin_permission_set.sets[each.key].arn
}

# Account assignment is deliberately left as a manual/documented step
# rather than hardcoded here, since it requires real group/user IDs
# from your Identity Center directory. Example:
#
# resource "aws_ssoadmin_account_assignment" "example" {
#   instance_arn       = tolist(data.aws_ssoadmin_instances.landing_zone.arns)[0]
#   permission_set_arn = aws_ssoadmin_permission_set.sets["WorkloadDeveloper"].arn
#   principal_id       = "<group-id-from-identity-store>"
#   principal_type     = "GROUP"
#   target_id          = data.aws_caller_identity.current.account_id
#   target_type        = "AWS_ACCOUNT"
# }
