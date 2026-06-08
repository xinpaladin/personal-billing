from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    app_name: str = "personal-billing"
    debug: bool = False

    database_url: str = "postgresql+asyncpg://user:password@localhost:5432/personal_billing"
    jwt_secret: str = "change-me-in-production"
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    refresh_token_expire_days: int = 30

    class Config:
        env_file = ".env"
        extra = "allow"


settings = Settings()
