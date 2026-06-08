from datetime import datetime, timezone

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.security import get_current_user
from app.models.sync import SyncRecord
from app.schemas.sync import SyncPushRequest, SyncPullResponse, SyncChangeWithTs

router = APIRouter()


@router.post("/push")
async def push(
    req: SyncPushRequest,
    user_id: str = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    now = datetime.now(timezone.utc)
    for change in req.changes:
        record = SyncRecord(
            user_id=user_id,
            device_id="pending",
            table_name=change.table_name,
            record_id=change.record_id,
            action=change.action,
            payload=change.payload,
            server_ts=now,
        )
        db.add(record)
    await db.commit()
    return {"server_ts": now.isoformat()}


@router.get("/pull", response_model=SyncPullResponse)
async def pull(
    since: str = Query(description="ISO 8601 timestamp"),
    user_id: str = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    since_dt = datetime.fromisoformat(since)
    result = await db.execute(
        select(SyncRecord)
        .where(SyncRecord.user_id == user_id, SyncRecord.server_ts > since_dt)
        .order_by(SyncRecord.server_ts.asc())
    )
    records = result.scalars().all()
    return SyncPullResponse(
        changes=[
            SyncChangeWithTs(
                table_name=r.table_name,
                record_id=r.record_id,
                action=r.action,
                payload=r.payload,
                server_ts=r.server_ts,
            )
            for r in records
        ]
    )
