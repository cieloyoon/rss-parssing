# Terraform으로 AWS 인프라 관리하기

## 🎯 학습 목표

이 프로젝트를 통해 다음을 배웁니다:
1. Terraform 기본 개념 (Provider, Resource, Variable, Output)
2. AWS 리소스를 코드로 관리하기
3. 상태 관리 (State Management)
4. 모듈화 및 재사용

---

## 📚 Terraform 기본 개념

### 1. Infrastructure as Code (IaC)란?

인프라(서버, 네트워크, 데이터베이스 등)를 코드로 정의하고 관리하는 방법입니다.

**장점:**
- ✅ 버전 관리 가능 (Git)
- ✅ 재현 가능 (동일한 환경 반복 생성)
- ✅ 협업 용이
- ✅ 자동화
- ✅ 문서화 (코드 자체가 문서)

### 2. Terraform vs AWS CLI

| AWS CLI (현재 방식) | Terraform |
|-------------------|-----------|
| 명령어 하나씩 실행 | 한 번에 전체 인프라 정의 |
| 상태 추적 어려움 | 상태 자동 추적 |
| 재사용 어려움 | 모듈로 재사용 가능 |
| 의존성 수동 관리 | 의존성 자동 해결 |
| 롤백 어려움 | 이전 상태로 쉽게 롤백 |

### 3. Terraform 주요 구성 요소

```hcl
# Provider: 어떤 클라우드 사용할지
provider "aws" {
  region = "ap-northeast-2"
}

# Resource: 생성할 리소스
resource "aws_instance" "example" {
  ami           = "ami-12345"
  instance_type = "t2.micro"
}

# Variable: 재사용 가능한 값
variable "region" {
  default = "ap-northeast-2"
}

# Output: 결과 출력
output "instance_id" {
  value = aws_instance.example.id
}
```

---

## 🗂️ 프로젝트 구조

```
terraform/
├── README.md                 # 이 파일
├── main.tf                   # 메인 리소스 정의
├── variables.tf              # 변수 정의
├── outputs.tf                # 출력 값 정의
├── terraform.tfvars.example  # 변수 예제 파일
└── modules/                  # 재사용 가능한 모듈 (선택)
    ├── lambda/
    ├── dynamodb/
    └── eventbridge/
```

---

## 🚀 시작하기

### 1단계: Terraform 설치

**macOS (Homebrew):**
```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

**확인:**
```bash
terraform version
```

### 2단계: 프로젝트 초기화

```bash
cd terraform
terraform init
```

이 명령은:
- Provider 플러그인 다운로드
- `.terraform/` 디렉토리 생성
- 상태 파일 초기화

### 3단계: 변수 파일 설정

```bash
cp terraform.tfvars.example terraform.tfvars
# 편집: Teams Webhook URL 입력
```

### 4단계: 계획 확인 (Dry Run)

```bash
terraform plan
```

이 명령은:
- 생성/변경/삭제될 리소스 표시
- 실제로는 아무것도 하지 않음 (미리보기)

### 5단계: 적용

```bash
terraform apply
```

이 명령은:
- 계획 다시 표시
- 확인 후 실제로 리소스 생성

### 6단계: 상태 확인

```bash
terraform show
```

### 7단계: 삭제 (필요시)

```bash
terraform destroy
```

---

## 📖 우리 프로젝트에서 생성하는 리소스

### 1. IAM Role & Policy
- Lambda 실행 역할
- DynamoDB 및 CloudWatch Logs 권한

### 2. DynamoDB Table
- 테이블명: `rss-sent-items`
- Primary Key: `item_id`
- Billing Mode: PAY_PER_REQUEST

### 3. Lambda Function
- 함수명: `rss-parsing`
- Runtime: Python 3.11
- 환경변수: TEAMS_WEBHOOK_URL, DYNAMODB_TABLE

### 4. EventBridge Rules
- 오전 8시 스케줄 (cron)
- 오후 8시 스케줄 (cron)

---

## 🔄 Terraform 워크플로우

```
1. Write    → .tf 파일 작성
   ↓
2. Init     → terraform init (초기화)
   ↓
3. Plan     → terraform plan (계획 확인)
   ↓
4. Apply    → terraform apply (적용)
   ↓
5. Manage   → 필요시 수정 및 재적용
   ↓
6. Destroy  → terraform destroy (삭제)
```

---

## 💡 학습 팁

### 단계별 학습

**Level 1: 기본**
- [x] Provider 설정
- [x] 단일 Resource 생성 (DynamoDB)
- [x] Variable 사용
- [x] Output 사용

**Level 2: 중급**
- [ ] 여러 Resource 간 의존성
- [ ] Data Source 활용
- [ ] Local Values
- [ ] Count/For Each

**Level 3: 고급**
- [ ] Module 생성
- [ ] Remote State
- [ ] Workspace 관리
- [ ] Import 기존 리소스

### 디버깅 팁

```bash
# 상세 로그 보기
export TF_LOG=DEBUG
terraform apply

# 특정 리소스만 적용
terraform apply -target=aws_dynamodb_table.rss_items

# 변수 파일 지정
terraform apply -var-file="production.tfvars"
```

---

## 🎓 학습 리소스

1. **공식 문서**
   - [Terraform 공식 문서](https://www.terraform.io/docs)
   - [AWS Provider 문서](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

2. **튜토리얼**
   - [HashiCorp Learn](https://learn.hashicorp.com/terraform)
   - [AWS Workshop](https://workshops.aws/)

3. **Best Practices**
   - 민감 정보는 절대 코드에 포함하지 않기
   - State 파일 백업하기
   - 환경별로 분리하기 (dev/staging/prod)

---

## 🔍 AWS CLI vs Terraform 비교

### AWS CLI로 DynamoDB 생성:
```bash
aws dynamodb create-table \
  --table-name rss-sent-items \
  --attribute-definitions AttributeName=item_id,AttributeType=S \
  --key-schema AttributeName=item_id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

### Terraform으로 DynamoDB 생성:
```hcl
resource "aws_dynamodb_table" "rss_items" {
  name         = "rss-sent-items"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "item_id"

  attribute {
    name = "item_id"
    type = "S"
  }
}
```

**Terraform의 장점:**
- 코드가 더 읽기 쉬움
- Git으로 버전 관리
- 테이블이 이미 있으면 에러 대신 관리
- 삭제 시 `terraform destroy` 한 번으로 모든 리소스 정리

---

## 다음 단계

1. `main.tf` 파일 확인 및 이해
2. `terraform init` 실행
3. `terraform plan` 으로 미리보기
4. `terraform apply` 로 적용

**준비되셨나요?** 🚀
