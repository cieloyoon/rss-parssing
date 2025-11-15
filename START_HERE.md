# 🎯 지금 바로 시작하기

**현재 상태:** AWS 미설정  
**예상 소요 시간:** 15분

---

## ✅ 체크리스트

- [ ] AWS Access Key 생성
- [ ] AWS CLI 설정
- [ ] Teams Webhook URL 준비
- [ ] 배포 실행
- [ ] 테스트 확인

---

## 📝 단계별 가이드

### 0️⃣ 현재 상태 확인

```bash
./check-ready.sh
```

---

### 1️⃣ AWS Access Key 생성

**브라우저에서:**
1. [AWS IAM Console](https://console.aws.amazon.com/iam/home#/users) 열기
2. 본인 사용자 → Security credentials 탭
3. Create access key → CLI 선택
4. Access Key ID와 Secret Access Key 복사 📋

**또는 터미널에서 자동으로 열기:**
```bash
open "https://console.aws.amazon.com/iam/home#/users"
```

---

### 2️⃣ AWS CLI 설정

**방법 1: 대화형 도우미 (권장)**
```bash
./configure-aws.sh
```

**방법 2: 직접 설정**
```bash
aws configure
```
입력:
- Access Key ID: `[복사한 키]`
- Secret Access Key: `[복사한 키]`
- Region: `ap-northeast-2`
- Output: `json`

**확인:**
```bash
aws sts get-caller-identity
```

---

### 3️⃣ Teams Webhook URL 준비

**Teams에서:**
1. 채널 → **...** → 커넥터
2. **Incoming Webhook** → 구성
3. 이름 입력 → 만들기
4. URL 복사 📋

**터미널에서 설정:**
```bash
export TEAMS_WEBHOOK_URL="https://infocz0122.webhook.office.com/..."
```

---

### 4️⃣ 배포 실행

```bash
./setup-aws.sh
```

이 스크립트가 자동으로:
- ✅ IAM 역할 생성
- ✅ DynamoDB 테이블 생성
- ✅ Lambda 함수 배포
- ✅ EventBridge 스케줄 설정
- ✅ 테스트 실행

**소요 시간:** 약 3-5분

---

### 5️⃣ 테스트 확인

**Teams 채널 확인:**
- RSS 피드 메시지가 표시되는지 확인

**로그 확인:**
```bash
aws logs tail /aws/lambda/rss-parsing --follow
```

**수동 테스트:**
```bash
aws lambda invoke \
  --function-name rss-parsing \
  /tmp/output.json

cat /tmp/output.json | python3 -m json.tool
```

---

## 🎉 완료!

축하합니다! 이제 Lambda 함수가 매일 오전 8시, 오후 8시에 자동으로 실행됩니다.

---

## 📊 배포 후 확인

### AWS Console 접속

```bash
# Lambda 함수
open "https://console.aws.amazon.com/lambda/"

# DynamoDB 테이블
open "https://console.aws.amazon.com/dynamodbv2/"

# EventBridge 규칙
open "https://console.aws.amazon.com/events/"

# CloudWatch Logs
open "https://console.aws.amazon.com/cloudwatch/"
```

---

## 🔧 문제 해결

### AWS CLI 설정 실패
```bash
# 재설정
aws configure

# 연결 확인
aws sts get-caller-identity
```

### 배포 실패
```bash
# 준비 상태 재확인
./check-ready.sh

# 로그 확인
aws logs tail /aws/lambda/rss-parsing --follow
```

### Teams 메시지 미수신
```bash
# Lambda 수동 실행
aws lambda invoke --function-name rss-parsing /tmp/output.json

# 결과 확인
cat /tmp/output.json
```

---

## 📚 추가 문서

- **빠른 시작:** [QUICKSTART.md](QUICKSTART.md)
- **상세 가이드:** [AWS_SETUP_GUIDE.md](AWS_SETUP_GUIDE.md)
- **전체 문서:** [README.md](README.md)

---

## 🔄 코드 수정 후 재배포

```bash
./setup-aws.sh
```

자동으로 업데이트됩니다!

---

## 💰 예상 비용

**프리티어:** 무료 (월 100만 Lambda 요청)  
**프리티어 이후:** ~$0.01/월

---

## 🗑️ 삭제 (필요 시)

```bash
# Lambda 함수
aws lambda delete-function --function-name rss-parsing

# EventBridge 규칙
aws events remove-targets --rule rss-parsing-8am --ids 1
aws events remove-targets --rule rss-parsing-8pm --ids 1
aws events delete-rule --name rss-parsing-8am
aws events delete-rule --name rss-parsing-8pm

# DynamoDB 테이블
aws dynamodb delete-table --table-name rss-sent-items

# IAM 역할/정책
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws iam detach-role-policy \
  --role-name lambda-rss-parsing-role \
  --policy-arn arn:aws:iam::${ACCOUNT_ID}:policy/lambda-rss-parsing-policy
aws iam delete-policy \
  --policy-arn arn:aws:iam::${ACCOUNT_ID}:policy/lambda-rss-parsing-policy
aws iam delete-role --role-name lambda-rss-parsing-role
```

---

**준비되셨나요? 시작하세요!** 🚀

```bash
./check-ready.sh
```
