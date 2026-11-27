from pydantic import BaseModel, EmailStr


class RegisterRequest(BaseModel):
    email: EmailStr
    password: str
    device_name: str
    platform: str


class LoginRequest(BaseModel):
    email: EmailStr
    password: str
    device_name: str
    platform: str


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    device_id: str
    token_type: str = "bearer"
    sync_key_salt: str | None = None


class SyncSaltRequest(BaseModel):
    salt: str


class SyncSaltResponse(BaseModel):
    salt: str | None = None


class RefreshRequest(BaseModel):
    refresh_token: str
