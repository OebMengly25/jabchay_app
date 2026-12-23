"""Shared FastAPI dependency: JWT authentication."""
from bson import ObjectId
from fastapi import Header, HTTPException

from .db import get_db
from .security import decode_token


async def get_current_user(
    authorization: str | None = Header(default=None),
) -> dict:
    """Verifies `Authorization: Bearer <token>` and returns the user document."""
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Sign in required. Missing token.")

    token = authorization[len("Bearer ") :].strip()
    user_id = decode_token(token)
    if not user_id:
        raise HTTPException(
            status_code=401,
            detail="Your session has expired. Please sign in again.",
        )

    if not ObjectId.is_valid(user_id):
        raise HTTPException(status_code=401, detail="Invalid token.")

    user = await get_db().users.find_one({"_id": ObjectId(user_id)})
    if user is None:
        raise HTTPException(status_code=404, detail="User not found.")

    return user
