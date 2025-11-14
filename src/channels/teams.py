import os
import requests
from typing import Optional
from ..models import FeedItem
from .base import BaseChannel


class TeamsChannel(BaseChannel):
    """Microsoft Teams Incoming Webhook 채널"""
    
    def __init__(self, webhook_url: Optional[str] = None):
        self.webhook_url = webhook_url or os.getenv('TEAMS_WEBHOOK_URL')
        if not self.webhook_url:
            raise ValueError("TEAMS_WEBHOOK_URL environment variable is required")
    
    def send(self, item: FeedItem) -> bool:
        """Teams에 Adaptive Card로 메시지 전송"""
        card = {
            "@type": "MessageCard",
            "@context": "https://schema.org/extensions",
            "summary": item.title,
            "themeColor": "0078D4",
            "title": item.title,
            "sections": [
                {
                    "activityTitle": item.author or "Unknown",
                    "activitySubtitle": item.published.strftime("%Y-%m-%d %H:%M:%S"),
                    "text": item.summary[:500] if item.summary else "",
                    "facts": [
                        {
                            "name": "Link",
                            "value": f"[보기]({item.link})"
                        }
                    ]
                }
            ],
            "potentialAction": [
                {
                    "@type": "OpenUri",
                    "name": "Read Article",
                    "targets": [
                        {
                            "os": "default",
                            "uri": item.link
                        }
                    ]
                }
            ]
        }
        
        if item.tags:
            card["sections"][0]["facts"].append({
                "name": "Tags",
                "value": ", ".join(item.tags[:5])  # 최대 5개 태그만
            })
        
        try:
            response = requests.post(
                self.webhook_url,
                json=card,
                headers={"Content-Type": "application/json"},
                timeout=10
            )
            response.raise_for_status()
            return True
        except requests.RequestException as e:
            print(f"Error sending to Teams: {e}")
            return False

