"""Converts MongoDB documents into the JSON the API returns.

ObjectIds become strings and datetimes become ISO-8601 strings.
Field names stay snake_case, exactly as stored in MongoDB and
as listed in the project spec.
"""
from datetime import datetime
from typing import Any

from bson import ObjectId


def serialize(value: Any) -> Any:
    if isinstance(value, ObjectId):
        return str(value)
    if isinstance(value, datetime):
        return value.isoformat()
    if isinstance(value, dict):
        return {key: serialize(item) for key, item in value.items()}
    if isinstance(value, list):
        return [serialize(item) for item in value]
    return value


def public_user(user: dict) -> dict:
    """Shape returned by /auth/* and /me (password_hash is never included)."""
    return {
        "_id": str(user["_id"]),
        "name": user.get("name", ""),
        "email": user.get("email", ""),
        "phone": user.get("phone", ""),
        "address": user.get("address", ""),
        "created_at": serialize(user.get("created_at")),
    }
