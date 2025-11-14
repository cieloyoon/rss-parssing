from abc import ABC, abstractmethod
from ..models import FeedItem


class BaseChannel(ABC):
    """채널 전송을 위한 추상 기본 클래스"""
    
    @abstractmethod
    def send(self, item: FeedItem) -> bool:
        """FeedItem을 채널로 전송"""
        pass

