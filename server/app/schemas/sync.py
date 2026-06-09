from datetime import datetime
from pydantic import BaseModel


class SyncPushRequest(BaseModel):
    device_id: str
    changes: list["SyncChange"]


class SyncChange(BaseModel):
    table_name: str
    record_id: str
    action: str
    payload: str
    client_ts: str | None = None


class SyncPullResponse(BaseModel):
    changes: list["SyncChangeWithTs"]


class SyncChangeWithTs(BaseModel):
    table_name: str
    record_id: str
    action: str
    payload: str
    client_ts: datetime | None = None
    server_ts: datetime
