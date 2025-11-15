# Terraform으로 RSS Parsing Lambda 배포하기
# 이 파일은 우리 프로젝트의 전체 인프라를 정의합니다

# ========================================
# Provider 설정
# ========================================
# Provider는 어떤 클라우드를 사용할지 정의합니다
# AWS를 사용하며, 서울 리전(ap-northeast-2)을 기본으로 사용합니다

terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
  
  # 생성되는 모든 리소스에 태그 자동 추가
  default_tags {
    tags = {
      Project     = "RSS-Parsing"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

# ========================================
# DynamoDB 테이블
# ========================================
# 중복 체크를 위한 데이터베이스
# item_id를 Primary Key로 사용

resource "aws_dynamodb_table" "rss_items" {
  name         = var.dynamodb_table_name
  billing_mode = "PAY_PER_REQUEST"  # 사용한 만큼만 과금
  hash_key     = "item_id"
  
  attribute {
    name = "item_id"
    type = "S"  # String 타입
  }
  
  # TTL 설정 (선택사항): 90일 후 자동 삭제
  ttl {
    attribute_name = "ttl"
    enabled        = true
  }
  
  # Point-in-time Recovery (백업)
  point_in_time_recovery {
    enabled = false  # 비용 절감을 위해 비활성화, 필요시 true로 변경
  }
}

# ========================================
# IAM Role for Lambda
# ========================================
# Lambda 함수가 사용할 실행 역할

# Trust Policy: Lambda 서비스가 이 역할을 사용할 수 있도록 허용
resource "aws_iam_role" "lambda_role" {
  name               = var.lambda_role_name
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

# Lambda 함수의 권한 정책
resource "aws_iam_policy" "lambda_policy" {
  name        = "${var.lambda_role_name}-policy"
  description = "DynamoDB and CloudWatch Logs permissions for Lambda"
  
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # DynamoDB 접근 권한
        Effect = "Allow"
        Action = [
          "dynamodb:GetItem",
          "dynamodb:PutItem",
          "dynamodb:Query",
          "dynamodb:Scan",
          "dynamodb:DescribeTable"
        ]
        Resource = aws_dynamodb_table.rss_items.arn
      },
      {
        # CloudWatch Logs 권한
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:*"
      }
    ]
  })
}

# 정책을 역할에 연결
resource "aws_iam_role_policy_attachment" "lambda_policy_attachment" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

# ========================================
# Lambda 배포 패키지
# ========================================
# 소스 코드를 ZIP 파일로 압축

# 먼저 requirements.txt의 패키지를 설치한 디렉토리 생성
resource "null_resource" "pip_install" {
  triggers = {
    requirements = filemd5("${path.module}/../requirements.txt")
    lambda_code  = filemd5("${path.module}/../lambda_function.py")
  }
  
  provisioner "local-exec" {
    command = <<-EOT
      mkdir -p ${path.module}/package
      pip install -r ${path.module}/../requirements.txt -t ${path.module}/package --quiet
      cp -r ${path.module}/../src ${path.module}/package/
      cp ${path.module}/../lambda_function.py ${path.module}/package/
    EOT
  }
}

# ZIP 파일 생성
data "archive_file" "lambda_package" {
  type        = "zip"
  source_dir  = "${path.module}/package"
  output_path = "${path.module}/lambda-deployment.zip"
  
  depends_on = [null_resource.pip_install]
}

# ========================================
# Lambda 함수
# ========================================

resource "aws_lambda_function" "rss_parsing" {
  function_name    = var.lambda_function_name
  filename         = data.archive_file.lambda_package.output_path
  source_code_hash = data.archive_file.lambda_package.output_base64sha256
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.11"
  timeout          = 60
  memory_size      = 256
  
  environment {
    variables = {
      TEAMS_WEBHOOK_URL = var.teams_webhook_url
      DYNAMODB_TABLE    = aws_dynamodb_table.rss_items.name
    }
  }
  
  # Lambda 함수가 IAM 역할이 준비될 때까지 대기
  depends_on = [
    aws_iam_role_policy_attachment.lambda_policy_attachment,
    aws_dynamodb_table.rss_items
  ]
}

# CloudWatch Logs 그룹 (명시적으로 생성)
resource "aws_cloudwatch_log_group" "lambda_logs" {
  name              = "/aws/lambda/${var.lambda_function_name}"
  retention_in_days = 7  # 로그 보관 기간 (일)
}

# ========================================
# EventBridge 스케줄
# ========================================
# 오전 8시, 오후 8시 실행 스케줄

# 오전 8시 (한국시간 = UTC 23:00)
resource "aws_cloudwatch_event_rule" "schedule_8am" {
  name                = "${var.lambda_function_name}-8am"
  description         = "RSS parsing - 8AM KST"
  schedule_expression = "cron(0 23 * * ? *)"
}

resource "aws_cloudwatch_event_target" "lambda_8am" {
  rule      = aws_cloudwatch_event_rule.schedule_8am.name
  target_id = "Lambda"
  arn       = aws_lambda_function.rss_parsing.arn
}

# Lambda가 EventBridge로부터 호출될 수 있도록 권한 부여
resource "aws_lambda_permission" "allow_eventbridge_8am" {
  statement_id  = "AllowExecutionFromEventBridge8AM"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.rss_parsing.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.schedule_8am.arn
}

# 오후 8시 (한국시간 = UTC 11:00)
resource "aws_cloudwatch_event_rule" "schedule_8pm" {
  name                = "${var.lambda_function_name}-8pm"
  description         = "RSS parsing - 8PM KST"
  schedule_expression = "cron(0 11 * * ? *)"
}

resource "aws_cloudwatch_event_target" "lambda_8pm" {
  rule      = aws_cloudwatch_event_rule.schedule_8am.name
  target_id = "Lambda"
  arn       = aws_lambda_function.rss_parsing.arn
}

resource "aws_lambda_permission" "allow_eventbridge_8pm" {
  statement_id  = "AllowExecutionFromEventBridge8PM"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.rss_parsing.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.schedule_8pm.arn
}

# ========================================
# Data Sources
# ========================================
# 현재 AWS 계정 정보를 가져옵니다

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
