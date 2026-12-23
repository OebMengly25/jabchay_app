"""Schema for PUT /api/me (name, phone and/or address)."""
from pydantic import BaseModel, field_validator

from .validators import check_address, check_phone


class MeUpdate(BaseModel):
    # Only the fields present in the request are updated
    name: str | None = None
    phone: str | None = None
    address: str | None = None

    @field_validator("name")
    @classmethod
    def validate_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        value = value.strip()
        if not 2 <= len(value) <= 80:
            raise ValueError("Name must be 2-80 characters.")
        return value

    @field_validator("phone")
    @classmethod
    def validate_phone(cls, value: str | None) -> str | None:
        if value is None:
            return None
        if not value.strip():
            return ""  # empty string clears the saved phone
        return check_phone(value)

    @field_validator("address")
    @classmethod
    def validate_address(cls, value: str | None) -> str | None:
        if value is None:
            return None
        if not value.strip():
            return ""  # empty string clears the saved address
        return check_address(value)
