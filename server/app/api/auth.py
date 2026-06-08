from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.security import (
    hash_password, verify_password, hash_token,
    create_access_token, create_refresh_token, decode_token, get_token_expiry,
)
from app.models.user import User, Device, RefreshToken
from app.schemas.auth import RegisterRequest, LoginRequest, TokenResponse, RefreshRequest

router = APIRouter()


def _expiry_dt(token: str) -> datetime:
    ts = get_token_expiry(token)
    return datetime.fromtimestamp(ts, tz=timezone.utc)


@router.post("/register", response_model=TokenResponse)
async def register(req: RegisterRequest, db: AsyncSession = Depends(get_db)):
    existing = await db.execute(select(User).where(User.email == req.email))
    if existing.scalar_one_or_none():
        raise HTTPException(status_code=409, detail="Registration failed")

    user = User(email=req.email, password_hash=hash_password(req.password))
    db.add(user)
    await db.flush()

    device = Device(user_id=user.id, device_name=req.device_name, platform=req.platform)
    db.add(device)
    await db.flush()

    access_token = create_access_token(str(user.id))
    refresh_token = create_refresh_token(str(user.id))

    rt = RefreshToken(
        user_id=user.id,
        device_id=device.id,
        token_hash=hash_token(refresh_token),
        expires_at=_expiry_dt(refresh_token),
    )
    db.add(rt)
    await db.commit()

    return TokenResponse(access_token=access_token, refresh_token=refresh_token)


@router.post("/login", response_model=TokenResponse)
async def login(req: LoginRequest, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(User).where(User.email == req.email))
    user = result.scalar_one_or_none()
    if not user or not verify_password(req.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Invalid credentials")

    device = Device(user_id=user.id, device_name=req.device_name, platform=req.platform)
    db.add(device)
    await db.flush()

    access_token = create_access_token(str(user.id))
    refresh_token = create_refresh_token(str(user.id))

    rt = RefreshToken(
        user_id=user.id,
        device_id=device.id,
        token_hash=hash_token(refresh_token),
        expires_at=_expiry_dt(refresh_token),
    )
    db.add(rt)
    await db.commit()

    return TokenResponse(access_token=access_token, refresh_token=refresh_token)


@router.post("/refresh", response_model=TokenResponse)
async def refresh(req: RefreshRequest, db: AsyncSession = Depends(get_db)):
    try:
        payload = decode_token(req.refresh_token)
        if payload.get("type") != "refresh":
            raise HTTPException(status_code=401, detail="Invalid token type")
    except Exception:
        raise HTTPException(status_code=401, detail="Invalid or expired token")

    user_id = payload.get("sub")

    # Verify old token exists in DB
    old_hash = hash_token(req.refresh_token)
    old_result = await db.execute(
        select(RefreshToken).where(RefreshToken.token_hash == old_hash)
    )
    old_token = old_result.scalar_one_or_none()
    if not old_token:
        raise HTTPException(status_code=401, detail="Token revoked or invalid")

    # Rotate: delete old, issue new
    await db.delete(old_token)
    await db.flush()

    access_token = create_access_token(user_id)
    new_refresh_token = create_refresh_token(user_id)

    rt = RefreshToken(
        user_id=old_token.user_id,
        device_id=old_token.device_id,
        token_hash=hash_token(new_refresh_token),
        expires_at=_expiry_dt(new_refresh_token),
    )
    db.add(rt)
    await db.commit()

    return TokenResponse(access_token=access_token, refresh_token=new_refresh_token)


@router.post("/logout")
async def logout(refresh_token: str, db: AsyncSession = Depends(get_db)):
    result = await db.execute(
        select(RefreshToken).where(RefreshToken.token_hash == hash_token(refresh_token))
    )
    token = result.scalar_one_or_none()
    if token:
        await db.delete(token)
        await db.commit()
    return {"status": "logged_out"}
