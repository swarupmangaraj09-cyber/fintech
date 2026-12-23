"""Decide whether a transaction is income, spending or investing, and which category.

Rules, in order (first match wins):
  1. Paying a credit card bill is a transfer: the spending was already counted
     when the card was used, so counting the bill again would double it.
  2. Money moving into investments is "invested", never "spent".
  3. Loan EMIs are spending, in their own category.
  4. Everything else is matched on plain keywords. Unmatched debits go to "other".
  5. Credits count as income only when they clearly are (salary, interest,
     dividend, rent). Refunds are kept apart. Anything else is "unsorted" and
     the app asks the person once, with a single tap.
"""
from __future__ import annotations
import re
from .types import Txn, Classified

_CARD_BILL = re.compile(r"credit card (?:bill|payment)|cc (?:bill|payment)|card bill|card payment|payment received.*card|billdesk.*card", re.I)
_SELF = re.compile(r"\bself\b|own account|to own|own a/c", re.I)
_INVEST = [
    ("ppf", re.compile(r"\bppf\b|public provident", re.I)),
    ("nps", re.compile(r"\bnps\b|national pension|protean|kfintech nps", re.I)),
    ("sip", re.compile(r"\bsip\b|mutual fund|\bmf\b|zerodha coin|groww|kuvera|indian clearing corp|icclt|bse star|nse clearing|smallcase", re.I)),
]
_LOAN = re.compile(r"\bemi\b|loan|\bnach\b.*(?:housing|finance|bajaj)|housing finance|home loan|personal loan|car loan", re.I)
_SPEND = [
    ("food", re.compile(r"swiggy|zomato|bigbasket|blinkit|zepto|dmart|grocer|supermarket|restaurant|cafe|kitchen|bakery|food|mess\b|dominos|mcdonald|starbucks", re.I)),
    ("transport", re.compile(r"uber|\bola\b|rapido|irctc|petrol|fuel|bpcl|hpcl|indian oil|iocl|fastag|metro|redbus|parking|toll", re.I)),
    ("shop", re.compile(r"amazon|flipkart|myntra|ajio|nykaa|meesho|decathlon|lifestyle|reliance retail|croma|shopping", re.I)),
    ("health", re.compile(r"pharmacy|medplus|apollo|1mg|pharmeasy|hospital|clinic|diagnostic|lab\b|doctor|dental|netmeds", re.I)),
    ("bills", re.compile(r"electric|bescom|msedcl|tneb|water|\bgas\b|piped|airtel|\bjio\b|vodafone|\bvi\b|bsnl|broadband|fiber|dth|tata play|recharge|insurance|premium|lic\b|society|maintenance|netflix|spotify|prime video|hotstar", re.I)),
]
_INCOME = re.compile(r"salary|\bsal\b|payroll|interest|dividend|\brent\b|stipend|pension|bonus", re.I)
_REFUND = re.compile(r"refund|reversal|reversed|cashback|chargeback", re.I)


def classify(t: Txn) -> Classified:
    text = f"{t.party} {t.raw}"
    if t.direction == "credit":
        if _REFUND.search(text):
            return Classified(t, "refund", None, "looks like a refund or cashback")
        if _INCOME.search(text):
            return Classified(t, "income", None, "looks like salary, interest or similar")
        if _CARD_BILL.search(text):
            return Classified(t, "transfer", None, "card bill payment received")
        return Classified(t, "unsorted", None, "money in, not clearly income: ask the person")
    if _CARD_BILL.search(text):
        return Classified(t, "transfer", None, "credit card bill: spending already counted when the card was used")
    if _SELF.search(t.party) or _SELF.search(t.raw):
        return Classified(t, "transfer", None, "moved between your own accounts")
    for sub, rx in _INVEST:
        if rx.search(text):
            return Classified(t, "invested", sub, f"matched investing word: {rx.search(text)[0].lower()}")
    if _LOAN.search(text):
        return Classified(t, "spent", "loans", "loan EMI")
    for cat, rx in _SPEND:
        m = rx.search(text)
        if m:
            return Classified(t, "spent", cat, f"matched {m[0].lower()}")
    return Classified(t, "spent", "other", "no match, counted as other")
