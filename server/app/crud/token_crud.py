import uuid
from datetime import datetime

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import RefreshToken


async def create_refresh_token(
    db: AsyncSession,
    user_id: uuid.UUID,
    device_id: uuid.UUID,
    token_hash: str,
    expires_at: datetime,
) -> RefreshToken:
    rt = RefreshToken(
        user_id=user_id,
        device_id=device_id,
        token_hash=token_hash,
        expires_at=expires_at,
    )
    db.add(rt)
    return rt


async def find_token_by_hash(
    db: AsyncSession, token_hash: str
) -> RefreshToken | None:
    result = await db.execute(
        select(RefreshToken).where(RefreshToken.token_hash == token_hash)
    )
    return result.scalar_one_or_none()


async def delete_token(db: AsyncSession, token: RefreshToken) -> None:
    await db.delete(token)
