"""Password hashing (passlib + bcrypt) and JWT tokens (PyJWT)."""
from datetime import datetime, timedelta, timezone

import jwt
from passlib.context import CryptContext

from .config import JWT_SECRET, jwt_expiry_seconds

_pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def hash_password(password: str) -> str:
    return _pwd_context.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    if not password_hash:
        return False
    try:
        return _pwd_context.verify(password, password_hash)
    except ValueError:
        return False


def create_token(user_id: str) -> str:
    expires = datetime.now(timezone.utc) + timedelta(seconds=jwt_expiry_seconds())
    return jwt.encode(
        {"sub": user_id, "exp": expires},
        JWT_SECRET,
        algorithm="HS256",
    )


def decode_token(token: str) -> str | None:
    """Returns the user id, or None when the token is invalid/expired."""
    try:
        payload = jwt.decode(token, JWT_SECRET, algorithms=["HS256"])
    except jwt.PyJWTError:
        return None
    sub = payload.get("sub")
    return str(sub) if sub else None
