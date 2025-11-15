#!/bin/bash

# AWS CLI 대화형 설정 도우미

echo "🔑 AWS CLI 설정 도우미"
echo "===================="
echo ""
echo "이 스크립트는 AWS CLI를 설정하는 과정을 안내합니다."
echo ""

# Access Key ID 입력
echo "1️⃣ AWS Access Key ID를 입력하세요:"
echo "   (AWS IAM에서 생성한 Access Key ID)"
read -p "   Access Key ID: " ACCESS_KEY_ID

if [ -z "$ACCESS_KEY_ID" ]; then
    echo "❌ Access Key ID가 필요합니다."
    exit 1
fi

# Secret Access Key 입력
echo ""
echo "2️⃣ AWS Secret Access Key를 입력하세요:"
echo "   (Access Key 생성 시 함께 받은 Secret Key)"
read -s -p "   Secret Access Key: " SECRET_ACCESS_KEY
echo ""

if [ -z "$SECRET_ACCESS_KEY" ]; then
    echo "❌ Secret Access Key가 필요합니다."
    exit 1
fi

# Region 선택
echo ""
echo "3️⃣ AWS Region을 선택하세요:"
echo "   1) ap-northeast-2 (서울) - 권장"
echo "   2) us-east-1 (버지니아)"
echo "   3) ap-northeast-1 (도쿄)"
echo "   4) 직접 입력"
read -p "   선택 [1]: " REGION_CHOICE
REGION_CHOICE=${REGION_CHOICE:-1}

case $REGION_CHOICE in
    1) REGION="ap-northeast-2" ;;
    2) REGION="us-east-1" ;;
    3) REGION="ap-northeast-1" ;;
    4) 
        read -p "   Region 코드 입력: " REGION
        ;;
    *) REGION="ap-northeast-2" ;;
esac

# Output format
OUTPUT_FORMAT="json"

echo ""
echo "📝 설정 요약:"
echo "   Access Key ID: ${ACCESS_KEY_ID:0:8}..."
echo "   Secret Access Key: ********"
echo "   Region: $REGION"
echo "   Output format: $OUTPUT_FORMAT"
echo ""

read -p "이 설정으로 진행하시겠습니까? [y/N]: " CONFIRM

if [[ ! $CONFIRM =~ ^[Yy]$ ]]; then
    echo "❌ 취소되었습니다."
    exit 1
fi

# AWS Configure 실행
echo ""
echo "🔧 AWS CLI 설정 중..."

aws configure set aws_access_key_id "$ACCESS_KEY_ID"
aws configure set aws_secret_access_key "$SECRET_ACCESS_KEY"
aws configure set region "$REGION"
aws configure set output "$OUTPUT_FORMAT"

echo ""
echo "✅ AWS CLI 설정 완료!"
echo ""
echo "🧪 연결 테스트 중..."

if aws sts get-caller-identity &> /dev/null; then
    echo "✅ AWS 연결 성공!"
    echo ""
    aws sts get-caller-identity
    echo ""
    echo "🎉 준비 완료! 이제 다음 명령어로 배포를 시작하세요:"
    echo "   ./setup-aws.sh"
else
    echo "❌ AWS 연결 실패. 자격 증명을 확인하세요."
    exit 1
fi
