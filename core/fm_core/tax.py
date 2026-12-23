"""Old regime vs new regime, from the person's own numbers.

Rules are kept in one table per tax year so a new Budget means adding a row,
not changing code. `verified=False` marks a year whose figures still need to be
checked against the Income Tax Department's published rules before launch.
Not covered yet (the app must say so): HRA, LTA, employer NPS under 80CCD(2),
capital gains, surcharge on incomes above Rs 50 lakh, senior-citizen slabs.
"""
from __future__ import annotations
from dataclasses import dataclass
from decimal import Decimal, ROUND_HALF_UP

INF = None  # open-ended top slab

NEW_2526 = [(400000, "0"), (800000, "0.05"), (1200000, "0.10"), (1600000, "0.15"),
            (2000000, "0.20"), (2400000, "0.25"), (INF, "0.30")]
OLD = [(250000, "0"), (500000, "0.05"), (1000000, "0.20"), (INF, "0.30")]

RULES = {
    "2026-27": dict(new=NEW_2526, new_rebate_limit=1200000, new_rebate_max=60000, new_std=75000,
                    law="Income-tax Act 2025 (from 1 April 2026)", verified=True,
                    sections={"80C": "Section 123", "80D": "Section 126", "80CCD": "Section 124", "New regime": "Section 202"}),
    "2025-26": dict(new=NEW_2526, new_rebate_limit=1200000, new_rebate_max=60000, new_std=75000,
                    law="Income-tax Act 1961", verified=True,
                    sections={"80C": "Section 80C", "80D": "Section 80D", "80CCD": "Section 80CCD", "New regime": "Section 115BAC"}),
    "2024-25": dict(new=[(300000, "0"), (700000, "0.05"), (1000000, "0.10"), (1200000, "0.15"), (1500000, "0.20"), (INF, "0.30")],
                    new_rebate_limit=700000, new_rebate_max=25000, new_std=75000,
                    law="Income-tax Act 1961", verified=False,
                    sections={"80C": "Section 80C", "80D": "Section 80D", "80CCD": "Section 80CCD", "New regime": "Section 115BAC"}),
}
OLD_STD = 50000
LIMIT_80C = 150000
LIMIT_80D_SELF = 25000
LIMIT_80D_PARENTS = 25000
LIMIT_80D_PARENTS_SENIOR = 50000
LIMIT_80CCD1B = 50000
LIMIT_HOME_LOAN_INTEREST = 200000
CESS = Decimal("1.04")


def _rupees(x: Decimal) -> int:
    return int(x.quantize(Decimal(1), rounding=ROUND_HALF_UP))


def slab_tax(taxable: int, slabs) -> Decimal:
    tax, prev = Decimal(0), 0
    for upper, rate in slabs:
        if taxable > prev:
            top = taxable if upper is None else min(taxable, upper)
            tax += (top - prev) * Decimal(rate)
        if upper is None or taxable <= upper:
            break
        prev = upper
    return tax


def new_regime_tax(taxable: int, year: str = "2026-27") -> int:
    """Tax with 4% cess. Rebate makes tax nil up to the limit; just above it, tax is
    capped at the income above the limit (marginal relief)."""
    r = RULES[year]
    tax = slab_tax(taxable, r["new"])
    if taxable <= r["new_rebate_limit"]:
        tax = max(Decimal(0), tax - r["new_rebate_max"])
    else:
        tax = min(tax, Decimal(taxable - r["new_rebate_limit"]))
    return _rupees(tax * CESS)


def old_regime_tax(taxable: int) -> int:
    tax = slab_tax(taxable, OLD)
    if taxable <= 500000:
        tax = max(Decimal(0), tax - 12500)
    return _rupees(tax * CESS)


@dataclass
class TaxInputs:
    gross_salary: int                 # a year
    epf_employee: int = 0             # a year
    ppf: int = 0
    other_80c: int = 0                # ELSS, tuition fees, etc.
    term_premium: int = 0             # life insurance premiums count under 80C
    health_self: int = 0              # 80D: you, spouse, children
    health_parents: int = 0           # 80D: parents
    parents_senior: bool = False
    nps_self: int = 0                 # 80CCD(1B), on top of 80C
    home_loan_interest: int = 0


def old_deductions(i: TaxInputs) -> dict:
    c80 = min(LIMIT_80C, i.epf_employee + i.ppf + i.other_80c + i.term_premium)
    d80 = min(i.health_self, LIMIT_80D_SELF) + min(
        i.health_parents, LIMIT_80D_PARENTS_SENIOR if i.parents_senior else LIMIT_80D_PARENTS)
    n1b = min(i.nps_self, LIMIT_80CCD1B)
    hli = min(i.home_loan_interest, LIMIT_HOME_LOAN_INTEREST)
    return {"standard": OLD_STD, "80C": c80, "80D": d80, "80CCD(1B)": n1b, "home_loan_interest": hli,
            "total": OLD_STD + c80 + d80 + n1b + hli}


def compare(i: TaxInputs, year: str = "2026-27") -> dict:
    r = RULES[year]
    ded = old_deductions(i)
    old_taxable = max(0, i.gross_salary - ded["total"])
    new_taxable = max(0, i.gross_salary - r["new_std"])
    old_t, new_t = old_regime_tax(old_taxable), new_regime_tax(new_taxable, year)
    # Smallest deductions (on top of the standard deduction) at which the old regime costs no more than the new.
    lo, hi = 0, i.gross_salary
    for _ in range(50):
        mid = (lo + hi) // 2
        if old_regime_tax(max(0, i.gross_salary - OLD_STD - mid)) <= new_t:
            hi = mid
        else:
            lo = mid + 1
    need = -(-lo // 100) * 100   # rounded UP to the next hundred, so the figure is never too low
    return {
        "year": year, "verified": r["verified"], "law": r["law"],
        "old": {"taxable": old_taxable, "tax": old_t, "deductions": ded},
        "new": {"taxable": new_taxable, "tax": new_t, "standard": r["new_std"]},
        "lower": "new" if new_t <= old_t else "old",
        "saving": abs(old_t - new_t),
        "old_needs_deductions_of": need,
    }


def room_left(i: TaxInputs) -> list[dict]:
    """How much of each limit is unused, and how much old-regime tax using it would save."""
    ded = old_deductions(i)
    taxable = max(0, i.gross_salary - ded["total"])
    base = old_regime_tax(taxable)
    senior_cap = LIMIT_80D_PARENTS_SENIOR if i.parents_senior else LIMIT_80D_PARENTS
    rooms = [
        ("80C", LIMIT_80C - ded["80C"]),
        ("80D", (LIMIT_80D_SELF - min(i.health_self, LIMIT_80D_SELF)) +
                (senior_cap - min(i.health_parents, senior_cap))),
        ("80CCD(1B)", LIMIT_80CCD1B - ded["80CCD(1B)"]),
    ]
    out = []
    for name, room in rooms:
        saves = base - old_regime_tax(max(0, taxable - room)) if room > 0 else 0
        out.append({"section": name, "room": room, "old_regime_tax_saved": saves})
    return out
