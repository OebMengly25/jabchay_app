# JabChay — Bubble Tea Ordering Website

A responsive ordering website for a bubble tea shop ("Fresh • Clean • Local").
Customers browse drinks, build a basket, sign in and place orders — the shop
gets every order in Telegram.

```
Flutter Web (Dart)  ──►  FastAPI (Python)  ──►  MongoDB
                                │
                                └──►  Telegram bot
```

**Languages:** all code is **Dart** (frontend) and **Python** (backend).
The only other files are configs: `pubspec.yaml`, `requirements.txt`,
`.env`, `.gitignore`, `README.md`. No JavaScript/TypeScript, no Firebase —
MongoDB is the only database and auth is the FastAPI backend's own
bcrypt + JWT.

## Project structure

```
jabchay_app/
├── .venv/                  # Python virtualenv (created by python -m venv)
├── .vscode/                # editor settings (interpreter = .venv)
├── frontend/               # Flutter Web app (Dart)
│   ├── lib/
│   │   ├── core/           # router, theme, config, validators
│   │   ├── models/         # Product, BasketItem, Order, AppUser
│   │   ├── services/       # dio API client, auth/products/orders, JWT storage
│   │   ├── providers/      # Riverpod: auth, basket, catalog, orders
│   │   ├── screens/        # home, basket, checkout, auth, profile, orders
│   │   └── widgets/        # cards, buttons, stepper, nav shell
│   ├── test/               # unit tests (flutter test)
│   └── web/                # Flutter web shell
├── fastapi/                # FastAPI app (Python) — see fastapi/README.md
│   ├── app/                # core, models, routers, services
│   ├── Dockerfile          # container image for the API
│   ├── seed.py             # sample products
│   └── test_api.py         # 24 end-to-end API checks
├── mongodb/
│   └── Dockerfile          # MongoDB image
├── .env                    # secrets (git-ignored) — never commit
├── .env.example            # template for .env
├── .gitignore
├── docker-compose.yml      # runs MongoDB + FastAPI together
└── README.md               # this file
```

## Run it locally

### Option A — Docker (everything)

With Docker installed, MongoDB and the API start together:

```powershell
Copy-Item .env.example .env    # once — then edit JWT_SECRET / Telegram values
docker compose up --build
```

- API: <http://127.0.0.1:7186/docs>
- MongoDB: `mongodb://localhost:27017/jabchay` (data kept in the `mongo-data` volume)

Seed the sample products once (from the host, with the API running):

```powershell
.venv\Scripts\python fastapi\seed.py
```

Stop everything with `docker compose down` (add `-v` to also delete the database).

### Option B — by hand

#### 1. Database (MongoDB)

Either create a free [MongoDB Atlas](https://www.mongodb.com/atlas) cluster, or
run MongoDB locally with Docker:

```powershell
docker run -d -p 27017:27017 --name jabchay-mongo mongo
```

#### 2. Backend (FastAPI)

```powershell
python -m venv .venv
.venv\Scripts\pip install -r fastapi\requirements.txt   # macOS/Linux: pip install -r fastapi/requirements.txt
Copy-Item .env.example .env                             # macOS/Linux: cp .env.example .env
# edit .env: MONGODB_URI, JWT_SECRET, Telegram values (see fastapi/README.md)
.venv\Scripts\python fastapi\seed.py                    # create the sample products
cd fastapi
..\.venv\Scripts\uvicorn app.main:app --reload --port 7186
```

API docs: <http://127.0.0.1:7186/docs> · Health: <http://127.0.0.1:7186/api/health>

Optional end-to-end checks (server must be running):

```powershell
.venv\Scripts\python fastapi\test_api.py    # expected: 24 passed, 0 failed
```

#### 3. Frontend (Flutter Web)

```powershell
cd frontend
flutter pub get
flutter run -d chrome
```

The app talks to `http://localhost:7186/api` by default (see
`lib/core/config.dart`). Override it without editing code:

```powershell
flutter run -d chrome --dart-define=API_BASE_URL=http://192.168.1.10:7186/api
```

### 4. Telegram notifications

Create a bot with **@BotFather**, send it `/start`, then read your chat id from
`https://api.telegram.org/bot<TOKEN>/getUpdates`. Put the token + chat id in
`.env` — full steps in `fastapi/README.md`.

## Tests

```powershell
# Backend (server running on :7186)
.venv\Scripts\python fastapi\test_api.py

# Frontend
cd frontend;  flutter test;  flutter analyze
```

## Deploy

### Frontend — Flutter Web

```powershell
cd frontend
flutter build web
```

Host the generated `frontend/build/web` folder on any static host:

| Host | Steps |
|---|---|
| **Netlify** | Drag `build/web` into <https://app.netlify.com/drop>, or connect the repo with build command `cd frontend && flutter build web` and publish directory `frontend/build/web` |
| **Vercel** | Import the repo, framework **Other**, build `cd frontend && flutter build web`, output `frontend/build/web` |
| **GitHub Pages** | Push `build/web` contents to a `gh-pages` branch (or use an action such as `flutter action` with `flutter build web`) |

#### GitHub Pages — step by step (only `flutter build web`)

```powershell
cd frontend
flutter build web --release --base-href /jabchay_app/
cd build\web
git init
git add .
git commit -m "deploy"
git push -f https://github.com/OebMengly25/jabchay_app.git HEAD:gh-pages
```

Then in the repo on GitHub: **Settings → Pages → Source: Deploy from a branch →
`gh-pages` / root**. The site appears at
<https://oebmengly25.github.io/jabchay_app/>.

Re-run those commands after every frontend change. Once the backend is hosted,
bake its URL into the build:

```powershell
flutter build web --release --base-href /jabchay_app/ --dart-define=API_BASE_URL=https://YOUR-BACKEND.onrender.com/api
```


Tell the backend where the site lives:

```powershell
flutter build web --dart-define=API_BASE_URL=https://YOUR-BACKEND.onrender.com/api
```

### Backend — Render / Railway

1. Push the repo to GitHub (`.env` is git-ignored).
2. Create a **Web Service** from `fastapi/`:
   - **Build:** `pip install -r requirements.txt`
   - **Start:** `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
3. Add the environment variables from `.env.example`
   (`MONGODB_URI`, `JWT_SECRET`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`).
4. Set `FRONTEND_URL=https://your-site.netlify.app` so CORS allows **only**
   your frontend (localhost is allowed automatically during development).
5. Run `.venv\Scripts\python fastapi\seed.py` once against Atlas to create the products.

### Database — MongoDB Atlas (free tier)

1. Create a free M0 cluster → Database Access: add a user → Network Access:
   allow your hosting provider (or `0.0.0.0/0`).
2. Copy the connection string into `MONGODB_URI`:
   `mongodb+srv://USER:PASSWORD@cluster0.xxxxx.mongodb.net/jabchay`
3. Run `.venv\Scripts\python fastapi\seed.py` once.

## Design

Dark green `#14573D`, light background `#F3F5F1`, green `+` buttons `#22A04B`,
white rounded cards, Inter font. Mobile-style layout with a bottom navigation
bar (Home · Basket · Profile); on wide screens the whole app sits centered in
a max-width column.

## Validation rules (enforced on both sides)

- **Phone:** required, 8–15 digits (spaces, `+` and `-` allowed)
- **Address:** required, minimum 10 characters
- Errors appear under each field and **Place order** stays disabled until both
  are valid — the FastAPI backend re-validates everything with Pydantic.
