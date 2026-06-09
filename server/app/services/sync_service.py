"""Sync business logic: push and pull changes with device validation."""
from datetime import datetime, timezone

from sqlalchemy.ext.asyncio import AsyncSession
from loguru import logger

from app.crud import sync_crud, device_crud


class SyncService:
    async def push(
        self,
        db: AsyncSession,
        user_id: str,
        device_id: str,
        changes: list[dict],
    ) -> str:
        device = await device_crud.get_device_for_user(db, device_id, user_id)
        if not device:
            raise ValueError("Device not authorized")

        now = datetime.now(timezone.utc)
        processed = []
        for c in changes:
            item = dict(c)
            if item.get("client_ts"):
                item["client_ts"] = datetime.fromisoformat(item["client_ts"])
            processed.append(item)

        await sync_crud.create_sync_records(db, user_id, device_id, processed, now)
        await device_crud.update_last_seen(db, device.id)
        await db.commit()

        logger.debug("Sync push: {} changes from device {}", len(changes), device_id)
        return now.isoformat()

    async def pull(
        self, db: AsyncSession, user_id: str, since: str
    ) -> list[dict]:
        since_dt = datetime.fromisoformat(since)
        records = await sync_crud.get_sync_records_since(db, user_id, since_dt)
        return [
            {
                "table_name": r.table_name,
                "record_id": r.record_id,
                "action": r.action,
                "payload": r.payload,
                "client_ts": r.client_ts,
                "server_ts": r.server_ts,
            }
            for r in records
        ]
