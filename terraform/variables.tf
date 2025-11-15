# Variables (변수)
# 재사용 가능한 값들을 정의합니다
# terraform.tfvars 파일에서 실제 값을 설정할 수 있습니다

# ========================================
# AWS 기본 설정
# ========================================

variable "aws_region" {
  description = "AWS 리전 (서울: ap-northeast-2)"
  type        = string
  default     = "ap-northeast-2"
}

variable "environment" {
  description = "환경 (dev, staging, production)"
  type        = string
  default     = "production"
}

# ========================================
# DynamoDB 설정
# ========================================

variable "dynamodb_table_name" {
  description = "DynamoDB 테이블 이름 (중복 체크용)"
  type        = string
  default     = "rss-sent-items"
}

# ========================================
# Lambda 설정
# ========================================

variable "lambda_function_name" {
  description = "Lambda 함수 이름"
  type        = string
  default     = "rss-parsing"
}

variable "lambda_role_name" {
  description = "Lambda IAM 역할 이름"
  type        = string
  default     = "lambda-rss-parsing-role"
}

variable "lambda_timeout" {
  description = "Lambda 함수 타임아웃 (초)"
  type        = number
  default     = 60
}

variable "lambda_memory_size" {
  description = "Lambda 함수 메모리 크기 (MB)"
  type        = number
  default     = 256
}

# ========================================
# 애플리케이션 설정
# ========================================

variable "teams_webhook_url" {
  description = "Microsoft Teams Incoming Webhook URL"
  type        = string
  sensitive   = true  # 민감한 정보 - 로그에 표시되지 않음
  
  validation {
    condition     = can(regex("^https://.*\\.webhook\\.office\\.com/", var.teams_webhook_url))
    error_message = "Teams Webhook URL은 https://로 시작하고 webhook.office.com을 포함해야 합니다."
  }
}

variable "rss_feeds" {
  description = "RSS 피드 URL 리스트 (선택사항)"
  type        = list(string)
  default     = []
}

# ========================================
# CloudWatch Logs 설정
# ========================================

variable "log_retention_days" {
  description = "CloudWatch Logs 보관 기간 (일)"
  type        = number
  default     = 7
  
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653], var.log_retention_days)
    error_message = "로그 보관 기간은 AWS에서 지원하는 값이어야 합니다."
  }
}
