"""
Authentication business logic: register, login, refresh, logout.
Orchestrates CRUD operations and security primitives — never executes SQL directly.
"""

from datetime import datetime, timezone

from sqlalchemy.ext.asyncio import AsyncSession
from loguru import logger

from app.core.security import (
    hash_password,
    verify_password,
    hash_token,
    create_access_token,
    create_refresh_token,
    get_token_expiry,
)
from app.crud import user_crud, device_crud, token_crud


class AuthResult:
    def __init__(
        self,
        access_token: str,
        refresh_token: str,
        device_id: str,
        sync_key_salt: str | None = None,
    ):
        self.access_token = access_token
        self.refresh_token = refresh_token
        self.device_id = device_id
        self.sync_key_salt = sync_key_salt


class AuthService:
    @staticmethod
    def _expiry_dt(token: str) -> datetime:
        from app.core.security import get_token_expiry

        ts = get_token_expiry(token)
        return datetime.fromtimestamp(ts, tz=timezone.utc)

    async def register(
        self,
        db: AsyncSession,
        email: str,
        password: str,
        device_name: str,
        platform: str,
    ) -> AuthResult:
        existing = await user_crud.get_user_by_email(db, email)
        if existing:
            logger.warning("Registration attempt with existing email: {}", email)
            raise ValueError("Registration failed")

        user = await user_crud.create_user(db, email, hash_password(password))
        await db.flush()

        device = await device_crud.create_device(db, user.id, device_name, platform)
        await db.flush()

        access_token = create_access_token(str(user.id))
        refresh_token = create_refresh_token(str(user.id))

        rt = await token_crud.create_refresh_token(
            db,
            user.id,
            device.id,
            hash_token(refresh_token),
            self._expiry_dt(refresh_token),
        )
        await db.commit()

        logger.info("User registered: {} device={}", email, device.id)
        return AuthResult(
            access_token=access_token,
            refresh_token=refresh_token,
            device_id=str(device.id),
            sync_key_salt=user.sync_key_salt,
        )

    async def login(
        self,
        db: AsyncSession,
        email: str,
        password: str,
        device_name: str,
        platform: str,
    ) -> AuthResult:
        user = await user_crud.get_user_by_email(db, email)
        if not user or not verify_password(password, user.password_hash):
            logger.warning("Failed login attempt for email: {}", email)
            raise ValueError("Invalid credentials")

        device = await device_crud.create_device(db, user.id, device_name, platform)
        await db.flush()

        access_token = create_access_token(str(user.id))
        refresh_token = create_refresh_token(str(user.id))

        rt = await token_crud.create_refresh_token(
            db,
            user.id,
            device.id,
            hash_token(refresh_token),
            self._expiry_dt(refresh_token),
        )
        await db.commit()

        logger.info("User logged in: {} device={}", email, device.id)
        return AuthResult(
            access_token=access_token,
            refresh_token=refresh_token,
            device_id=str(device.id),
            sync_key_salt=user.sync_key_salt,
        )

    async def refresh(self, db: AsyncSession, old_refresh_token: str) -> AuthResult:
        from app.core.security import decode_token

        payload = decode_token(old_refresh_token)
        if payload.get("type") != "refresh":
            raise ValueError("Invalid token type")

        user_id = payload.get("sub")

        old_hash = hash_token(old_refresh_token)
        old_token = await token_crud.find_token_by_hash(db, old_hash)
        if not old_token:
            logger.warning("Refresh attempt with revoked token")
            raise ValueError("Token revoked or invalid")

        device_id = old_token.device_id
        await token_crud.delete_token(db, old_token)
        await db.flush()

        access_token = create_access_token(user_id)
        new_refresh_token = create_refresh_token(user_id)

        await token_crud.create_refresh_token(
            db,
            old_token.user_id,
            device_id,
            hash_token(new_refresh_token),
            self._expiry_dt(new_refresh_token),
        )
        await db.commit()

        return AuthResult(
            access_token=access_token,
            refresh_token=new_refresh_token,
            device_id=str(device_id),
        )

    async def logout(self, db: AsyncSession, refresh_token: str) -> None:
        token_hash = hash_token(refresh_token)
        token = await token_crud.find_token_by_hash(db, token_hash)
        if token:
            await token_crud.delete_token(db, token)
            await db.commit()
            logger.info("Token revoked")


    async def set_sync_salt(self, db: AsyncSession, user_id: str, salt: str) -> str:
        user = await user_crud.set_sync_key_salt(db, user_id, salt)
        return user.sync_key_salt or salt

    async def get_sync_salt(self, db: AsyncSession, user_id: str) -> str | None:
        return await user_crud.get_sync_key_salt(db, user_id)
