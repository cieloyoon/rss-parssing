#!/bin/bash

# AWS Lambda + EventBridge + DynamoDB 완전 배포 가이드
# RSS 파싱 프로젝트를 처음부터 끝까지 배포하는 스크립트

set -e

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 함수: 제목 출력
print_title() {
    echo ""
    echo -e "${BLUE}======================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}======================================${NC}"
    echo ""
}

# 함수: 성공 메시지
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

# 함수: 경고 메시지
print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# 함수: 에러 메시지
print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# 함수: 정보 메시지
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# 함수: 사용자 확인
confirm() {
    read -p "$(echo -e ${YELLOW}$1 [y/N]: ${NC})" -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        return 1
    fi
    return 0
}

# 프로젝트 변수
PROJECT_NAME="rss-parsing"
TABLE_NAME="rss-sent-items"
ROLE_NAME="lambda-rss-parsing-role"
POLICY_NAME="lambda-rss-parsing-policy"

print_title "AWS Lambda RSS 파싱 프로젝트 배포 시작"

# ====================================
# 1. AWS CLI 설정 확인
# ====================================
print_title "1단계: AWS CLI 설정 확인"

if ! aws sts get-caller-identity &> /dev/null; then
    print_error "AWS CLI가 설정되지 않았습니다."
    echo ""
    echo "AWS CLI를 설정하려면 다음 명령어를 실행하세요:"
    echo "  aws configure"
    echo ""
    echo "필요한 정보:"
    echo "  - AWS Access Key ID"
    echo "  - AWS Secret Access Key"
    echo "  - Default region (예: ap-northeast-2)"
    echo "  - Default output format (json 권장)"
    echo ""
    print_info "AWS IAM에서 액세스 키를 생성하세요: https://console.aws.amazon.com/iam/"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region || echo "ap-northeast-2")

print_success "AWS 계정 연결됨"
print_info "계정 ID: $ACCOUNT_ID"
print_info "리전: $REGION"

# ====================================
# 2. 환경변수 설정
# ====================================
print_title "2단계: 환경변수 설정"

if [ -z "$TEAMS_WEBHOOK_URL" ]; then
    print_warning "TEAMS_WEBHOOK_URL 환경변수가 설정되지 않았습니다."
    echo ""
    read -p "Teams Webhook URL을 입력하세요: " TEAMS_WEBHOOK_URL
    
    if [ -z "$TEAMS_WEBHOOK_URL" ]; then
        print_error "Webhook URL이 필요합니다."
        exit 1
    fi
fi

print_success "Teams Webhook URL 설정 완료"

# ====================================
# 3. IAM 역할 생성
# ====================================
print_title "3단계: IAM 역할 생성"

# 신뢰 정책 파일 생성
cat > /tmp/trust-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF

# IAM 역할 생성 (이미 있으면 스킵)
if aws iam get-role --role-name $ROLE_NAME &> /dev/null; then
    print_warning "IAM 역할이 이미 존재합니다: $ROLE_NAME"
else
    aws iam create-role \
        --role-name $ROLE_NAME \
        --assume-role-policy-document file:///tmp/trust-policy.json \
        --description "Lambda execution role for RSS parsing"
    
    print_success "IAM 역할 생성 완료: $ROLE_NAME"
fi

ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE_NAME}"

# IAM 정책 생성
cat > /tmp/lambda-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "dynamodb:GetItem",
        "dynamodb:PutItem",
        "dynamodb:Query",
        "dynamodb:Scan",
        "dynamodb:DescribeTable"
      ],
      "Resource": "arn:aws:dynamodb:${REGION}:${ACCOUNT_ID}:table/${TABLE_NAME}"
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:${REGION}:${ACCOUNT_ID}:*"
    }
  ]
}
EOF

# 정책 생성 (이미 있으면 스킵)
POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}"
if aws iam get-policy --policy-arn $POLICY_ARN &> /dev/null; then
    print_warning "IAM 정책이 이미 존재합니다: $POLICY_NAME"
else
    aws iam create-policy \
        --policy-name $POLICY_NAME \
        --policy-document file:///tmp/lambda-policy.json \
        --description "DynamoDB and CloudWatch Logs permissions for Lambda"
    
    print_success "IAM 정책 생성 완료: $POLICY_NAME"
