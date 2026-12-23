"""The web address layer for the Flutter app. A thin wrapper over handlers.py.

NOT run or tested yet: FastAPI cannot be installed in the build workspace.
It is written so the first run on a machine with FastAPI is `uvicorn app_fastapi:app`.
SECURITY: the user is taken from a header here only as a placeholder. Real sign-in
(phone number + one-time code) is its own step and must replace `who` before any real data goes in.
"""
from datetime import date
from fastapi import FastAPI, Header, HTTPException
from pydantic import BaseModel
from store import Store
import handlers as h

app = FastAPI(title="Finance Manager")
store = Store("fm.db")


def who(x_user: str = Header(...)) -> str:
    if not x_user:
        raise HTTPException(401)
    return x_user


class Sms(BaseModel):
    text: str
    received: date | None = None


class Cap(BaseModel):
    amount: float | None = None


class Tax(BaseModel):
    inputs: dict
    year: str = "2026-27"


@app.post("/sms")
def sms(b: Sms, x_user: str = Header(...)):
    return h.ingest_sms(store, who(x_user), b.text, b.received)


@app.get("/month/{year}/{month}")
def month(year: int, month: int, x_user: str = Header(...)):
    return h.month_view(store, who(x_user), year, month)


@app.put("/cap/{category}")
def cap(category: str, b: Cap, x_user: str = Header(...)):
    return h.set_cap(store, who(x_user), category, b.amount)


@app.post("/tax")
def tax(b: Tax):
    return h.tax_view(b.inputs, b.year)


@app.post("/resolve/{txn}/{kind}")
def resolve(txn: str, kind: str, x_user: str = Header(...)):
    return h.resolve(store, who(x_user), txn, kind)
