# RSS 피드 Teams 자동화

6개의 RSS 피드에서 최신 뉴스를 가져와 Microsoft Teams 채널로 자동 전송하는 AWS Lambda 함수입니다.

## 기능

- 6개의 RSS 피드 자동 파싱
- 중복 체크 (DynamoDB 사용)
- Teams 채널로 Adaptive Card 형식 메시지 전송
- 한국시간 기준 오전 8시, 오후 8시 하루 2번 실행 (EventBridge)

## 🚀 빠른 시작

### 1단계: 준비 상태 확인
```bash
./check-ready.sh
```

### 2단계: AWS CLI 설정
```bash
./configure-aws.sh
# 또는
aws configure
```

### 3단계: 배포
```bash
export TEAMS_WEBHOOK_URL="your_webhook_url"
./setup-aws.sh
```

**끝!** 🎉

자세한 가이드: [QUICKSTART.md](QUICKSTART.md) | [AWS_SETUP_GUIDE.md](AWS_SETUP_GUIDE.md)

## RSS 피드

- Neo4j Blog
- Neo4j News
- Neo4j Press Releases
- Knowledge Graph Tech
- GraphWise AI
- InfoQ Graph Database

## 설치

```bash
pip install -r requirements.txt
```

## 환경변수 설정

### Lambda 환경변수

- `TEAMS_WEBHOOK_URL`: Microsoft Teams Incoming Webhook URL (필수)
- `RSS_FEEDS`: RSS 피드 URL 리스트 (선택, JSON 배열 또는 콤마 구분)
- `DYNAMODB_TABLE`: DynamoDB 테이블명 (선택, 기본값: `rss-sent-items`)

### 로컬 테스트

```bash
export TEAMS_WEBHOOK_URL="https://infocz0122.webhook.office.com/webhookb2/e0f5c9b0-38de-45ba-8ce4-f4d249bc1163@67080c77-dc7a-4bd1-a0cb-f54b0a753c54/IncomingWebhook/d177db62d1cf469396e45f2ce2e22df6/9d705c9a-0f7c-43ee-ae90-793610915161/V2v57DUk9okeg6y4KoeDUipnot58Y29B6ncj5Mv_j9cVw1"
python lambda_function.py
```

## DynamoDB 테이블 생성

Lambda 배포 전에 DynamoDB 테이블을 생성해야 합니다:

```bash
aws dynamodb create-table \
  --table-name rss-sent-items \
  --attribute-definitions AttributeName=item_id,AttributeType=S \
  --key-schema AttributeName=item_id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

또는 AWS Console에서:
- 테이블명: `rss-sent-items`
- Primary Key: `item_id` (String)

## Lambda 배포

### 1. 배포 패키지 생성

배포 스크립트 실행:

```bash
./deploy.sh
```

또는 수동으로:

```bash
mkdir -p lambda-deploy
cp -r src lambda-deploy/
cp lambda_function.py lambda-deploy/
pip install -r requirements.txt -t lambda-deploy
cd lambda-deploy
zip -r ../lambda-deployment.zip .
cd ..
rm -rf lambda-deploy
```

### 2. DynamoDB 테이블 생성

```bash
aws dynamodb create-table \
  --table-name rss-sent-items \
  --attribute-definitions AttributeName=item_id,AttributeType=S \
  --key-schema AttributeName=item_id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

### 3. IAM 역할 생성 (필요 시)

Lambda가 DynamoDB에 접근할 수 있도록 IAM 역할이 필요합니다:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "dynamodb:GetItem",
        "dynamodb:PutItem"
      ],
      "Resource": "arn:aws:dynamodb:*:*:table/rss-sent-items"
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:*:*:*"
    }
  ]
}
```

### 4. Lambda 함수 생성 (처음 배포 시)

```bash
aws lambda create-function \
  --function-name rss-parsing \
  --runtime python3.11 \
  --role arn:aws:iam::YOUR_ACCOUNT_ID:role/lambda-execution-role \
  --handler lambda_function.lambda_handler \
  --zip-file fileb://lambda-deployment.zip \
  --timeout 60 \
  --memory-size 256 \
  --environment Variables={TEAMS_WEBHOOK_URL='YOUR_WEBHOOK_URL',DYNAMODB_TABLE='rss-sent-items'}
