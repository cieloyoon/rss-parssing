#!/bin/bash

# Lambda 배포 스크립트

set -e

echo "=== Lambda 배포 패키지 준비 ==="

# 배포 디렉토리 생성
DEPLOY_DIR="lambda-deploy"
rm -rf $DEPLOY_DIR
mkdir -p $DEPLOY_DIR

# 소스 코드 복사
cp -r src $DEPLOY_DIR/
cp lambda_function.py $DEPLOY_DIR/

# 의존성 설치 (현재 디렉토리로)
echo "패키지 설치 중..."
pip install -r requirements.txt -t $DEPLOY_DIR

# zip 파일 생성
echo "배포 패키지 압축 중..."
cd $DEPLOY_DIR
zip -r ../lambda-deployment.zip . -q
cd ..

# 정리
rm -rf $DEPLOY_DIR

echo "✅ 배포 패키지 생성 완료: lambda-deployment.zip"
echo ""
echo "다음 단계:"
echo "1. AWS CLI로 DynamoDB 테이블 생성:"
echo "   aws dynamodb create-table \\"
echo "     --table-name rss-sent-items \\"
echo "     --attribute-definitions AttributeName=item_id,AttributeType=S \\"
echo "     --key-schema AttributeName=item_id,KeyType=HASH \\"
echo "     --billing-mode PAY_PER_REQUEST"
echo ""
echo "2. Lambda 함수 생성 (처음 배포 시):"
echo "   aws lambda create-function \\"
echo "     --function-name rss-parsing \\"
echo "     --runtime python3.11 \\"
echo "     --role arn:aws:iam::YOUR_ACCOUNT_ID:role/lambda-execution-role \\"
echo "     --handler lambda_function.lambda_handler \\"
echo "     --zip-file fileb://lambda-deployment.zip \\"
echo "     --timeout 60 \\"
echo "     --memory-size 256 \\"
echo "     --environment Variables={TEAMS_WEBHOOK_URL='YOUR_WEBHOOK_URL'}"
echo ""
echo "3. Lambda 함수 업데이트 (기존 함수 업데이트 시):"
echo "   aws lambda update-function-code \\"
echo "     --function-name rss-parsing \\"
echo "     --zip-file fileb://lambda-deployment.zip"
echo ""
echo "4. 환경변수 설정:"
echo "   aws lambda update-function-configuration \\"
echo "     --function-name rss-parsing \\"
echo "     --environment Variables={TEAMS_WEBHOOK_URL='YOUR_WEBHOOK_URL'}"
echo ""
echo "5. EventBridge 스케줄 설정:"
echo "   - 한국시간 08:00 (UTC 23:00): cron(0 23 * * ? *)"
echo "   - 한국시간 20:00 (UTC 11:00): cron(0 11 * * ? *)"

