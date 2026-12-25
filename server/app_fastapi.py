"""The web address layer for the Flutter app. A thin wrapper over handlers.py.

NOT run yet: FastAPI cannot be installed in the build workspace. The pieces it uses
(auth.py, ratelimit.py, handlers.py, store.py) are tested separately. First run on a
machine with the packages in requirements.txt:  uvicorn app_fastapi:app
Settings come from environment variables, never from the code:
  FM_SECRET        long random string that signs session tokens (32+ characters)
  FM_PROJECT_ID    the phone sign-in project this server accepts tokens from
"""
import os
from datetime import date
from fastapi import Depends, FastAPI, Header, HTTPException, Request
from pydantic import BaseModel, Field
from auth import AuthError, make_session, read_session, require_secret, verify_provider_token
from ratelimit import RateLimiter
from store import Store
import handlers as h

SECRET = require_secret(os.environ.get("FM_SECRET"))          # refuses to start without a strong secret
PROJECT_ID = os.environ["FM_PROJECT_ID"]
PUBLIC_KEYS: dict[str, str] = {}   # filled from the provider's published keys at startup and refreshed hourly

app = FastAPI(title="Finance Manager", docs_url=None, redoc_url=None)   # no public docs page
store = Store(os.environ.get("FM_DB", "fm.db"))
signin_limit = RateLimiter(10, 60)       # 10 sign-in attempts a minute per internet address
user_limit = RateLimiter(120, 60)        # 120 calls a minute per person


def current_user(authorization: str = Header("")) -> str:
    if not authorization.startswith("Bearer "):
        raise HTTPException(401, "sign in first")
    try:
        user = read_session(authorization[7:], SECRET)
    except AuthError:
        raise HTTPException(401, "sign in again")
    if not user_limit.allow(user):
        raise HTTPException(429, "too many requests")
    return user


class Exchange(BaseModel):
    token: str = Field(max_length=4000)


class Sms(BaseModel):
    text: str = Field(max_length=h.MAX_SMS_CHARS)
    received: date | None = None


class Cap(BaseModel):
    amount: float | None = None


class Tax(BaseModel):
    inputs: dict
    year: str = "2026-27"


@app.post("/auth/exchange")
def exchange(b: Exchange, request: Request):
    if not signin_limit.allow(request.client.host if request.client else "unknown"):
        raise HTTPException(429, "too many attempts")
    try:
        user = verify_provider_token(b.token, PROJECT_ID, PUBLIC_KEYS)
    except AuthError:
        raise HTTPException(401, "sign-in failed")
    return {"session": make_session(user, SECRET)}


@app.post("/sms")
def sms(b: Sms, user: str = Depends(current_user)):
    return h.ingest_sms(store, user, b.text, b.received)


@app.get("/month/{year}/{month}")
def month(year: int, month: int, user: str = Depends(current_user)):
    if not (2000 <= year <= 2100 and 1 <= month <= 12):
        raise HTTPException(422, "bad month")
    return h.month_view(store, user, year, month)


@app.put("/cap/{category}")
def cap(category: str, b: Cap, user: str = Depends(current_user)):
    return h.set_cap(store, user, category, b.amount)


@app.post("/tax")
def tax(b: Tax, user: str = Depends(current_user)):
    return h.tax_view(b.inputs, b.year)


@app.post("/resolve/{txn}/{kind}")
def resolve(txn: str, kind: str, user: str = Depends(current_user)):
    return h.resolve(store, user, txn, kind)


@app.delete("/me")
def delete_me(user: str = Depends(current_user)):
    return h.delete_account(store, user)
