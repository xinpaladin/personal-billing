from datetime import datetime, timezone

import pytest


@pytest.mark.asyncio
async def test_sync_push_and_pull(authed):
    client = authed["client"]
    token = authed["token"]
    device_id = authed["device_id"]
    headers = {"Authorization": f"Bearer {token}"}

    since = datetime(2020, 1, 1, tzinfo=timezone.utc).isoformat()
    empty = await client.get("/sync/pull", params={"since": since}, headers=headers)
    assert empty.status_code == 200
    assert empty.json()["changes"] == []

    push = await client.post(
        "/sync/push",
        json={
            "device_id": device_id,
            "changes": [
                {
                    "table_name": "bills",
                    "record_id": "bill-001",
                    "action": "insert",
                    "payload": '{"description":"午餐"}',
                    "client_ts": "2025-06-01T12:00:00+00:00",
                }
            ],
        },
        headers=headers,
    )
    assert push.status_code == 200
    assert push.json()["server_ts"]

    pulled = await client.get("/sync/pull", params={"since": since}, headers=headers)
    assert pulled.status_code == 200
    changes = pulled.json()["changes"]
    assert len(changes) == 1
    assert changes[0]["table_name"] == "bills"
    assert changes[0]["record_id"] == "bill-001"
    assert changes[0]["action"] == "insert"


@pytest.mark.asyncio
async def test_sync_push_unauthorized_device(authed):
    client = authed["client"]
    token = authed["token"]
    headers = {"Authorization": f"Bearer {token}"}

    res = await client.post(
        "/sync/push",
        json={
            "device_id": "00000000-0000-0000-0000-000000000000",
            "changes": [],
        },
        headers=headers,
    )
    assert res.status_code == 403


@pytest.mark.asyncio
async def test_sync_requires_auth(client):
    res = await client.get(
        "/sync/pull",
        params={"since": "2020-01-01T00:00:00+00:00"},
    )
    assert res.status_code == 403


@pytest.mark.asyncio
async def test_sync_update_and_delete(authed):
    client = authed["client"]
    token = authed["token"]
    device_id = authed["device_id"]
    headers = {"Authorization": f"Bearer {token}"}
    since = datetime(2020, 1, 1, tzinfo=timezone.utc).isoformat()

    await client.post(
        "/sync/push",
        json={
            "device_id": device_id,
            "changes": [
                {
                    "table_name": "bills",
                    "record_id": "bill-002",
                    "action": "insert",
                    "payload": '{"description":"咖啡","amount":30}',
                    "client_ts": "2025-06-02T09:00:00+00:00",
                }
            ],
        },
        headers=headers,
    )

    await client.post(
        "/sync/push",
        json={
            "device_id": device_id,
            "changes": [
                {
                    "table_name": "bills",
                    "record_id": "bill-002",
                    "action": "update",
                    "payload": '{"description":"咖啡改","amount":35}',
                    "client_ts": "2025-06-02T10:00:00+00:00",
                }
            ],
        },
        headers=headers,
    )

    await client.post(
        "/sync/push",
        json={
            "device_id": device_id,
            "changes": [
                {
                    "table_name": "bills",
                    "record_id": "bill-002",
                    "action": "delete",
                    "payload": "{}",
                    "client_ts": "2025-06-02T11:00:00+00:00",
                }
            ],
        },
        headers=headers,
    )

    pulled = await client.get("/sync/pull", params={"since": since}, headers=headers)
    actions = [c["action"] for c in pulled.json()["changes"] if c["record_id"] == "bill-002"]
    assert "insert" in actions
    assert "update" in actions
    assert "delete" in actions


@pytest.mark.asyncio
async def test_sync_salt_set_and_get(authed):
    client = authed["client"]
    token = authed["token"]
    headers = {"Authorization": f"Bearer {token}"}

    empty = await client.get("/auth/sync-salt", headers=headers)
    assert empty.status_code == 200
    assert empty.json()["salt"] is None

    res = await client.put(
        "/auth/sync-salt",
        json={"salt": "dGVzdC1zYWx0"},
        headers=headers,
    )
    assert res.status_code == 200
    assert res.json()["salt"] == "dGVzdC1zYWx0"

    again = await client.get("/auth/sync-salt", headers=headers)
    assert again.json()["salt"] == "dGVzdC1zYWx0"

    conflict = await client.put(
        "/auth/sync-salt",
        json={"salt": "other-salt"},
        headers=headers,
    )
    assert conflict.status_code == 409
