import uuid

import pytest


def _register_payload():
    return {
        "email": f"user-{uuid.uuid4().hex[:8]}@example.com",
        "password": "secure-pass-123",
        "device_name": "test-device",
        "platform": "linux",
    }


@pytest.mark.asyncio
async def test_register_and_login(client):
    payload = _register_payload()
    res = await client.post("/auth/register", json=payload)
    assert res.status_code == 200
    body = res.json()
    assert body["access_token"]
    assert body["refresh_token"]
    assert body["device_id"]

    dup = await client.post("/auth/register", json=payload)
    assert dup.status_code == 409

    login = await client.post(
        "/auth/login",
        json={
            "email": payload["email"],
            "password": payload["password"],
            "device_name": "other-device",
            "platform": "linux",
        },
    )
    assert login.status_code == 200
    assert login.json()["access_token"]


@pytest.mark.asyncio
async def test_login_invalid_credentials(client):
    res = await client.post(
        "/auth/login",
        json={
            "email": "nobody@example.com",
            "password": "wrong",
            "device_name": "x",
            "platform": "linux",
        },
    )
    assert res.status_code == 401


@pytest.mark.asyncio
async def test_refresh_token(client):
    reg = await client.post("/auth/register", json=_register_payload())
    tokens = reg.json()

    refreshed = await client.post(
        "/auth/refresh",
        json={"refresh_token": tokens["refresh_token"]},
    )
    assert refreshed.status_code == 200
    assert refreshed.json()["access_token"]
    assert refreshed.json()["refresh_token"]


@pytest.mark.asyncio
async def test_logout(client):
    reg = await client.post("/auth/register", json=_register_payload())
    tokens = reg.json()

    out = await client.post(
        "/auth/logout",
        params={"refresh_token": tokens["refresh_token"]},
    )
    assert out.status_code == 200
    assert out.json()["status"] == "logged_out"
