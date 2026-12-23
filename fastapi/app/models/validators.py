"""Shared validation helpers — mirror the Flutter form rules exactly."""
import re

_ALLOWED_PHONE_CHARS = re.compile(r"^[\d\s+-]+$")


def check_phone(value: str) -> str:
    """Required: 8-15 digits (spaces, + and - allowed)."""
    value = value.strip()
    digits = re.sub(r"[\s+-]", "", value)
    if (
        not value
        or not _ALLOWED_PHONE_CHARS.match(value)
        or not 8 <= len(digits) <= 15
    ):
        raise ValueError("Enter a valid phone number (8-15 digits).")
    return value


def check_address(value: str) -> str:
    """Required: at least 10 characters."""
    value = value.strip()
    if len(value) < 10:
        raise ValueError("Delivery address must be at least 10 characters.")
    return value
