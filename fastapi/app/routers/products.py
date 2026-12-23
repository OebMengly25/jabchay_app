"""Product catalogue:
  GET /api/products                 — all available products
  GET /api/products?category=Drinks — filter by category
  GET /api/products?search=peach    — case-insensitive search
  GET /api/products/{id}            — one product
"""
import re

from bson import ObjectId
from fastapi import APIRouter, HTTPException, Query

from ..core.db import get_db
from ..core.serializers import serialize

router = APIRouter()


@router.get("")
async def list_products(
    category: str | None = Query(default=None),
    search: str | None = Query(default=None),
) -> dict:
    query: dict = {"is_available": True}

    if category:
        query["category"] = category

    if search and search.strip():
        pattern = re.compile(re.escape(search.strip()), re.IGNORECASE)
        query["$or"] = [
            {"name": {"$regex": pattern}},
            {"description": {"$regex": pattern}},
        ]

    docs = await get_db().products.find(query).sort("created_at", 1).to_list(1000)
    return {"products": [serialize(doc) for doc in docs]}


@router.get("/{product_id}")
async def get_product(product_id: str) -> dict:
    if not ObjectId.is_valid(product_id):
        raise HTTPException(status_code=404, detail="Product not found.")

    doc = await get_db().products.find_one(
        {"_id": ObjectId(product_id), "is_available": True}
    )
    if doc is None:
        raise HTTPException(status_code=404, detail="Product not found.")

    return {"product": serialize(doc)}
