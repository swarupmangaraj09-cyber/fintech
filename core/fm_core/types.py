from __future__ import annotations
from dataclasses import dataclass
from datetime import date
from decimal import Decimal


@dataclass(frozen=True)
class Txn:
    """One money movement read from a bank or card message."""
    day: date
    amount: Decimal          # always positive, in rupees
    direction: str           # "debit" (money out) or "credit" (money in)
    source: str              # "bank" or "card"
    party: str               # who it went to or came from, as written in the message
    account: str | None      # last digits only, e.g. "1234"
    raw: str                 # the original message


@dataclass(frozen=True)
class Classified:
    txn: Txn
    kind: str                # income | spent | invested | transfer | refund | unsorted
    category: str | None     # spent: loans, food, shop, bills, transport, health, other
                             # invested: sip, ppf, nps, other_inv
    why: str                 # plain reason, so the app can show "counted as food because: swiggy"
