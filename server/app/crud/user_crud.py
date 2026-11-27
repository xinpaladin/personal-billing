import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User


async def get_user_by_email(db: AsyncSession, email: str) -> User | None:
    result = await db.execute(select(User).where(User.email == email))
    return result.scalar_one_or_none()


async def create_user(db: AsyncSession, email: str, password_hash: str) -> User:
    user = User(email=email, password_hash=password_hash)
    db.add(user)
    return user


async def set_sync_key_salt(db: AsyncSession, user_id: str, salt: str) -> User:
    import uuid
    uid = uuid.UUID(user_id) if isinstance(user_id, str) else user_id
    result = await db.execute(select(User).where(User.id == uid))
    user = result.scalar_one()
    if user.sync_key_salt is not None and user.sync_key_salt != salt:
        raise ValueError("Sync salt already set")
    user.sync_key_salt = salt
    await db.commit()
    await db.refresh(user)
    return user


async def get_sync_key_salt(db: AsyncSession, user_id: str) -> str | None:
    import uuid
    uid = uuid.UUID(user_id) if isinstance(user_id, str) else user_id
    result = await db.execute(select(User).where(User.id == uid))
    user = result.scalar_one_or_none()
    return user.sync_key_salt if user else None
