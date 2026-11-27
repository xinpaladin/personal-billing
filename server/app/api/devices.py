"""Device management endpoints."""

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.security import get_current_user
from app.services.device_service import DeviceService

router = APIRouter()
device_service = DeviceService()


@router.get("", summary="List active devices")
async def list_devices(
    user_id: str = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await device_service.list_active(db, user_id)


@router.delete("/{device_id}", summary="Revoke a device")
async def revoke_device(
    device_id: str,
    user_id: str = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    ok = await device_service.revoke(db, device_id, user_id)
    if not ok:
        raise HTTPException(status_code=404, detail="Device not found")
    return {"status": "revoked"}
