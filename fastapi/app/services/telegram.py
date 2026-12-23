"""Telegram notifications for new orders.

Failures are logged and NEVER break order creation.
"""
import asyncio

import httpx

from ..core.config import TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID


def order_message(order: dict) -> str:
    """The exact message format required by the spec."""
    items = ", ".join(
        f"{item['name']} x{item['qty']}" for item in order.get("items", [])
    )
    return "\n".join(
        [
            "New order",
            f"Items: {items}",
            f"Total: ${order['total']:.2f}",
            f"Phone: {order['phone']}",
            f"Address: {order['address']}",
        ]
    )


async def send_order_message(order: dict) -> bool:
    """Sends the order message to the shop's Telegram chat."""
    if not TELEGRAM_BOT_TOKEN or not TELEGRAM_CHAT_ID:
        print(
            "[telegram] TELEGRAM_BOT_TOKEN / TELEGRAM_CHAT_ID not set - "
            "skipping notification"
        )
        return False

    url = f"https://api.telegram.org/bot{TELEGRAM_BOT_TOKEN}/sendMessage"
    async with httpx.AsyncClient(timeout=10) as http:
        response = await http.post(
            url, json={"chat_id": TELEGRAM_CHAT_ID, "text": order_message(order)}
        )

    if response.is_error:
        raise RuntimeError(f"Telegram API {response.status_code}: {response.text}")

    return True


async def notify_order(order: dict) -> None:
    """Fire-and-forget wrapper: the order is already saved."""
    try:
        await send_order_message(order)
    except Exception as error:  # noqa: BLE001 - logging only
        print(f"[telegram] failed to send order message: {error}")
