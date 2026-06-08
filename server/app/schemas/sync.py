from datetime import datetime
from pydantic import BaseModel


class SyncPushRequest(BaseModel):
    changes: list["SyncChange"]


class SyncChange(BaseModel):
    table_name: str
    record_id: str
    action: str
    payload: str


class SyncPullResponse(BaseModel):
    changes: list["SyncChangeWithTs"]


class SyncChangeWithTs(BaseModel):
    table_name: str
    record_id: str
    action: str
    payload: str
    server_ts: datetime
