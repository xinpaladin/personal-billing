"""Sync endpoints: push and pull change records."""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.security import get_current_user
from app.schemas.sync import SyncPushRequest, SyncPullResponse, SyncChangeWithTs
from app.services.sync_service import SyncService

router = APIRouter()
sync_service = SyncService()


@router.post("/push", summary="Push local changes to server")
async def push(
    req: SyncPushRequest,
    user_id: str = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    try:
        server_ts = await sync_service.push(
            db, user_id, req.device_id,
            [c.model_dump() for c in req.changes],
        )
    except ValueError as e:
        raise HTTPException(status_code=403, detail=str(e))
    return {"server_ts": server_ts}


@router.get("/pull", response_model=SyncPullResponse, summary="Pull changes since timestamp")
async def pull(
    since: str = Query(description="ISO 8601 timestamp"),
    user_id: str = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    changes = await sync_service.pull(db, user_id, since)
    return SyncPullResponse(
        changes=[
            SyncChangeWithTs(**c) for c in changes
        ]
    )
