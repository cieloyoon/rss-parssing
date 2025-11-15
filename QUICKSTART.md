# AWS 배포 빠른 시작 가이드 🚀

**소요 시간:** 약 10분  
**난이도:** 초보자 친화적

---

## ⚡ 3단계로 끝내기

### 1️⃣ AWS CLI 설정 (최초 1회만)

```bash
aws configure
```

필요한 정보:
- **AWS Access Key ID**: [IAM에서 생성](https://console.aws.amazon.com/iam/)
- **AWS Secret Access Key**: 위에서 같이 받음
- **Region**: `ap-northeast-2` (서울)
- **Output format**: `json`

확인:
```bash
aws sts get-caller-identity
```

### 2️⃣ Teams Webhook URL 설정

Teams 채널 → 커넥터 → Incoming Webhook 생성 후:

```bash
export TEAMS_WEBHOOK_URL="https://infocz0122.webhook.office.com/webhookb2/..."
```

### 3️⃣ 배포 실행

```bash
./setup-aws.sh
```

끝! 🎉

---

## 📋 배포 스크립트가 하는 일

자동으로 다음을 수행합니다:

```
✅ AWS 연결 확인
✅ IAM 역할 생성 (lambda-rss-parsing-role)
✅ IAM 정책 생성 (DynamoDB + CloudWatch 권한)
✅ DynamoDB 테이블 생성 (rss-sent-items)
✅ Lambda 배포 패키지 생성 (.zip)
✅ Lambda 함수 배포 (rss-parsing)
✅ EventBridge 스케줄 설정
   • 오전 8시 (한국시간)
   • 오후 8시 (한국시간)
✅ 테스트 실행
```

---

## 🎯 바로 시작하기

### 완전 자동 (권장)

```bash
# 1. Webhook URL 설정
export TEAMS_WEBHOOK_URL="YOUR_WEBHOOK_URL"

# 2. 배포
./setup-aws.sh
```

### 수동 입력 방식

```bash
# 배포 스크립트 실행 (Webhook URL 입력 프롬프트 표시)
./setup-aws.sh
```

---

## 🧪 배포 후 확인

### 즉시 테스트

```bash
# Lambda 함수 수동 실행
aws lambda invoke \
  --function-name rss-parsing \
  --log-type Tail \
  --query 'LogResult' \
  --output text \
  /tmp/output.json | base64 --decode

# 결과 확인
cat /tmp/output.json | python3 -m json.tool
```

### Teams 확인

Teams 채널에 RSS 피드 메시지가 표시되는지 확인하세요.

### 로그 확인

```bash
# 실시간 로그 보기
aws logs tail /aws/lambda/rss-parsing --follow
```

---

## 🔧 문제 발생 시

### AWS CLI 오류

```bash
# 재설정
aws configure

# 연결 확인
aws sts get-caller-identity
```

### 권한 오류

IAM Console에서 본인 계정에 **AdministratorAccess** 추가

### 상세 가이드

문제가 계속되면 `AWS_SETUP_GUIDE.md` 참조

---

## 🔄 코드 수정 후 재배포

```bash
# 스크립트 재실행 (자동으로 업데이트)
./setup-aws.sh
```

---

## 🗑️ 전체 삭제

```bash
# 모든 리소스 제거
aws lambda delete-function --function-name rss-parsing

aws events remove-targets --rule rss-parsing-8am --ids 1
aws events remove-targets --rule rss-parsing-8pm --ids 1
aws events delete-rule --name rss-parsing-8am
aws events delete-rule --name rss-parsing-8pm

aws dynamodb delete-table --table-name rss-sent-items

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws iam detach-role-policy \
  --role-name lambda-rss-parsing-role \
  --policy-arn arn:aws:iam::${ACCOUNT_ID}:policy/lambda-rss-parsing-policy
  
aws iam delete-policy \
  --policy-arn arn:aws:iam::${ACCOUNT_ID}:policy/lambda-rss-parsing-policy
  
aws iam delete-role --role-name lambda-rss-parsing-role
```

---

## 💡 팁

- **비용:** 프리티어 범위 내 무료
- **스케줄:** 한국시간 오전 8시, 오후 8시
- **중복 체크:** DynamoDB로 자동 관리
- **로그:** CloudWatch에서 모든 실행 기록 확인 가능

---

## 📞 도움이 필요하면

1. `AWS_SETUP_GUIDE.md` - 상세한 문제 해결 가이드
2. CloudWatch Logs - 실행 로그 확인
3. AWS Console - 시각적 리소스 확인

**준비 완료!** 이제 `./setup-aws.sh`를 실행하세요! 🚀
