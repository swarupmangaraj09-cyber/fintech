"""One month in three numbers: income, spent, invested, and what is left."""
from __future__ import annotations
from collections import defaultdict
from decimal import Decimal, ROUND_HALF_UP
from .types import Classified

SPEND_CATS = ["loans", "food", "shop", "bills", "transport", "other", "health"]


def _pct(part: Decimal, whole: Decimal) -> Decimal:
    if whole <= 0:
        return Decimal("0.0")
    return (part / whole * 100).quantize(Decimal("0.1"), rounding=ROUND_HALF_UP)


def month_summary(items: list[Classified], year: int, month: int, income_override: Decimal | None = None) -> dict:
    """Totals for one calendar month.

    Percentages treat income as 100%. If spending and investing together exceed
    income, `left` is negative and `overspent` is True (never hidden).
    Transfers (card bill payments, own-account moves) and refunds are not counted
    as spending or income. Unsorted money-in is listed so the app can ask.
    """
    inc = Decimal(0)
    spent_by = defaultdict(Decimal)
    inv_by = defaultdict(Decimal)
    unsorted = []
    for c in items:
        d = c.txn.day
        if (d.year, d.month) != (year, month):
            continue
        if c.kind == "income":
            inc += c.txn.amount
        elif c.kind == "spent":
            spent_by[c.category] += c.txn.amount
        elif c.kind == "invested":
            inv_by[c.category] += c.txn.amount
        elif c.kind == "unsorted":
            unsorted.append(c)
    if income_override is not None:
        inc = income_override
    spent = sum(spent_by.values(), Decimal(0))
    invested = sum(inv_by.values(), Decimal(0))
    left = inc - spent - invested
    return {
        "income": inc, "spent": spent, "invested": invested, "left": left,
        "overspent": left < 0,
        "spent_by_category": {k: spent_by[k] for k in SPEND_CATS if k in spent_by},
        "invested_by_kind": dict(inv_by),
        "pct_spent": _pct(spent, inc), "pct_invested": _pct(invested, inc),
        "pct_left": _pct(left, inc) if left > 0 else Decimal("0.0"),
        "needs_a_tap": unsorted,
    }