fi

# 정책을 역할에 연결
if aws iam list-attached-role-policies --role-name $ROLE_NAME | grep -q $POLICY_NAME; then
    print_warning "정책이 이미 역할에 연결되어 있습니다"
else
    aws iam attach-role-policy \
        --role-name $ROLE_NAME \
        --policy-arn $POLICY_ARN
    
    print_success "정책을 역할에 연결 완료"
fi

print_info "IAM 역할이 전파될 때까지 10초 대기 중..."
sleep 10

# ====================================
# 4. DynamoDB 테이블 생성
# ====================================
print_title "4단계: DynamoDB 테이블 생성"

if aws dynamodb describe-table --table-name $TABLE_NAME &> /dev/null; then
    print_warning "DynamoDB 테이블이 이미 존재합니다: $TABLE_NAME"
else
    aws dynamodb create-table \
        --table-name $TABLE_NAME \
        --attribute-definitions AttributeName=item_id,AttributeType=S \
        --key-schema AttributeName=item_id,KeyType=HASH \
        --billing-mode PAY_PER_REQUEST \
        --region $REGION
    
    print_success "DynamoDB 테이블 생성 완료: $TABLE_NAME"
    print_info "테이블이 활성화될 때까지 대기 중..."
    
    aws dynamodb wait table-exists --table-name $TABLE_NAME
    print_success "테이블 활성화 완료"
fi

# ====================================
# 5. Lambda 배포 패키지 생성
# ====================================
print_title "5단계: Lambda 배포 패키지 생성"

./deploy.sh

if [ ! -f "lambda-deployment.zip" ]; then
    print_error "배포 패키지 생성 실패"
    exit 1
fi

print_success "배포 패키지 생성 완료: lambda-deployment.zip"

# ====================================
# 6. Lambda 함수 생성 또는 업데이트
# ====================================
print_title "6단계: Lambda 함수 배포"

if aws lambda get-function --function-name $PROJECT_NAME &> /dev/null; then
    print_warning "Lambda 함수가 이미 존재합니다. 코드를 업데이트합니다."
    
    aws lambda update-function-code \
        --function-name $PROJECT_NAME \
        --zip-file fileb://lambda-deployment.zip \
        --region $REGION
    
    print_success "Lambda 함수 코드 업데이트 완료"
    
    # 환경변수 업데이트
    aws lambda update-function-configuration \
        --function-name $PROJECT_NAME \
        --environment Variables="{TEAMS_WEBHOOK_URL=${TEAMS_WEBHOOK_URL},DYNAMODB_TABLE=${TABLE_NAME}}" \
        --region $REGION
    
    print_success "Lambda 함수 환경변수 업데이트 완료"
else
    print_info "새 Lambda 함수 생성 중..."
    
    aws lambda create-function \
        --function-name $PROJECT_NAME \
        --runtime python3.11 \
        --role $ROLE_ARN \
        --handler lambda_function.lambda_handler \
        --zip-file fileb://lambda-deployment.zip \
        --timeout 60 \
        --memory-size 256 \
        --environment Variables="{TEAMS_WEBHOOK_URL=${TEAMS_WEBHOOK_URL},DYNAMODB_TABLE=${TABLE_NAME}}" \
        --region $REGION
    
    print_success "Lambda 함수 생성 완료: $PROJECT_NAME"
fi

LAMBDA_ARN="arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:${PROJECT_NAME}"

# ====================================
# 7. EventBridge 스케줄 생성
# ====================================
print_title "7단계: EventBridge 스케줄 설정"

# 오전 8시 (한국시간 = UTC 23:00)
RULE_8AM="${PROJECT_NAME}-8am"
if aws events describe-rule --name $RULE_8AM &> /dev/null; then
    print_warning "EventBridge 규칙이 이미 존재합니다: $RULE_8AM"
else
    aws events put-rule \
        --name $RULE_8AM \
        --schedule-expression "cron(0 23 * * ? *)" \
        --description "RSS parsing - 8AM KST" \
        --region $REGION
    
    print_success "EventBridge 규칙 생성: $RULE_8AM (오전 8시)"
fi

