import os
import boto3
from typing import Optional
from botocore.exceptions import ClientError


class Storage:
    """DynamoDB를 사용한 중복 체크 저장소"""
    
    def __init__(self, table_name: Optional[str] = None, use_local: bool = False):
        self.table_name = table_name or os.getenv('DYNAMODB_TABLE', 'rss-sent-items')
        
        if use_local:
            # 로컬 테스트용 in-memory 저장소
            self._local_storage = {}
            self.dynamodb = None
            self.table = None
        else:
            self._local_storage = None
            self.dynamodb = boto3.resource('dynamodb')
            self.table = self.dynamodb.Table(self.table_name)
            self._ensure_table_exists()
    
    def _ensure_table_exists(self):
        """테이블이 존재하는지 확인하고 없으면 생성"""
        try:
            self.table.load()
        except ClientError as e:
            if e.response['Error']['Code'] == 'ResourceNotFoundException':
                # 테이블 생성 (Lambda에서는 보통 미리 생성되어 있어야 함)
                print(f"Warning: Table {self.table_name} does not exist. "
                      "Please create it manually or check permissions.")
            else:
                raise
    
    def is_sent(self, item_id: str) -> bool:
        """항목이 이미 전송되었는지 확인"""
        if self._local_storage is not None:
            return item_id in self._local_storage
        
        try:
            response = self.table.get_item(Key={'item_id': item_id})
            return 'Item' in response
        except ClientError:
            return False
    
    def mark_sent(self, item_id: str) -> bool:
        """항목을 전송 완료로 표시"""
        if self._local_storage is not None:
            self._local_storage[item_id] = True
            return True
        
        try:
            self.table.put_item(Item={'item_id': item_id})
            return True
        except ClientError as e:
            print(f"Error marking item as sent: {e}")
            return False

