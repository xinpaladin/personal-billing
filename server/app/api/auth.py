"""Authentication endpoints: register, login, refresh, logout."""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.schemas.auth import RegisterRequest, LoginRequest, TokenResponse, RefreshRequest
from app.services.auth_service import AuthService

router = APIRouter()
auth_service = AuthService()


@router.post("/register", response_model=TokenResponse, summary="Register a new account")
async def register(req: RegisterRequest, db: AsyncSession = Depends(get_db)):
    try:
        result = await auth_service.register(
            db, req.email, req.password, req.device_name, req.platform
        )
    except ValueError as e:
        raise HTTPException(status_code=409, detail=str(e))
    return TokenResponse(
        access_token=result.access_token,
        refresh_token=result.refresh_token,
        device_id=result.device_id,
    )


@router.post("/login", response_model=TokenResponse, summary="Login to existing account")
async def login(req: LoginRequest, db: AsyncSession = Depends(get_db)):
    try:
        result = await auth_service.login(
            db, req.email, req.password, req.device_name, req.platform
        )
    except ValueError as e:
        raise HTTPException(status_code=401, detail=str(e))
    return TokenResponse(
        access_token=result.access_token,
        refresh_token=result.refresh_token,
        device_id=result.device_id,
    )


@router.post("/refresh", response_model=TokenResponse, summary="Refresh access token")
async def refresh(req: RefreshRequest, db: AsyncSession = Depends(get_db)):
    try:
        result = await auth_service.refresh(db, req.refresh_token)
    except ValueError as e:
        raise HTTPException(status_code=401, detail=str(e))
    return TokenResponse(
        access_token=result.access_token,
        refresh_token=result.refresh_token,
        device_id=result.device_id,
    )


@router.post("/logout", summary="Revoke refresh token")
async def logout(refresh_token: str, db: AsyncSession = Depends(get_db)):
    await auth_service.logout(db, refresh_token)
    return {"status": "logged_out"}
