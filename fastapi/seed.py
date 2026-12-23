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
    # ---------- Drinks ----------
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
    {
        "name": "Classic Milk Tea",
        "description": "Creamy milk tea with chewy tapioca pearls",
        "price": 1.75,
        "category": "Drinks",
        "image_url": "https://images.unsplash.com/photo-1558857563-b371033873b8?w=600&q=80&fit=crop",
        "is_available": True,
    },
    {
        "name": "Strawberry Limeade",
        "description": "Sweet strawberries, fresh lime, ice cold",
        "price": 1.50,
        "category": "Drinks",
        "image_url": "https://images.unsplash.com/photo-1497534446932-c925b458314e?w=600&q=80&fit=crop",
        "is_available": True,
    },
    # ---------- Fruits ----------
    {
        "name": "Fresh Watermelon",
        "description": "Chilled watermelon slices, no added sugar",
        "price": 1.75,
        "category": "Fruits",
        "image_url": "https://images.unsplash.com/photo-1587049352846-4a222e784d38?w=600&q=80&fit=crop",
        "is_available": True,
    },
    {
        "name": "Fresh Apples",
        "description": "Crisp red apples, washed and ready to eat",
        "price": 1.00,
        "category": "Fruits",
        "image_url": "https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?w=600&q=80&fit=crop",
        "is_available": True,
    },
    {
        "name": "Bananas",
        "description": "Ripe sweet bananas, a natural energy snack",
        "price": 0.75,
        "category": "Fruits",
        "image_url": "https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=600&q=80&fit=crop",
        "is_available": True,
    },
    # ---------- Snacks ----------
    {
        "name": "French Fries",
        "description": "Golden crispy fries with herbs",
        "price": 1.50,
        "category": "Snacks",
        "image_url": "https://images.unsplash.com/photo-1573080496219-bb080dd4f877?w=600&q=80&fit=crop",
        "is_available": True,
    },
    {
        "name": "Chicken Tenders",
        "description": "Crispy chicken tenders with dip",
        "price": 2.25,
        "category": "Snacks",
        "image_url": "https://images.unsplash.com/photo-1562967914-608f82629710?w=600&q=80&fit=crop",
        "is_available": True,
    },
    {
        "name": "Chocolate Candy Bar",
        "description": "Your favorite chocolate bar for a sweet break",
        "price": 1.00,
        "category": "Snacks",
        "image_url": "https://images.unsplash.com/photo-1621939514649-280e2ee25f60?w=600&q=80&fit=crop",
        "is_available": True,
    },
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
