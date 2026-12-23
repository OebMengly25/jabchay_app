"""Schema for POST /api/orders.

Prices are NOT accepted from the client — the server looks them up
in MongoDB and computes the total itself.
"""
from bson import ObjectId
from pydantic import BaseModel, field_validator, model_validator

from .validators import check_address, check_phone


class OrderItemIn(BaseModel):
    product_id: str
    qty: int

    @field_validator("product_id")
    @classmethod
    def validate_product_id(cls, value: str) -> str:
        if not ObjectId.is_valid(value):
            raise ValueError("Invalid product id.")
        return value

    @field_validator("qty")
    @classmethod
    def validate_qty(cls, value: int) -> int:
        if not 1 <= value <= 50:
            raise ValueError("Quantity must be between 1 and 50.")
        return value


class OrderIn(BaseModel):
    items: list[OrderItemIn]
    phone: str | None = None
    address: str | None = None

    @model_validator(mode="after")
    def validate_items(self) -> "OrderIn":
        if not 1 <= len(self.items) <= 30:
            raise ValueError("Order must contain 1-30 items.")
        return self

    @field_validator("phone")
    @classmethod
    def validate_phone(cls, value: str | None) -> str | None:
        if value is None or not value.strip():
            return None  # falls back to the saved profile phone
        return check_phone(value)

    @field_validator("address")
    @classmethod
    def validate_address(cls, value: str | None) -> str | None:
        if value is None or not value.strip():
            return None  # falls back to the saved profile address
        return check_address(value)
