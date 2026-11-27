import uuid
from datetime import datetime, timezone

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import Device


def _as_uuid(value: str | uuid.UUID) -> uuid.UUID:
    return value if isinstance(value, uuid.UUID) else uuid.UUID(value)


async def create_device(
    db: AsyncSession, user_id: uuid.UUID, device_name: str, platform: str
) -> Device:
    device = Device(user_id=user_id, device_name=device_name, platform=platform)
    db.add(device)
    return device


async def get_active_devices(db: AsyncSession, user_id: uuid.UUID) -> list[Device]:
    result = await db.execute(
        select(Device).where(Device.user_id == user_id, Device.revoked_at.is_(None))
    )
    return list(result.scalars().all())


async def get_device_for_user(db: AsyncSession, device_id: str, user_id: str) -> Device | None:
    result = await db.execute(
        select(Device).where(
            Device.id == _as_uuid(device_id),
            Device.user_id == _as_uuid(user_id),
            Device.revoked_at.is_(None),
        )
    )
    return result.scalar_one_or_none()


async def update_last_seen(db: AsyncSession, device_id: uuid.UUID) -> None:
    await db.execute(
        update(Device).where(Device.id == device_id).values(last_seen_at=datetime.now(timezone.utc))
    )


async def revoke_device(db: AsyncSession, device_id: str, user_id: str) -> Device | None:
    result = await db.execute(
        select(Device).where(Device.id == _as_uuid(device_id), Device.user_id == _as_uuid(user_id))
    )
    device = result.scalar_one_or_none()
    if device:
        device.revoked_at = datetime.now(timezone.utc)
    return device
