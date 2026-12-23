"""Profile routes: GET /api/me and PUT /api/me. Requires JWT."""
from fastapi import APIRouter, Depends, HTTPException
from pymongo import ReturnDocument

from ..core.db import get_db
from ..core.deps import get_current_user
from ..core.serializers import public_user
from ..models import MeUpdate

router = APIRouter()


@router.get("")
async def get_me(user: dict = Depends(get_current_user)) -> dict:
    return {"user": public_user(user)}


@router.put("")
async def update_me(
    body: MeUpdate, user: dict = Depends(get_current_user)
) -> dict:
    if not body.model_fields_set:
        raise HTTPException(
            status_code=400,
            detail="Provide name, phone and/or address to update.",
        )

    update: dict = {}
    for field in ("name", "phone", "address"):
        if field in body.model_fields_set:
            update[field] = getattr(body, field) or ""

    updated = await get_db().users.find_one_and_update(
        {"_id": user["_id"]},
        {"$set": update},
        return_document=ReturnDocument.AFTER,
    )
    if updated is None:
        raise HTTPException(status_code=404, detail="User not found.")

    return {"user": public_user(updated)}
