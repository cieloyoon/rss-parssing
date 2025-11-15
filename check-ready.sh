#!/bin/bash

# AWS 배포 사전 체크 스크립트
# 배포 전 필요한 모든 것이 준비되었는지 확인

set -e

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}================================${NC}"
echo -e "${BLUE}  AWS 배포 준비 상태 체크${NC}"
echo -e "${BLUE}================================${NC}"
echo ""

READY=true

# 1. AWS CLI 설치 확인
echo -n "1. AWS CLI 설치 확인... "
if command -v aws &> /dev/null; then
    VERSION=$(aws --version 2>&1 | cut -d' ' -f1)
    echo -e "${GREEN}✅ $VERSION${NC}"
else
    echo -e "${RED}❌ 설치되지 않음${NC}"
    echo "   설치: https://aws.amazon.com/cli/"
    READY=false
fi

# 2. AWS CLI 설정 확인
echo -n "2. AWS CLI 설정 확인... "
if aws sts get-caller-identity &> /dev/null; then
    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    REGION=$(aws configure get region || echo "ap-northeast-2")
    echo -e "${GREEN}✅ 연결됨${NC}"
    echo "   계정 ID: $ACCOUNT_ID"
    echo "   리전: $REGION"
else
    echo -e "${RED}❌ 설정되지 않음${NC}"
    echo ""
    echo "   다음 명령어로 설정하세요:"
    echo "   ${YELLOW}aws configure${NC}"
    echo ""
    echo "   필요한 정보:"
    echo "   • AWS Access Key ID"
    echo "   • AWS Secret Access Key"
    echo "   • Default region: ap-northeast-2 (권장)"
    echo "   • Default output format: json (권장)"
    echo ""
    echo "   Access Key 생성: https://console.aws.amazon.com/iam/"
    READY=false
fi

# 3. Python 버전 확인
echo -n "3. Python 버전 확인... "
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version)
    echo -e "${GREEN}✅ $PYTHON_VERSION${NC}"
else
    echo -e "${RED}❌ Python3가 설치되지 않음${NC}"
    READY=false
fi

# 4. pip 확인
echo -n "4. pip 확인... "
if command -v pip3 &> /dev/null || command -v pip &> /dev/null; then
    echo -e "${GREEN}✅ 설치됨${NC}"
else
    echo -e "${RED}❌ pip가 설치되지 않음${NC}"
    READY=false
fi

# 5. requirements.txt 패키지 확인
echo -n "5. Python 패키지 확인... "
if [ -f "requirements.txt" ]; then
    echo -e "${GREEN}✅ requirements.txt 존재${NC}"
    echo "   필요한 패키지:"
    cat requirements.txt | sed 's/^/   • /'
else
    echo -e "${RED}❌ requirements.txt 없음${NC}"
    READY=false
fi

# 6. 배포 스크립트 확인
echo -n "6. 배포 스크립트 확인... "
if [ -f "deploy.sh" ] && [ -x "deploy.sh" ]; then
    echo -e "${GREEN}✅ deploy.sh 준비됨${NC}"
elif [ -f "deploy.sh" ]; then
    echo -e "${YELLOW}⚠️  실행 권한 없음${NC}"
    echo "   실행: chmod +x deploy.sh"
else
    echo -e "${RED}❌ deploy.sh 없음${NC}"
    READY=false
fi

# 7. setup-aws.sh 확인
echo -n "7. AWS 설정 스크립트 확인... "
if [ -f "setup-aws.sh" ] && [ -x "setup-aws.sh" ]; then
    echo -e "${GREEN}✅ setup-aws.sh 준비됨${NC}"
elif [ -f "setup-aws.sh" ]; then
    echo -e "${YELLOW}⚠️  실행 권한 없음${NC}"
    echo "   실행: chmod +x setup-aws.sh"
else
    echo -e "${RED}❌ setup-aws.sh 없음${NC}"
    READY=false
fi

# 8. 소스 코드 확인
echo -n "8. 소스 코드 확인... "
if [ -f "lambda_function.py" ] && [ -d "src" ]; then
    echo -e "${GREEN}✅ 코드 준비됨${NC}"
else
    echo -e "${RED}❌ 소스 코드 누락${NC}"
    READY=false
fi

# 9. Teams Webhook URL 확인
echo -n "9. Teams Webhook URL 확인... "
if [ -n "$TEAMS_WEBHOOK_URL" ]; then
    echo -e "${GREEN}✅ 설정됨${NC}"
    echo "   URL: ${TEAMS_WEBHOOK_URL:0:50}..."
else
    echo -e "${YELLOW}⚠️  환경변수 미설정${NC}"
    echo "   배포 시 입력 프롬프트가 표시됩니다"
    echo "   또는 다음 명령어로 설정:"
    echo "   ${YELLOW}export TEAMS_WEBHOOK_URL=\"your_webhook_url\"${NC}"
fi

# 10. IAM 권한 확인 (선택)
if [ "$READY" = true ] && aws sts get-caller-identity &> /dev/null; then
    echo ""
    echo -n "10. IAM 권한 체크 (선택)... "
    
    # Lambda 생성 권한 확인
    if aws lambda list-functions --max-items 1 &> /dev/null; then
        echo -e "${GREEN}✅ Lambda 권한 있음${NC}"
    else
        echo -e "${YELLOW}⚠️  Lambda 권한 부족할 수 있음${NC}"
    fi
fi

echo ""
echo -e "${BLUE}================================${NC}"

if [ "$READY" = true ]; then
    echo -e "${GREEN}✅ 모든 준비가 완료되었습니다!${NC}"
    echo ""
    echo "다음 단계:"
    echo ""
    if [ -z "$TEAMS_WEBHOOK_URL" ]; then
        echo "1. Teams Webhook URL 설정 (선택):"
        echo "   ${YELLOW}export TEAMS_WEBHOOK_URL=\"your_url\"${NC}"
        echo ""
        echo "2. 배포 실행:"
    else
        echo "1. 배포 실행:"
    fi
    echo "   ${GREEN}./setup-aws.sh${NC}"
    echo ""
    echo "또는 단계별 가이드:"
    echo "   ${BLUE}cat QUICKSTART.md${NC}"
    echo ""
else
    echo -e "${RED}❌ 일부 준비가 완료되지 않았습니다${NC}"
    echo ""
    echo "위의 ❌ 항목들을 먼저 해결하세요."
    echo ""
    echo "도움말:"
    echo "  • AWS 설정: cat AWS_SETUP_GUIDE.md"
    echo "  • 빠른 시작: cat QUICKSTART.md"
    echo ""
fi

echo -e "${BLUE}================================${NC}"
