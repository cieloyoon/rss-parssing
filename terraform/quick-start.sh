#!/bin/bash

# Terraform 빠른 시작 스크립트
# 이 스크립트는 Terraform을 처음 사용하는 분들을 위한 도우미입니다

set -e

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}================================${NC}"
echo -e "${BLUE}  Terraform 빠른 시작${NC}"
echo -e "${BLUE}================================${NC}"
echo ""

# 1. Terraform 설치 확인
echo -n "1. Terraform 설치 확인... "
if command -v terraform &> /dev/null; then
    VERSION=$(terraform version | head -n1)
    echo -e "${GREEN}✅ $VERSION${NC}"
else
    echo -e "${RED}❌ Terraform이 설치되지 않음${NC}"
    echo ""
    echo "Terraform을 설치하세요:"
    echo "  ${YELLOW}brew tap hashicorp/tap${NC}"
    echo "  ${YELLOW}brew install hashicorp/tap/terraform${NC}"
    exit 1
fi

# 2. terraform 디렉토리로 이동
cd "$(dirname "$0")"
echo -e "${GREEN}✅ terraform 디렉토리로 이동${NC}"

# 3. terraform.tfvars 파일 확인
echo ""
echo -n "2. 변수 파일 확인... "
if [ ! -f "terraform.tfvars" ]; then
    echo -e "${YELLOW}⚠️  terraform.tfvars 파일 없음${NC}"
    echo ""
    echo "terraform.tfvars 파일을 생성합니다..."
    
    if [ -f "terraform.tfvars.example" ]; then
        cp terraform.tfvars.example terraform.tfvars
        echo -e "${GREEN}✅ terraform.tfvars 파일 생성 완료${NC}"
        echo ""
        echo -e "${YELLOW}중요: terraform.tfvars 파일을 편집하여 Teams Webhook URL을 입력하세요!${NC}"
        echo ""
        read -p "지금 편집하시겠습니까? [y/N]: " EDIT
        if [[ $EDIT =~ ^[Yy]$ ]]; then
            ${EDITOR:-vim} terraform.tfvars
        else
            echo ""
            echo "나중에 다음 명령어로 편집하세요:"
            echo "  ${YELLOW}vim terraform.tfvars${NC}"
            echo ""
            exit 0
        fi
    else
        echo -e "${RED}❌ terraform.tfvars.example 파일도 없습니다${NC}"
        exit 1
    fi
else
    echo -e "${GREEN}✅ terraform.tfvars 존재${NC}"
fi

# 4. Terraform 초기화
echo ""
echo "3. Terraform 초기화..."
terraform init

# 5. Terraform 검증
echo ""
echo "4. Terraform 구성 검증..."
terraform validate

# 6. Terraform 계획
echo ""
echo "5. Terraform 계획 (어떤 리소스가 생성될지 미리보기)..."
terraform plan

# 7. 적용 확인
echo ""
echo -e "${BLUE}================================${NC}"
echo -e "${GREEN}✅ Terraform 계획 완료!${NC}"
echo ""
echo "위의 계획을 확인하고, 적용하려면:"
echo "  ${YELLOW}terraform apply${NC}"
echo ""
echo "또는 자동으로 적용 (확인 없이):"
echo "  ${YELLOW}terraform apply -auto-approve${NC}"
echo ""
echo "리소스를 모두 삭제하려면:"
echo "  ${YELLOW}terraform destroy${NC}"
echo ""
echo -e "${BLUE}================================${NC}"
