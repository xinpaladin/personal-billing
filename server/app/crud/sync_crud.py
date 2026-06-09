import uuid
from datetime import datetime

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.sync import SyncRecord


async def create_sync_records(
    db: AsyncSession,
    user_id: str,
    device_id: str,
    changes: list[dict],
    server_ts: datetime,
) -> None:
    for change in changes:
        record = SyncRecord(
            user_id=user_id,
            device_id=device_id,
            table_name=change["table_name"],
            record_id=change["record_id"],
            action=change["action"],
            payload=change["payload"],
            client_ts=change.get("client_ts"),
            server_ts=server_ts,
        )
        db.add(record)


async def get_sync_records_since(
    db: AsyncSession, user_id: str, since: datetime
) -> list[SyncRecord]:
    result = await db.execute(
        select(SyncRecord)
        .where(SyncRecord.user_id == user_id, SyncRecord.server_ts > since)
        .order_by(SyncRecord.server_ts.asc())
    )
    return list(result.scalars().all())
