import os
import json
from typing import List, Dict, Any
from src.storage import Storage
from src.channels.teams import TeamsChannel


# 기본 RSS 피드 URL 리스트
DEFAULT_RSS_FEEDS = [
    "https://neo4j.com/blog/feed/",
    "https://neo4j.com/news/feed/",
    "https://neo4j.com/press-releases/feed/",
    "https://www.knowledgegraph.tech/feed/",
    "https://graphwise.ai/feed/",
    "https://feed.infoq.com/GraphDatabase/news",
]


def get_rss_feeds() -> List[str]:
    """환경변수에서 RSS 피드 URL 리스트 가져오기"""
    rss_feeds_env = os.getenv('RSS_FEEDS')
    if rss_feeds_env:
        try:
            # JSON 배열 형식
            return json.loads(rss_feeds_env)
        except json.JSONDecodeError:
            # 콤마 구분 형식
            return [url.strip() for url in rss_feeds_env.split(',') if url.strip()]
    return DEFAULT_RSS_FEEDS


def lambda_handler(event: Dict[str, Any], context: Any, storage_instance: Storage = None) -> Dict[str, Any]:
    """Lambda 함수 핸들러"""
    try:
        # RSS 피드 가져오기
        rss_feeds = get_rss_feeds()
        print(f"Fetching from {len(rss_feeds)} RSS feeds...")
        
        # 저장소 및 채널 초기화
        storage = storage_instance or Storage()
        teams_channel = TeamsChannel()
        
        # 중복 체크 후 전송
        sent_count = 0
        skipped_count = 0
        total_checked = 0
        
        # 각 RSS 피드를 순회하며 최신 항목부터 처리
        # 이미 전송한 항목을 만나면 해당 피드 처리를 중단 (최신 항목만 처리)
        from src.rss_parser import parse_rss_feed
        
        for url in rss_feeds:
            try:
                items = parse_rss_feed(url)
                print(f"Processing {len(items)} items from {url}")
                
                # RSS 피드는 최신 항목부터 나열되므로, 순차적으로 처리
                # 이미 전송한 항목을 만나면 그 이후는 모두 이미 본 항목이므로 중단
                consecutive_skipped = 0
                max_consecutive_skipped = 5  # 연속으로 5개 스킵하면 중단
                
                for item in items:
                    total_checked += 1
                    
                    if storage.is_sent(item.id):
                        skipped_count += 1
                        consecutive_skipped += 1
                        # 연속으로 이미 본 항목이 많이 나오면 중단
                        if consecutive_skipped >= max_consecutive_skipped:
                            print(f"  Stopped: Found {consecutive_skipped} consecutive already-sent items")
                            break
                        continue
                    
                    # 새로운 항목 발견 - 연속 스킵 카운터 리셋
                    consecutive_skipped = 0
                    
                    if teams_channel.send(item):
                        storage.mark_sent(item.id)
                        sent_count += 1
                        print(f"Sent: {item.title[:50]}...")
            except Exception as e:
                print(f"Error processing {url}: {e}")
        
        result = {
            "statusCode": 200,
            "body": json.dumps({
                "total_checked": total_checked,
                "sent": sent_count,
                "skipped": skipped_count,
                "message": f"Successfully sent {sent_count} new items"
            })
        }
        
        print(f"Completed: {sent_count} sent, {skipped_count} skipped, {total_checked} checked")
        return result
        
    except Exception as e:
        print(f"Error in lambda_handler: {e}")
        return {
            "statusCode": 500,
            "body": json.dumps({
                "error": str(e),
                "message": "Failed to process RSS feeds"
            })
        }


if __name__ == "__main__":
    # 로컬 테스트용
    import sys
    
    class MockContext:
        pass
    
    # 환경변수 확인
    if not os.getenv('TEAMS_WEBHOOK_URL'):
        print("Error: TEAMS_WEBHOOK_URL environment variable is required")
        print("Usage: TEAMS_WEBHOOK_URL=your_webhook_url python lambda_function.py")
        sys.exit(1)
    
    # 로컬 테스트를 위해 in-memory 저장소 사용
    local_storage = Storage(use_local=True)
    
    # Lambda 핸들러 실행
    event = {}
    context = MockContext()
    
    result = lambda_handler(event, context, storage_instance=local_storage)
    print("\nResult:")
    print(json.dumps(result, indent=2, ensure_ascii=False))

