"""JabChay backend configuration.

Every secret lives in the project-root .env — never in the Flutter app.
"""
import os
from pathlib import Path

from dotenv import load_dotenv

# Load the root .env no matter where uvicorn is started from.
# (Inside Docker the variables come from compose instead — load_dotenv
# never overrides variables that are already set.)
load_dotenv(Path(__file__).resolve().parent.parent.parent.parent / ".env")

MONGODB_URI: str = os.getenv("MONGODB_URI", "")
MONGODB_DB_NAME: str = "jabchay"
JWT_SECRET: str = os.getenv("JWT_SECRET", "")
JWT_EXPIRES_IN: str = os.getenv("JWT_EXPIRES_IN", "7d")
TELEGRAM_BOT_TOKEN: str = os.getenv("TELEGRAM_BOT_TOKEN", "")
TELEGRAM_CHAT_ID: str = os.getenv("TELEGRAM_CHAT_ID", "")
# Exact origin of the deployed site, e.g. https://jabchay.netlify.app
# (localhost / 127.0.0.1 dev servers are always allowed while developing)
FRONTEND_URL: str = os.getenv("FRONTEND_URL", "").rstrip("/")
PORT: int = int(os.getenv("PORT", "7186"))


def jwt_expiry_seconds() -> int:
    """Parses values like '7d', '12h', '30m', '3600s' or plain seconds."""
    value = JWT_EXPIRES_IN.strip().lower()
    if value and value[-1] in "dhms":
        try:
            amount = int(value[:-1])
        except ValueError:
            return 7 * 24 * 3600
        return amount * {"d": 86400, "h": 3600, "m": 60, "s": 1}[value[-1]]
    try:
        return int(value)
    except ValueError:
        return 7 * 24 * 3600
