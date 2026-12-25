"""Read Indian bank and card alert messages into transactions.

Only money-moving messages are read. OTPs, offers, reminders and bills that are
not yet paid return None, so they never count as spending.
These patterns follow the common wording of Indian bank alerts; each bank
phrases things a little differently, so new samples are added to the tests
first, then to the patterns.
"""
from __future__ import annotations
import re
from datetime import date
from decimal import Decimal
from .types import Txn

_MONTHS = {m: i for i, m in enumerate(
    ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"], 1)}

_SKIP = re.compile(
    r"\botp\b|one.time password|will be debited|will be credited|is due|due on|due date|"
    r"minimum amount due|total amount due|pre-?approved|congratulations|offer|"
    r"request (?:received|for)|mandate|failed|declined|unsuccessful|not successful", re.I)
_AMOUNT = re.compile(r"(?:rs\.?|inr|₹)\s*(\d[\d,]*(?:\.\d{1,2})?)", re.I)
_MAX_RUPEE_DIGITS = 12   # a bank alert is never for a trillion rupees; also keeps the phone version in safe integer range
_OUT = re.compile(r"\b(debited|spent|withdrawn|paid|purchase of|sent)\b", re.I)
_IN = re.compile(r"\b(credited|received|deposited)\b", re.I)
_ACCT = re.compile(r"(?:a/c|acct|account|card)\s*(?:no\.?)?\s*[x\*]*\s*([x\*]*\d{3,4})", re.I)
_PARTY = [
    re.compile(r"\bat\s+([A-Za-z0-9][\w &.\-*@]{1,40}?)(?=\s+on\b|\.|,|\s+via\b|\s+ref\b|$)", re.I),
    re.compile(r"\b(?:trf to|transfer to|paid to|to)\s+([A-Za-z0-9][\w &.\-*@]{1,40}?)(?=\.|,|\s+ref\b|\s+upi\b|\s+on\b|$)", re.I),
    re.compile(r"\b(?:from|by)\s+([A-Za-z0-9][\w &.\-*@]{1,40}?)(?=\.|,|\s+ref\b|\s+upi\b|\s+on\b|\s+info\b|$)", re.I),
    re.compile(r"\binfo[:\-]\s*([A-Za-z0-9][\w &.\-*/@]{1,40}?)(?=\.|,|$)", re.I),
]


def _parse_date(text: str, fallback: date | None) -> date | None:
    m = re.search(r"\b(\d{1,2})[-/](\d{1,2})[-/](\d{2}|\d{4})\b", text)
    if m:
        d, mo, y = int(m[1]), int(m[2]), int(m[3])
    else:
        m = re.search(r"\b(\d{1,2})[-\s]?([A-Za-z]{3})[a-z]*[-\s]?(\d{2}|\d{4})\b", text)
        if not m or m[2].lower() not in _MONTHS:
            return fallback
        d, mo, y = int(m[1]), _MONTHS[m[2].lower()], int(m[3])
    if y < 100:
        y += 2000
    try:
        return date(y, mo, d)
    except ValueError:
        return fallback


def parse_sms(text: str, received: date | None = None) -> Txn | None:
    """Return a Txn, or None if the message is not a completed money movement.

    `received` is the day the phone got the message, used when the text has no date.
    """
    t = " ".join(text.split())
    if _SKIP.search(t):
        return None
    amt = _AMOUNT.search(t)
    if not amt:
        return None
    if len(amt[1].replace(",", "").split(".")[0]) > _MAX_RUPEE_DIGITS:
        return None
    out, inn = _OUT.search(t), _IN.search(t)
    if bool(out) == bool(inn):
        # Neither word, or both ("debited ... credited to beneficiary"): treat the first as the user's side.
        if not out:
            return None
        direction = "debit" if out.start() < inn.start() else "credit"
    else:
        direction = "debit" if out else "credit"
    day = _parse_date(t, received)
    if day is None:
        return None
    acct = _ACCT.search(t)
    party = ""
    for rx in _PARTY:
        m = rx.search(t[amt.end():])
        if m:
            party = m[1].strip(" .")
            break
    source = "card" if re.search(r"\bcard\b", t, re.I) else "bank"
    return Txn(day=day, amount=Decimal(amt[1].replace(",", "")), direction=direction,
               source=source, party=party,
               account=(acct[1].lstrip("xX*") if acct else None), raw=text)
