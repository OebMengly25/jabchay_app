"""Auth routes: POST /api/auth/register, POST /api/auth/login.

Both routes are rate limited with slowapi (20 requests / 15 minutes / IP).
"""
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Request

from ..core.db import get_db
from ..core.limiter import limiter
from ..core.security import create_token, hash_password, verify_password
from ..core.serializers import public_user
from ..models import LoginIn, RegisterIn

router = APIRouter()


@router.post("/register", status_code=201)
@limiter.limit("20/15minutes")
async def register(request: Request, body: RegisterIn) -> dict:
    db = get_db()

    existing = await db.users.find_one({"email": body.email})
    if existing is not None:
        raise HTTPException(
            status_code=409, detail="An account with this email already exists."
        )

    user = {
        "name": body.name,
        "email": body.email,
        "password_hash": hash_password(body.password),
        "phone": "",
        "address": "",
        "created_at": datetime.now(timezone.utc),
    }
    result = await db.users.insert_one(user)
    user["_id"] = result.inserted_id

    return {"token": create_token(str(result.inserted_id)), "user": public_user(user)}


@router.post("/login")
@limiter.limit("20/15minutes")
async def login(request: Request, body: LoginIn) -> dict:
    db = get_db()

    user = await db.users.find_one({"email": body.email})
    if user is None or not verify_password(body.password, user.get("password_hash", "")):
        raise HTTPException(status_code=401, detail="Incorrect email or password.")

    return {"token": create_token(str(user["_id"])), "user": public_user(user)}
