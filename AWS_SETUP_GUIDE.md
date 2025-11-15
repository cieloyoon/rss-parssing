# AWS 배포 완전 가이드 📚

이 문서는 AWS를 처음 사용하는 분들을 위한 **완전한 배포 가이드**입니다.

---

## 🎯 배포 전 준비사항

### 1️⃣ AWS 계정 생성

AWS 계정이 없다면:
1. [AWS 회원가입](https://aws.amazon.com/ko/)
2. 신용카드 등록 (프리티어 사용 가능)

### 2️⃣ AWS CLI 설정

#### AWS Access Key 생성

1. [AWS IAM Console](https://console.aws.amazon.com/iam/) 접속
2. 왼쪽 메뉴 → **Users** → 본인 계정 선택
3. **Security credentials** 탭
4. **Access keys** → **Create access key**
5. Use case: **Command Line Interface (CLI)** 선택
6. **Access Key ID**와 **Secret Access Key** 복사 (한 번만 표시됨!)

#### AWS CLI 설정 명령

```bash
aws configure
```

입력 정보:
```
AWS Access Key ID: [위에서 복사한 Access Key ID]
AWS Secret Access Key: [위에서 복사한 Secret Access Key]
Default region name: ap-northeast-2  # 서울 리전 권장
Default output format: json
```

#### 설정 확인

```bash
aws sts get-caller-identity
```

성공 시 계정 정보가 표시됩니다:
```json
{
    "UserId": "AIDXXXXXXXXXXXXXXXX",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/your-username"
}
```

### 3️⃣ Teams Webhook URL 준비

Microsoft Teams에서 Incoming Webhook 생성:

1. Teams 채널 → **...** (더보기) → **커넥터**
2. **Incoming Webhook** 검색 → **구성**
3. Webhook 이름 입력 (예: RSS 알림)
4. **만들기**
5. 생성된 URL 복사

---

## 🚀 배포 실행 (한 번에 끝!)

### 방법 1: 자동 배포 스크립트 (권장)

```bash
# Teams Webhook URL을 환경변수로 설정
export TEAMS_WEBHOOK_URL="https://infocz0122.webhook.office.com/webhookb2/..."

# 자동 배포 실행
./setup-aws.sh
```

이 스크립트는 다음을 **자동으로** 수행합니다:
1. ✅ AWS CLI 설정 확인
2. ✅ IAM 역할 및 정책 생성
3. ✅ DynamoDB 테이블 생성
4. ✅ Lambda 배포 패키지 생성
5. ✅ Lambda 함수 배포
6. ✅ EventBridge 스케줄 설정 (오전 8시, 오후 8시)
7. ✅ 테스트 실행

### 방법 2: 수동 단계별 배포

Teams Webhook URL을 먼저 설정하지 않았다면, 스크립트 실행 중 입력 프롬프트가 나타납니다.

```bash
./setup-aws.sh
# 프롬프트에서 Webhook URL 입력
```

---

## 🧪 테스트

### Lambda 함수 수동 실행

```bash
aws lambda invoke \
  --function-name rss-parsing \
  --log-type Tail \
  --query 'LogResult' \
  --output text \
  /tmp/output.json | base64 --decode

# 결과 확인
cat /tmp/output.json | python3 -m json.tool
```

### 실시간 로그 확인

```bash
aws logs tail /aws/lambda/rss-parsing --follow
```

### Teams 채널 확인

Lambda 실행 후 Teams 채널에 RSS 피드 메시지가 표시되는지 확인하세요.

---

## 📊 배포된 리소스 확인

### AWS Console 링크

실행 후 출력된 링크로 접속하거나:

1. **Lambda 함수**
   - [Lambda Console](https://console.aws.amazon.com/lambda/)
   - 함수명: `rss-parsing`

2. **DynamoDB 테이블**
   - [DynamoDB Console](https://console.aws.amazon.com/dynamodbv2/)
   - 테이블명: `rss-sent-items`

3. **EventBridge 규칙**
   - [EventBridge Console](https://console.aws.amazon.com/events/)
   - 규칙: `rss-parsing-8am`, `rss-parsing-8pm`

4. **CloudWatch Logs**
   - [CloudWatch Console](https://console.aws.amazon.com/cloudwatch/)
   - 로그 그룹: `/aws/lambda/rss-parsing`

### CLI로 확인

```bash
# Lambda 함수 목록
aws lambda list-functions --query 'Functions[?FunctionName==`rss-parsing`]'

# DynamoDB 테이블 확인
aws dynamodb describe-table --table-name rss-sent-items

# EventBridge 규칙 확인
aws events list-rules --name-prefix rss-parsing
```

---

## 🔧 문제 해결

### 1. AWS CLI 설정 오류

**증상:** `The security token included in the request is invalid`

**해결:**
```bash
# AWS CLI 재설정
aws configure

# 자격 증명 확인
aws sts get-caller-identity
```

### 2. IAM 권한 부족

**증상:** `User is not authorized to perform: iam:CreateRole`

**해결:**
AWS 계정에 관리자 권한이 필요합니다.
1. IAM Console → Users → 본인 계정
2. Permissions → Add permissions
3. **AdministratorAccess** 정책 추가 (또는 아래 최소 권한)

**최소 필요 권한:**
- `IAMFullAccess` - IAM 역할/정책 생성
- `AWSLambda_FullAccess` - Lambda 함수 관리
- `AmazonDynamoDBFullAccess` - DynamoDB 테이블 관리
- `AmazonEventBridgeFullAccess` - EventBridge 규칙 관리

### 3. Lambda 실행 실패

**증상:** Teams에 메시지가 전송되지 않음

**디버깅:**
```bash
# 최근 로그 확인
aws logs tail /aws/lambda/rss-parsing --follow

# Lambda 함수 직접 실행하여 에러 확인
aws lambda invoke --function-name rss-parsing /tmp/output.json
cat /tmp/output.json
```

**흔한 원인:**
- Webhook URL이 잘못됨 → 환경변수 재설정
- DynamoDB 권한 없음 → IAM 정책 확인
- 타임아웃 → Lambda 타임아웃 늘리기 (현재 60초)

### 4. EventBridge 스케줄이 작동하지 않음

**확인:**
```bash
# 규칙 상태 확인 (ENABLED인지 확인)
aws events describe-rule --name rss-parsing-8am
aws events describe-rule --name rss-parsing-8pm

# 타겟이 제대로 연결되었는지 확인
aws events list-targets-by-rule --rule rss-parsing-8am
```

**해결:**
규칙이 비활성화되어 있다면:
```bash
aws events enable-rule --name rss-parsing-8am
aws events enable-rule --name rss-parsing-8pm
```

### 5. DynamoDB 테이블 접근 오류

**증상:** `AccessDeniedException`

**해결:**
IAM 역할에 DynamoDB 권한이 제대로 연결되었는지 확인:
```bash
aws iam list-attached-role-policies --role-name lambda-rss-parsing-role
```

---

## 🔄 업데이트 방법

코드 변경 후 재배포:

```bash
# 코드만 업데이트
./deploy.sh
aws lambda update-function-code \
  --function-name rss-parsing \
  --zip-file fileb://lambda-deployment.zip

# 환경변수 변경
aws lambda update-function-configuration \
  --function-name rss-parsing \
  --environment Variables="{TEAMS_WEBHOOK_URL='NEW_URL',DYNAMODB_TABLE='rss-sent-items'}"
```

또는 전체 재배포:
```bash
./setup-aws.sh
```

---

## 🗑️ 리소스 삭제 (배포 취소)

```bash
# Lambda 함수 삭제
aws lambda delete-function --function-name rss-parsing

# EventBridge 규칙 삭제
aws events remove-targets --rule rss-parsing-8am --ids 1
aws events remove-targets --rule rss-parsing-8pm --ids 1
aws events delete-rule --name rss-parsing-8am
aws events delete-rule --name rss-parsing-8pm

# DynamoDB 테이블 삭제
aws dynamodb delete-table --table-name rss-sent-items

# IAM 정책 분리 및 삭제
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws iam detach-role-policy \
  --role-name lambda-rss-parsing-role \
  --policy-arn arn:aws:iam::${ACCOUNT_ID}:policy/lambda-rss-parsing-policy
aws iam delete-policy \
  --policy-arn arn:aws:iam::${ACCOUNT_ID}:policy/lambda-rss-parsing-policy
aws iam delete-role --role-name lambda-rss-parsing-role
```

---

## 💰 비용

### 프리티어 내 사용량 (무료)

- **Lambda:** 월 100만 요청, 40만 GB-초 컴퓨팅 시간
  - 이 프로젝트: 하루 2회 = 월 60회 (무료)
  
- **DynamoDB:** 25GB 저장, 25 RCU/WCU
  - 이 프로젝트: ~1MB 저장 (무료)
  
- **EventBridge:** 무료

**예상 비용:** $0/월 (프리티어 범위 내)

### 프리티어 이후 (예상)

- Lambda: $0.20/100만 요청
- DynamoDB: $0.25/GB (저장)
- **총 예상:** $0.01/월 미만

---

## 📞 지원

문제가 발생하면:
1. CloudWatch Logs 확인
2. AWS 포럼 검색
3. GitHub Issues 생성

---

## ✅ 체크리스트

배포 전:
- [ ] AWS 계정 생성
- [ ] AWS CLI 설치 및 설정
- [ ] Teams Webhook URL 준비

배포 후:
- [ ] Lambda 함수 테스트 실행
- [ ] Teams 채널에 메시지 수신 확인
- [ ] CloudWatch Logs 확인
- [ ] EventBridge 규칙 활성화 확인

완료! 🎉
