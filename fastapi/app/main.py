"""JabChay API — FastAPI + MongoDB.

Run:  uvicorn app.main:app --reload --port 7186
"""
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from slowapi.errors import RateLimitExceeded

from .core.config import FRONTEND_URL
from .core.db import close_db, connect_db
from .core.limiter import limiter
from .routers import auth, orders, products, users


def _first_error_message(errors: list) -> str:
    """Turns the first Pydantic error into a clean, user-facing message."""
    error = errors[0] if errors else {}
    message = str(error.get("msg", "Invalid input."))
    if error.get("type") == "value_error" and message.startswith("Value error, "):
        message = message[len("Value error, ") :]
    return message


@asynccontextmanager
async def lifespan(_: FastAPI):
    await connect_db()
    yield
    await close_db()


app = FastAPI(
    title="JabChay API",
    description="Bubble tea ordering API for the JabChay Flutter website.",
    version="1.0.0",
    lifespan=lifespan,
)

# CORS — only the frontend: the exact FRONTEND_URL from .env plus the
# localhost origins used while developing with `flutter run -d chrome`.
app.add_middleware(
    CORSMiddleware,
    allow_origins=[FRONTEND_URL] if FRONTEND_URL else [],
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["*"],
    allow_headers=["*"],
)

# slowapi rate limiting (auth routes declare their own limits)
app.state.limiter = limiter


# ---- Error handling: every error is {"error": "..."} ------------------------
@app.exception_handler(HTTPException)
async def http_exception_handler(_: Request, exc: HTTPException) -> JSONResponse:
    content: dict = {"error": exc.detail}
    code = getattr(exc, "code", None)
    if code:
        content["code"] = code
    return JSONResponse(
        status_code=exc.status_code, content=content, headers=exc.headers
    )


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(
    _: Request, exc: RequestValidationError
) -> JSONResponse:
    return JSONResponse(
        status_code=400, content={"error": _first_error_message(exc.errors())}
    )


@app.exception_handler(RateLimitExceeded)
async def rate_limit_handler(_: Request, __: RateLimitExceeded) -> JSONResponse:
    return JSONResponse(
        status_code=429,
        content={"error": "Too many attempts. Please try again in 15 minutes."},
    )


# ---- Health check -----------------------------------------------------------
@app.get("/api/health")
async def health() -> dict:
    return {"ok": True, "service": "jabchay-api"}


# ---- Routes -----------------------------------------------------------------
app.include_router(auth.router, prefix="/api/auth", tags=["auth"])
app.include_router(products.router, prefix="/api/products", tags=["products"])
app.include_router(users.router, prefix="/api/me", tags=["me"])
app.include_router(orders.router, prefix="/api/orders", tags=["orders"])
