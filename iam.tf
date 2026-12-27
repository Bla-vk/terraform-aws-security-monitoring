resource "aws_iam_user" "log_reader" {
  # iam.tf, inside resource "aws_iam_user" "log_reader"
  #checkov:skip=CKV_AWS_273:Deliberate IAM user used to test least privilege with the policy simulator
  name = "${var.project}-log-reader"
}

resource "aws_iam_group" "log_readers" {
  name = "${var.project}-log-readers"
}

resource "aws_iam_group_policy" "log_reader" {
  name  = "log-reader"
  group = aws_iam_group.log_readers.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.logs.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${aws_s3_bucket.logs.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = aws_kms_key.main.arn
      }
    ]
  })
}

resource "aws_iam_user_group_membership" "log_reader" {
  user   = aws_iam_user.log_reader.name
  groups = [aws_iam_group.log_readers.name]
}

# Access Analyzer
resource "aws_accessanalyzer_analyzer" "main" {
  analyzer_name = "${var.project}-analyzer"
  type          = "ACCOUNT"
}

