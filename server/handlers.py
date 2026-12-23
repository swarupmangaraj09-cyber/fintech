"""What the server can do, as plain functions.

Each function takes simple values and returns simple values (numbers, text,
lists). It knows nothing about web addresses or Telegram. A web adapter
(app_fastapi.py) and a Telegram adapter (telegram_bot.py) both call these same
functions, so the rules exist once.
"""
from __future__ import annotations
from datetime import date
from decimal import Decimal, InvalidOperation
from fm_core.sms import parse_sms
from fm_core.categorise import classify
from fm_core.summary import month_summary, SPEND_CATS
from fm_core.caps import cap_alerts
from fm_core import tax as taxmod
from fm_core import news_gate
from store import Store

# Which news theme touches which spending category (from the prototype).
NEWS_REASONS: dict[str, list[str]] = {}   # filled from the news pipeline later; empty means no news alerts yet


def num(x):
    """Decimal to a number that JSON and people can read: whole rupees stay whole."""
    if isinstance(x, Decimal):
        return int(x) if x == x.to_integral_value() else float(x)
    if isinstance(x, dict):
        return {k: num(v) for k, v in x.items()}
    if isinstance(x, (list, tuple)):
        return [num(v) for v in x]
    return x


def ingest_sms(store: Store, user: str, text: str, received: date | None = None) -> dict:
    t = parse_sms(text, received or date.today())
    if t is None:
        return {"status": "ignored", "reason": "not a completed money message"}
    c = classify(t)
    i, added = store.add(user, c)
    return {"status": "added" if added else "duplicate", "id": i, "amount": num(t.amount),
            "party": t.party, "day": t.day.isoformat(), "kind": c.kind, "category": c.category, "why": c.why}


def resolve(store: Store, user: str, txn: str, kind: str, category: str | None = None) -> dict:
    """The person's one-tap answer for a message the app was unsure about."""
    if kind not in {"income", "transfer", "spent", "invested", "refund"}:
        return {"status": "error", "reason": "unknown kind"}
    ok = store.override(user, txn, kind, category, "you told us")
    return {"status": "updated" if ok else "not_found"}


def month_view(store: Store, user: str, year: int, month: int) -> dict:
    items = store.month(user, year, month)
    s = month_summary(items, year, month)
    caps = store.caps(user)
    alerts = cap_alerts(s["spent_by_category"], caps, NEWS_REASONS)
    out = num({k: s[k] for k in ("income", "spent", "invested", "left", "overspent",
                                 "spent_by_category", "invested_by_kind")})
    out.update(pct_spent=float(s["pct_spent"]), pct_invested=float(s["pct_invested"]), pct_left=float(s["pct_left"]),
               needs_a_tap=[{"id": _id(store, user, c), "amount": num(c.txn.amount), "party": c.txn.party,
                             "day": c.txn.day.isoformat()} for c in s["needs_a_tap"]],
               alerts=[{"category": a.category, "level": a.level, "text": a.text} for a in alerts],
               caps=num(caps))
    return out


def _id(store: Store, user: str, c) -> str:
    from store import txn_id
    return txn_id(user, c.txn)


def set_cap(store: Store, user: str, category: str, amount) -> dict:
    if category not in SPEND_CATS:
        return {"status": "error", "reason": "unknown category", "categories": SPEND_CATS}
    if amount is None:
        store.set_cap(user, category, None)
        return {"status": "removed"}
    try:
        a = Decimal(str(amount))
    except InvalidOperation:
        return {"status": "error", "reason": "amount is not a number"}
    if a <= 0:
        return {"status": "error", "reason": "cap must be more than zero"}
    store.set_cap(user, category, a)
    return {"status": "saved", "category": category, "cap": num(a)}


def tax_view(inputs: dict, year: str = "2026-27") -> dict:
    if year not in taxmod.RULES:
        return {"status": "error", "reason": "unknown tax year", "years": list(taxmod.RULES)}
    allowed = set(taxmod.TaxInputs.__dataclass_fields__)
    clean = {k: v for k, v in inputs.items() if k in allowed}
    if "gross_salary" not in clean:
        return {"status": "error", "reason": "yearly salary is needed"}
    ti = taxmod.TaxInputs(**clean)
    return {"status": "ok", **taxmod.compare(ti, year), "room_left": taxmod.room_left(ti)}


def news_check(outlets: list[str], international: bool = False) -> dict:
    g = news_gate.evaluate(outlets, international)
    return {"ok": g.ok, "indian": g.indian, "international": g.international, "reason": g.reason}
