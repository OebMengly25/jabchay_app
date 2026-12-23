"""Seed script — creates the JabChay products.

Run with:  python seed.py   (safe to run multiple times, updates by name)
"""
import asyncio
from datetime import datetime, timezone
from pathlib import Path

from dotenv import load_dotenv
from motor.motor_asyncio import AsyncIOMotorClient

# The .env file lives at the project root (one level above fastapi/)
load_dotenv(Path(__file__).resolve().parent.parent / ".env")

PRODUCTS = [
    {
        "name": "Ice Peach Tea",
        "description": "Refreshing, ice cold, peaches flavor",
        "price": 1.25,
        "category": "Drinks",
        "image_url": "https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=600&q=80&fit=crop",
        "is_available": True,
    },
    {
        "name": "Ice Strawberry Tea",
        "description": "Natural, refreshing with strawberry bits",
        "price": 1.25,
        "category": "Drinks",
        "image_url": "https://images.unsplash.com/photo-1595981267035-7b04ca84a82d?w=600&q=80&fit=crop",
        "is_available": True,
    },
    # Want more variety for the Fruits / Snacks chips? Duplicate a block,
    # change name/category/image_url, then run `python seed.py` again:
    # {
    #     "name": "Fresh Watermelon",
    #     "description": "Chilled watermelon slices, no added sugar",
    #     "price": 1.75,
    #     "category": "Fruits",
    #     "image_url": "https://images.unsplash.com/photo-1497534446932-c925b458314e?w=600&q=80&fit=crop",
    #     "is_available": True,
    # },
]


async def main() -> None:
    import os

    uri = os.getenv("MONGODB_URI")
    if not uri:
        raise SystemExit("MONGODB_URI is missing. Copy .env.example to .env first.")

    client = AsyncIOMotorClient(uri)
    try:
        try:
            db = client.get_default_database() or client["jabchay"]
        except Exception:
            db = client["jabchay"]

        for product in PRODUCTS:
            await db.products.update_one(
                {"name": product["name"]},
                {"$set": {**product, "created_at": datetime.now(timezone.utc)}},
                upsert=True,
            )
            print(f"Seeded: {product['name']} (${product['price']:.2f})")

        count = await db.products.count_documents({})
        print(f"Done. Products in database: {count}")
    finally:
        client.close()


if __name__ == "__main__":
    asyncio.run(main())
