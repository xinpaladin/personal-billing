import uuid

import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.pool import StaticPool

from app.core.database import Base, get_db
from app.main import app
from app.models import sync  # noqa: F401
from app.models import user  # noqa: F401


def register_payload():
    return {
        "email": f"user-{uuid.uuid4().hex[:8]}@example.com",
        "password": "secure-pass-123",
        "device_name": "test-device",
        "platform": "linux",
    }


@pytest_asyncio.fixture
async def client():
    engine = create_async_engine(
        "sqlite+aiosqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    session_factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

    async def override_get_db():
        async with session_factory() as session:
            yield session

    app.dependency_overrides[get_db] = override_get_db

    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        yield ac

    app.dependency_overrides.clear()
    await engine.dispose()


@pytest_asyncio.fixture
async def authed(client):
    payload = register_payload()
    res = await client.post("/auth/register", json=payload)
    assert res.status_code == 200
    body = res.json()
    return {
        "client": client,
        "token": body["access_token"],
        "device_id": body["device_id"],
    }