# 오후 8시 (한국시간 = UTC 11:00)
RULE_8PM="${PROJECT_NAME}-8pm"
if aws events describe-rule --name $RULE_8PM &> /dev/null; then
    print_warning "EventBridge 규칙이 이미 존재합니다: $RULE_8PM"
else
    aws events put-rule \
        --name $RULE_8PM \
        --schedule-expression "cron(0 11 * * ? *)" \
        --description "RSS parsing - 8PM KST" \
        --region $REGION
    
    print_success "EventBridge 규칙 생성: $RULE_8PM (오후 8시)"
fi

# Lambda에 타겟 연결
aws events put-targets \
    --rule $RULE_8AM \
    --targets "Id"="1","Arn"="$LAMBDA_ARN" \
    --region $REGION

aws events put-targets \
    --rule $RULE_8PM \
    --targets "Id"="1","Arn"="$LAMBDA_ARN" \
    --region $REGION

print_success "EventBridge 타겟 연결 완료"

# Lambda에 EventBridge 권한 부여
aws lambda add-permission \
    --function-name $PROJECT_NAME \
    --statement-id allow-eventbridge-8am \
    --action 'lambda:InvokeFunction' \
    --principal events.amazonaws.com \
    --source-arn "arn:aws:events:${REGION}:${ACCOUNT_ID}:rule/${RULE_8AM}" \
    --region $REGION \
    &> /dev/null || print_warning "권한이 이미 존재합니다 (8am)"

aws lambda add-permission \
    --function-name $PROJECT_NAME \
    --statement-id allow-eventbridge-8pm \
    --action 'lambda:InvokeFunction' \
    --principal events.amazonaws.com \
    --source-arn "arn:aws:events:${REGION}:${ACCOUNT_ID}:rule/${RULE_8PM}" \
    --region $REGION \
    &> /dev/null || print_warning "권한이 이미 존재합니다 (8pm)"

print_success "Lambda 실행 권한 부여 완료"

# ====================================
# 8. 테스트 실행
# ====================================
print_title "8단계: Lambda 함수 테스트"

if confirm "Lambda 함수를 지금 테스트하시겠습니까?"; then
    print_info "Lambda 함수 실행 중... (최대 60초 소요)"
    
    aws lambda invoke \
        --function-name $PROJECT_NAME \
        --region $REGION \
        --log-type Tail \
        --query 'LogResult' \
        --output text \
        /tmp/lambda-output.json | base64 --decode
    
    echo ""
    print_info "Lambda 실행 결과:"
    cat /tmp/lambda-output.json | python3 -m json.tool
    echo ""
    
    print_success "테스트 실행 완료!"
fi

# ====================================
# 완료
# ====================================
print_title "🎉 배포 완료!"

echo ""
print_success "모든 리소스가 성공적으로 배포되었습니다!"
echo ""
print_info "생성된 리소스:"
echo "  • IAM 역할: $ROLE_NAME"
echo "  • IAM 정책: $POLICY_NAME"
echo "  • DynamoDB 테이블: $TABLE_NAME"
echo "  • Lambda 함수: $PROJECT_NAME"
echo "  • EventBridge 규칙: $RULE_8AM (오전 8시)"
echo "  • EventBridge 규칙: $RULE_8PM (오후 8시)"
echo ""
print_info "스케줄:"
echo "  • 매일 오전 8시 (한국시간)"
echo "  • 매일 오후 8시 (한국시간)"
echo ""
print_info "AWS Console 링크:"
echo "  • Lambda: https://console.aws.amazon.com/lambda/home?region=${REGION}#/functions/${PROJECT_NAME}"
echo "  • DynamoDB: https://console.aws.amazon.com/dynamodbv2/home?region=${REGION}#table?name=${TABLE_NAME}"
echo "  • EventBridge: https://console.aws.amazon.com/events/home?region=${REGION}#/rules"
echo "  • CloudWatch Logs: https://console.aws.amazon.com/cloudwatch/home?region=${REGION}#logsV2:log-groups/log-group/\$252Faws\$252Flambda\$252F${PROJECT_NAME}"
echo ""
print_info "다음 명령어로 로그를 확인할 수 있습니다:"
echo "  aws logs tail /aws/lambda/${PROJECT_NAME} --follow"
echo ""