```

### 5. Lambda 함수 업데이트 (기존 함수 업데이트 시)

```bash
aws lambda update-function-code \
  --function-name rss-parsing \
  --zip-file fileb://lambda-deployment.zip

aws lambda update-function-configuration \
  --function-name rss-parsing \
  --environment Variables={TEAMS_WEBHOOK_URL='YOUR_WEBHOOK_URL',DYNAMODB_TABLE='rss-sent-items'}
```

### 6. EventBridge 스케줄 설정

한국시간 08:00, 20:00 실행:

- `cron(0 23 * * ? *)` - UTC 23:00 (한국 08:00)
- `cron(0 11 * * ? *)` - UTC 11:00 (한국 20:00)

**AWS CLI로 스케줄 생성:**

```bash
# 오전 8시 (한국시간) 스케줄
aws events put-rule \
  --name rss-parsing-8am \
  --schedule-expression "cron(0 23 * * ? *)" \
  --description "RSS 파싱 - 오전 8시"

aws events put-targets \
  --rule rss-parsing-8am \
  --targets "Id"="1","Arn"="arn:aws:lambda:YOUR_REGION:YOUR_ACCOUNT_ID:function:rss-parsing"

# 오후 8시 (한국시간) 스케줄
aws events put-rule \
  --name rss-parsing-8pm \
  --schedule-expression "cron(0 11 * * ? *)" \
  --description "RSS 파싱 - 오후 8시"

aws events put-targets \
  --rule rss-parsing-8pm \
  --targets "Id"="1","Arn"="arn:aws:lambda:YOUR_REGION:YOUR_ACCOUNT_ID:function:rss-parsing"
```

**Lambda 함수에 EventBridge 권한 부여:**

```bash
aws lambda add-permission \
  --function-name rss-parsing \
  --statement-id allow-eventbridge-8am \
  --action 'lambda:InvokeFunction' \
  --principal events.amazonaws.com \
  --source-arn arn:aws:events:YOUR_REGION:YOUR_ACCOUNT_ID:rule/rss-parsing-8am

aws lambda add-permission \
  --function-name rss-parsing \
  --statement-id allow-eventbridge-8pm \
  --action 'lambda:InvokeFunction' \
  --principal events.amazonaws.com \
  --source-arn arn:aws:events:YOUR_REGION:YOUR_ACCOUNT_ID:rule/rss-parsing-8pm
```

**또는 AWS Console에서:**
1. EventBridge → Rules → Create rule
2. Schedule expression: `cron(0 23 * * ? *)` (오전 8시용)
3. Target: Lambda function 선택 → `rss-parsing` 선택
4. 다른 규칙도 동일하게 생성: `cron(0 11 * * ? *)` (오후 8시용)

## 프로젝트 구조

```
rss-parsing/
├── lambda_function.py         # Lambda 핸들러
├── src/
│   ├── rss_parser.py          # RSS 피드 파싱
│   ├── models.py              # FeedItem 모델
│   ├── storage.py             # DynamoDB 중복 체크
│   └── channels/
│       ├── base.py            # BaseChannel 인터페이스
│       └── teams.py           # Teams Webhook 구현
├── requirements.txt
└── README.md
```

## 확장

다른 채널 추가:

1. `src/channels/` 디렉토리에 새 채널 클래스 생성
2. `BaseChannel` 상속
3. `send(item: FeedItem) -> bool` 메서드 구현
4. `lambda_function.py`에서 사용

예: Slack 채널 추가 시 `src/channels/slack.py` 생성 후 Teams와 동일한 방식으로 구현

## 라이선스

MIT

