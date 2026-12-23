"""MongoDB (Atlas or local) connection using Motor, the async driver."""
from motor.motor_asyncio import AsyncIOMotorClient, AsyncIOMotorDatabase

from .config import MONGODB_URI, MONGODB_DB_NAME

client: AsyncIOMotorClient | None = None
db: AsyncIOMotorDatabase | None = None


async def connect_db() -> None:
    """Connects to MongoDB and verifies the connection with a ping."""
    global client, db

    if not MONGODB_URI:
        raise RuntimeError(
            "MONGODB_URI is missing. Copy .env.example to .env and fill it in."
        )

    client = AsyncIOMotorClient(MONGODB_URI)
    # Use the database named in the URI when present, otherwise 'jabchay'
    try:
        default_db = client.get_default_database()
    except Exception:
        default_db = None
    db = client[MONGODB_DB_NAME] if default_db is None else default_db

    await client.admin.command("ping")
    print(f"MongoDB connected: {db.name}")


async def close_db() -> None:
    if client is not None:
        client.close()


def get_db() -> AsyncIOMotorDatabase:
    if db is None:
        raise RuntimeError("Database is not connected yet.")
    return db
