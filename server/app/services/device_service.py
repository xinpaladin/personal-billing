"""Device management business logic."""

from sqlalchemy.ext.asyncio import AsyncSession
from loguru import logger

from app.crud import device_crud


class DeviceService:
    async def list_active(self, db: AsyncSession, user_id: str) -> list[dict]:
        devices = await device_crud.get_active_devices(db, user_id)
        return [
            {
                "id": str(d.id),
                "device_name": d.device_name,
                "platform": d.platform,
                "last_seen_at": d.last_seen_at.isoformat() if d.last_seen_at else None,
                "created_at": d.created_at.isoformat(),
            }
            for d in devices
        ]

    async def revoke(self, db: AsyncSession, device_id: str, user_id: str) -> bool:
        device = await device_crud.revoke_device(db, device_id, user_id)
        if not device:
            return False
        await db.commit()
        logger.info("Device revoked: {}", device_id)
        return True
