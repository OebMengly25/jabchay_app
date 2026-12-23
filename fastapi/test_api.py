"""End-to-end API checks for the JabChay backend.

Start the server first:
    uvicorn app.main:app --port 7186
Then run:
    python test_api.py
"""
import sys
import uuid

import httpx

BASE = "http://127.0.0.1:7186"
passed = 0
failed = 0


def check(name: str, condition: bool, detail: str = "") -> None:
    global passed, failed
    if condition:
        passed += 1
        print(f"  PASS  {name}")
    else:
        failed += 1
        print(f"  FAIL  {name}  {detail}")


def wait_for_server() -> bool:
    for _ in range(30):
        try:
            if httpx.get(f"{BASE}/api/health", timeout=2).status_code == 200:
                return True
        except httpx.HTTPError:
            pass
        import time

        time.sleep(1)
    return False


def main() -> None:
    if not wait_for_server():
        print("Server is not running. Start it with: uvicorn app.main:app --port 7186")
        sys.exit(1)

    client = httpx.Client(base_url=BASE, timeout=15)

    print("\n-- Products --")
    r = client.get("/api/health")
    check("GET /api/health", r.status_code == 200 and r.json().get("ok") is True)

    r = client.get("/api/products")
    products = r.json().get("products", []) if r.status_code == 200 else []
    check(
        "GET /api/products returns the 2 seeded drinks",
        r.status_code == 200 and len(products) >= 2,
        f"status={r.status_code} count={len(products)}",
    )

    r = client.get("/api/products", params={"category": "Drinks"})
    check(
        "?category=Drinks",
        r.status_code == 200 and len(r.json().get("products", [])) >= 2,
    )
    r = client.get("/api/products", params={"category": "Nope"})
    check("?category=Nope returns 0", r.json().get("products") == [])

    r = client.get("/api/products", params={"search": "peach"})
    names = [p["name"] for p in r.json().get("products", [])]
    check("?search=peach finds Ice Peach Tea", "Ice Peach Tea" in names, str(names))

    pid = products[0]["_id"]
    r = client.get(f"/api/products/{pid}")
    check(
        "GET /api/products/{id}",
        r.status_code == 200 and r.json()["product"]["_id"] == pid,
    )
    r = client.get("/api/products/not-a-valid-id")
    check("GET /api/products/{bad id} -> 404", r.status_code == 404)

    print("\n-- Auth --")
    email = f"test-{uuid.uuid4().hex[:8]}@example.com"
    payload = {"name": "Test User", "email": email, "password": "password123"}

    r = client.post("/api/auth/register", json=payload)
    body = r.json() if r.status_code in (200, 201) else {}
    check(
        "POST /api/auth/register",
        r.status_code == 201 and "token" in body and body["user"]["email"] == email,
        f"status={r.status_code}",
    )
    token = body.get("token", "")
    auth = {"Authorization": f"Bearer {token}"}

    r = client.post("/api/auth/register", json=payload)
    check("duplicate email -> 409", r.status_code == 409, f"status={r.status_code}")

    r = client.post(
        "/api/auth/register",
        json={"name": "Weak", "email": "weak@example.com", "password": "short"},
    )
    check("password under 8 chars -> 400", r.status_code == 400)

    r = client.post("/api/auth/login", json={"email": email, "password": "password123"})
    check("POST /api/auth/login", r.status_code == 200 and "token" in r.json())

    r = client.post("/api/auth/login", json={"email": email, "password": "wrongpass1"})
    check("wrong password -> 401", r.status_code == 401, f"status={r.status_code}")

    print("\n-- Profile --")
    r = client.get("/api/me")
    check("GET /api/me without token -> 401", r.status_code == 401)

    r = client.get("/api/me", headers=auth)
    check(
        "GET /api/me",
        r.status_code == 200 and r.json()["user"]["email"] == email,
    )

    # Profile still has no delivery details at this point
    r = client.post(
        "/api/orders", headers=auth, json={"items": [{"product_id": pid, "qty": 2}]}
    )
    check(
        "order without delivery details -> 400 + code",
        r.status_code == 400
        and r.json().get("code") == "MISSING_DELIVERY_DETAILS",
        f"status={r.status_code} body={r.json()}",
    )

    r = client.put("/api/me", headers=auth, json={"phone": "12"})
    check("invalid phone -> 400", r.status_code == 400)

    r = client.put("/api/me", headers=auth, json={"address": "short"})
    check("address under 10 chars -> 400", r.status_code == 400)

    r = client.put(
        "/api/me",
        headers=auth,
        json={
            "name": "Test Updated",
            "phone": "+1 555 123 4567",
            "address": "12 Green Street, Tea Town",
        },
    )
    check(
        "PUT /api/me updates name, phone, address",
        r.status_code == 200
        and r.json()["user"]["name"] == "Test Updated"
        and r.json()["user"]["phone"] == "+1 555 123 4567",
        f"status={r.status_code}",
    )

    print("\n-- Orders --")
    r = client.post(
        "/api/orders",
        headers=auth,
        json={"items": [{"product_id": pid, "qty": 2, "price": 0.01}]},
    )
    order = r.json().get("order", {}) if r.status_code == 201 else {}
    check(
        "POST /api/orders (server computes total)",
        r.status_code == 201 and order.get("total") == 2.5,
        f"status={r.status_code} total={order.get('total')}",
    )
    check(
        "order stores its own phone/address copy",
        order.get("phone") == "+1 555 123 4567"
        and order.get("address") == "12 Green Street, Tea Town",
    )

    r = client.post(
        "/api/orders",
        headers=auth,
        json={"items": [{"product_id": pid, "qty": 1, "price": 0.01}]},
    )
    check(
        "client-sent price is ignored (total = 1.25)",
        r.status_code == 201 and r.json()["order"]["total"] == 1.25,
        f"total={r.json().get('order', {}).get('total')}",
    )

    r = client.post(
        "/api/orders",
        headers=auth,
        json={"items": [{"product_id": "000000000000000000000000", "qty": 1}]},
    )
    check("unknown product -> 400", r.status_code == 400, f"status={r.status_code}")

    r = client.post(
        "/api/orders", headers=auth, json={"items": [{"product_id": pid, "qty": 99}]}
    )
    check("qty over 50 -> 400", r.status_code == 400, f"status={r.status_code}")

    r = client.get("/api/orders", headers=auth)
    orders = r.json().get("orders", [])
    check(
        "GET /api/orders returns history",
        r.status_code == 200 and len(orders) == 2,
        f"count={len(orders)}",
    )

    print(f"\n{'=' * 46}\n{passed} passed, {failed} failed")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
