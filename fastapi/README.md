# JabChay — FastAPI service (FastAPI + MongoDB)

Python REST API for the JabChay ordering website. It handles auth (bcrypt + JWT),
the product catalogue, profiles and orders, and notifies a Telegram bot when a
new order arrives.

```
Flutter Web  ──►  FastAPI (this)  ──►  MongoDB
                      │
                      └──►  Telegram bot (httpx)
```

## Folder structure

```
fastapi/
├── app/
│   ├── main.py              # FastAPI app, CORS, error handlers, /api/health
│   ├── core/
│   │   ├── config.py        # loads the root .env (all secrets)
│   │   ├── security.py      # passlib bcrypt hashing + PyJWT tokens
│   │   ├── db.py            # Motor (async MongoDB) connection
│   │   ├── deps.py          # get_current_user (JWT auth dependency)
│   │   ├── errors.py        # ApiError with machine-readable code
│   │   ├── limiter.py       # slowapi rate limiter
│   │   └── serializers.py   # Mongo document -> JSON (ObjectId, dates)
│   ├── models/              # Pydantic request schemas + validation rules
│   │   ├── auth.py          # register / login
│   │   ├── user.py          # PUT /me
│   │   ├── order.py         # POST /orders
│   │   └── validators.py    # phone (8-15 digits) + address (min 10) rules
│   ├── routers/
│   │   ├── auth.py          # POST /api/auth/register, /api/auth/login
│   │   ├── products.py      # GET /api/products, /{id}
│   │   ├── users.py         # GET/PUT /api/me
│   │   └── orders.py        # POST/GET /api/orders
│   └── services/telegram.py # order notification (never blocks the order)
├── seed.py                  # creates the sample products (safe to re-run)
├── test_api.py              # 24 end-to-end checks against a running server
├── requirements.txt
├── Dockerfile               # container image (built by docker compose)
└── README.md

../.env                      # secrets for local runs (project root, git-ignored)
../docker-compose.yml        # runs this service + mongodb together
```

The `.env` file lives at the **project root** (one level above this folder).
Inside Docker it is not needed — `docker compose` injects the variables from
the root `.env` and points `MONGODB_URI` at the `mongodb` service.

## Setup

### 1. Requirements

- Python 3.11+ (tested on 3.14)
- MongoDB — either [MongoDB Atlas](https://www.mongodb.com/atlas) (free tier)
  or a local MongoDB (Docker: `docker compose up mongodb`, or
  `docker run -d -p 27017:27017 --name jabchay-mongo mongo`)

### 2. Install dependencies (from the project root)

```powershell
python -m venv .venv
.venv\Scripts\pip install -r fastapi\requirements.txt      # macOS/Linux: pip install -r fastapi/requirements.txt
```

### 3. Configure the environment (project root)

```powershell
Copy-Item .env.example .env                       # macOS/Linux: cp .env.example .env
```

Open `.env` and fill it in:

| Variable | Meaning |
|---|---|
| `PORT` | Port the API listens on (default `7186`) |
| `MONGODB_URI` | MongoDB connection string (Atlas `mongodb+srv://...` or local) |
| `JWT_SECRET` | Random secret for signing tokens — generate with `python -c "import secrets; print(secrets.token_hex(48))"` |
| `JWT_EXPIRES_IN` | Token lifetime, e.g. `7d`, `24h` |
| `FRONTEND_URL` | Exact origin of the deployed site (CORS). Empty = only localhost allowed |
| `TELEGRAM_BOT_TOKEN` | Bot token from BotFather (see below) |
| `TELEGRAM_CHAT_ID` | Your chat id with the bot (see below) |

`.env` is listed in `.gitignore` — it is never committed, and no secret ever
goes into the Flutter code.

### 4. Seed the products (project root)

```powershell
.venv\Scripts\python fastapi\seed.py
```

Creates `Ice Peach Tea` ($1.25) and `Ice Strawberry Tea` ($1.25). Re-running it
updates the products instead of duplicating them.

### 5. Run the server (from inside fastapi/)

```powershell
cd fastapi
..\.venv\Scripts\uvicorn app.main:app --reload --port 7186
```

- API: http://127.0.0.1:7186
- Interactive docs: http://127.0.0.1:7186/docs
- Health check: http://127.0.0.1:7186/api/health

### 6. Run the end-to-end checks (server must be running)

```powershell
.venv\Scripts\python fastapi\test_api.py
```

Expected: `24 passed, 0 failed`.

## Docker

From the project root:

```powershell
docker compose up --build
```

builds `fastapi/Dockerfile` + `mongodb/Dockerfile` and starts both containers
(API on `:7186`, MongoDB on `:27017`).

## Telegram bot setup

1. In Telegram, open **@BotFather** → send `/newbot` → choose a name and username.
2. BotFather gives you a token like `123456789:AAF...`. Put it in the root
   `.env` as `TELEGRAM_BOT_TOKEN`.
3. **Send any message to your new bot** (e.g. `/start`) — the bot cannot message
   you before you do this.
4. In a browser open (replace the token):
   `https://api.telegram.org/bot123456789:AAF.../getUpdates`
5. In the JSON find `"chat":{"id":123456789,...}` — that number is your
   `TELEGRAM_CHAT_ID`. Put it in `.env`.
6. Restart the backend.

Every successful `POST /api/orders` then sends:

```
New order
Items: Ice Peach Tea x1, Ice Strawberry Tea x1
Total: $2.50
Phone: +1 555 123 4567
Address: 12 Green Street, Tea Town
```

If Telegram fails (or the chat id is empty) the order is still saved — the error
is only logged, never returned to the customer.

## API overview

| Method | Path | Auth | Notes |
|---|---|---|---|
| POST | `/api/auth/register` | — | rate limited (20 / 15 min / IP) |
| POST | `/api/auth/login` | — | rate limited (20 / 15 min / IP) |
| GET | `/api/products` | — | `?category=Drinks` and `?search=peach` |
| GET | `/api/products/{id}` | — | 404 when missing/unavailable |
| GET | `/api/me` | JWT | current user |
| PUT | `/api/me` | JWT | update `name`, `phone`, `address` |
| POST | `/api/orders` | JWT | total computed from MongoDB prices |
| GET | `/api/orders` | JWT | order history (newest first) |
| GET | `/api/health` | — | liveness probe |

Errors are always `{"error": "human message"}`, plus an optional `"code"`
(e.g. `MISSING_DELIVERY_DETAILS`).

## Deploying the backend (Render / Railway)

1. Push the repo to GitHub (`.env` is ignored automatically).
2. Create a **Web Service** pointing at `fastapi/`:
   - Build command: `pip install -r requirements.txt`
   - Start command: `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
3. Add every `.env` variable in the service's environment settings
   (`MONGODB_URI` from Atlas, a strong `JWT_SECRET`, Telegram values).
4. Set `FRONTEND_URL` to your deployed site origin (e.g. `https://jabchay.netlify.app`)
   so CORS only allows your frontend.
5. Point `MONGODB_URI` at your MongoDB Atlas cluster and run
   `python fastapi/seed.py` once.
