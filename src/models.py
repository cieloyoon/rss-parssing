from dataclasses import dataclass
from datetime import datetime
from typing import Optional, List


@dataclass
class FeedItem:
    id: str
    title: str
    author: str
    published: datetime
    summary: str
    tags: List[str]
    link: str

