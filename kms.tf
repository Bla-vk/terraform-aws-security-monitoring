# kms.tf
data "aws_iam_policy_document" "kms" {
  #checkov:skip=CKV_AWS_109:In a KMS key policy the resource "*" means this key only; the account-root statement is the standard way to let IAM policies control the key
  #checkov:skip=CKV_AWS_111:Write actions are limited to the CloudTrail, EventBridge, CloudWatch and Logs service principals, on this one key
  #checkov:skip=CKV_AWS_356:Resource "*" in a key policy refers to the key itself

  # Account admins (and IAM policies) can use the key
  statement {
    sid       = "EnableAccountAccess"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }
  }

  # CloudTrail encrypts its logs and publishes to the encrypted SNS topic
  statement {
    sid       = "AllowCloudTrail"
    actions   = ["kms:GenerateDataKey*", "kms:DescribeKey", "kms:Decrypt"]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = [local.trail_arn]
    }
  }

  # EventBridge (GuardDuty alerts) and CloudWatch alarms publish to the encrypted topic
  statement {
    sid       = "AllowEventsAndAlarmsToPublish"
    actions   = ["kms:GenerateDataKey*", "kms:Decrypt"]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com", "cloudwatch.amazonaws.com"]
    }
  }

  # CloudWatch Logs encrypts the trail's log group
  statement {
    sid       = "AllowCloudWatchLogs"
    actions   = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["logs.${var.region}.amazonaws.com"]
    }
    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${var.region}:${local.account_id}:log-group:/aws/cloudtrail/*"]
    }
  }
}

resource "aws_kms_key" "main" {
  description             = "${var.project} logs and alerts"
  enable_key_rotation     = true
  deletion_window_in_days = 7
  policy                  = data.aws_iam_policy_document.kms.json
}

resource "aws_kms_alias" "main" {
  name          = "alias/${var.project}"
  target_key_id = aws_kms_key.main.key_id
}