import feedparser
import hashlib
from datetime import datetime
from typing import List
from .models import FeedItem


def parse_rss_feed(url: str) -> List[FeedItem]:
    """RSS 피드를 파싱하여 FeedItem 리스트 반환"""
    feed = feedparser.parse(url)
    items = []
    
    for entry in feed.entries:
        # id는 link의 MD5 해시
        item_id = hashlib.md5(entry.get('link', '').encode()).hexdigest()
        
        # published 파싱
        published = datetime.now()
        if hasattr(entry, 'published_parsed') and entry.published_parsed:
            try:
                published = datetime(*entry.published_parsed[:6])
            except (ValueError, TypeError):
                pass
        
        # tags 추출
        tags = []
        if hasattr(entry, 'tags'):
            tags = [tag.get('term', '') for tag in entry.tags if tag.get('term')]
        
        # author 추출
        author = ''
        if hasattr(entry, 'author'):
            author = entry.author
        elif hasattr(entry, 'author_detail') and hasattr(entry.author_detail, 'name'):
            author = entry.author_detail.name
        
        # summary 추출
        summary = ''
        if hasattr(entry, 'summary'):
            summary = entry.summary
        elif hasattr(entry, 'description'):
            summary = entry.description
        
        item = FeedItem(
            id=item_id,
            title=entry.get('title', ''),
            author=author,
            published=published,
            summary=summary[:5000] if summary else '',  # 요약 길이 제한
            tags=tags,
            link=entry.get('link', '')
        )
        items.append(item)
    
    return items


def fetch_all_feeds(rss_urls: List[str]) -> List[FeedItem]:
    """모든 RSS 피드에서 항목 가져오기"""
    all_items = []
    for url in rss_urls:
        try:
            items = parse_rss_feed(url)
            all_items.extend(items)
        except Exception as e:
            print(f"Error parsing {url}: {e}")
    return all_items

