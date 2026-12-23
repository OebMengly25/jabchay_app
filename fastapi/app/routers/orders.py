"""Order routes: POST /api/orders and GET /api/orders. Requires JWT.

The total is always calculated on the server from MongoDB prices —
prices sent by the website are ignored.
"""
import asyncio
from datetime import datetime, timezone

from bson import ObjectId
from fastapi import APIRouter, Depends, HTTPException

from ..core.db import get_db
from ..core.deps import get_current_user
from ..core.errors import ApiError
from ..core.serializers import serialize
from ..models import OrderIn
from ..models.validators import check_address, check_phone
from ..services.telegram import notify_order

router = APIRouter()


@router.post("", status_code=201)
async def create_order(
    body: OrderIn, user: dict = Depends(get_current_user)
) -> dict:
    db = get_db()

    # Merge duplicate product ids coming from the client
    qty_by_product: dict[ObjectId, int] = {}
    for item in body.items:
        product_id = ObjectId(item.product_id)
        qty_by_product[product_id] = qty_by_product.get(product_id, 0) + item.qty

    # Prices ALWAYS come from the database, never from the client
    products = await db.products.find(
        {"_id": {"$in": list(qty_by_product)}, "is_available": True}
    ).to_list(1000)

    if len(products) != len(qty_by_product):
        raise HTTPException(
            status_code=400, detail="One or more products are unavailable."
        )

    items = [
        {
            "product_id": product["_id"],
            "name": product["name"],
            "price": product["price"],
            "qty": qty_by_product[product["_id"]],
        }
        for product in products
    ]
    total = round(sum(item["price"] * item["qty"] for item in items), 2)

    # Delivery details: request body first, then the saved profile details
    phone = (body.phone or user.get("phone") or "").strip()
    address = (body.address or user.get("address") or "").strip()

    if not phone or not address:
        raise ApiError(
            status_code=400,
            detail="Please add your phone number and delivery address before "
            "placing the order.",
            code="MISSING_DELIVERY_DETAILS",
        )

    # Re-validate the resolved values (profile data may be outdated)
    try:
        phone = check_phone(phone)
        address = check_address(address)
    except ValueError as error:
        raise ApiError(
            status_code=400, detail=str(error), code="INVALID_DELIVERY_DETAILS"
        ) from error

    order = {
        "user_id": user["_id"],
        "items": items,
        "total": total,
        "phone": phone,
        "address": address,
        "status": "pending",
        "created_at": datetime.now(timezone.utc),
    }
    result = await db.orders.insert_one(order)
    order["_id"] = result.inserted_id

    # Notify Telegram — failure never blocks or rolls back the order
    asyncio.create_task(notify_order(serialize(order)))

    return {"order": serialize(order)}


@router.get("")
async def list_orders(user: dict = Depends(get_current_user)) -> dict:
    docs = (
        await get_db()
        .orders.find({"user_id": user["_id"]})
        .sort("created_at", -1)
        .to_list(50)
    )
    return {"orders": [serialize(doc) for doc in docs]}
