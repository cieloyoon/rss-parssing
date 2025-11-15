# Outputs (출력)
# Terraform 적용 후 중요한 정보를 출력합니다
# 나중에 다른 곳에서 참조할 수도 있습니다

# ========================================
# AWS 계정 정보
# ========================================

output "aws_account_id" {
  description = "AWS 계정 ID"
  value       = data.aws_caller_identity.current.account_id
}

output "aws_region" {
  description = "AWS 리전"
  value       = data.aws_region.current.name
}

# ========================================
# DynamoDB
# ========================================

output "dynamodb_table_name" {
  description = "DynamoDB 테이블 이름"
  value       = aws_dynamodb_table.rss_items.name
}

output "dynamodb_table_arn" {
  description = "DynamoDB 테이블 ARN"
  value       = aws_dynamodb_table.rss_items.arn
}

# ========================================
# Lambda
# ========================================

output "lambda_function_name" {
  description = "Lambda 함수 이름"
  value       = aws_lambda_function.rss_parsing.function_name
}

output "lambda_function_arn" {
  description = "Lambda 함수 ARN"
  value       = aws_lambda_function.rss_parsing.arn
}

output "lambda_role_arn" {
  description = "Lambda IAM 역할 ARN"
  value       = aws_iam_role.lambda_role.arn
}

output "lambda_invoke_command" {
  description = "Lambda 함수 수동 실행 명령어"
  value       = "aws lambda invoke --function-name ${aws_lambda_function.rss_parsing.function_name} /tmp/output.json"
}

# ========================================
# EventBridge
# ========================================

output "eventbridge_rule_8am" {
  description = "EventBridge 규칙 이름 (오전 8시)"
  value       = aws_cloudwatch_event_rule.schedule_8am.name
}

output "eventbridge_rule_8pm" {
  description = "EventBridge 규칙 이름 (오후 8시)"
  value       = aws_cloudwatch_event_rule.schedule_8pm.name
}

# ========================================
# CloudWatch Logs
# ========================================

output "cloudwatch_log_group" {
  description = "CloudWatch Logs 그룹 이름"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

output "cloudwatch_logs_command" {
  description = "CloudWatch Logs 확인 명령어"
  value       = "aws logs tail ${aws_cloudwatch_log_group.lambda_logs.name} --follow"
}

# ========================================
# AWS Console 링크
# ========================================

output "lambda_console_url" {
  description = "Lambda 함수 콘솔 URL"
  value       = "https://console.aws.amazon.com/lambda/home?region=${data.aws_region.current.name}#/functions/${aws_lambda_function.rss_parsing.function_name}"
}

output "dynamodb_console_url" {
  description = "DynamoDB 테이블 콘솔 URL"
  value       = "https://console.aws.amazon.com/dynamodbv2/home?region=${data.aws_region.current.name}#table?name=${aws_dynamodb_table.rss_items.name}"
}

output "cloudwatch_console_url" {
  description = "CloudWatch Logs 콘솔 URL"
  value       = "https://console.aws.amazon.com/cloudwatch/home?region=${data.aws_region.current.name}#logsV2:log-groups/log-group/${replace(aws_cloudwatch_log_group.lambda_logs.name, "/", "$252F")}"
}

# ========================================
# 배포 요약
# ========================================

output "deployment_summary" {
  description = "배포 요약"
  value = {
    lambda_function  = aws_lambda_function.rss_parsing.function_name
    dynamodb_table   = aws_dynamodb_table.rss_items.name
    schedule_8am     = aws_cloudwatch_event_rule.schedule_8am.schedule_expression
    schedule_8pm     = aws_cloudwatch_event_rule.schedule_8pm.schedule_expression
    region           = data.aws_region.current.name
  }
}
