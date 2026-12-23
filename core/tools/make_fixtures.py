"""Writes fixtures/core_cases.json: question-and-answer pairs from the tested Python rules.

The phone app's Dart version of the rules is checked against this same file, so both
languages are held to the same answers. Run:  python3 tools/make_fixtures.py
A Python test fails if the file on disk is out of date.
"""
from __future__ import annotations
import json
import os
import sys
from datetime import date
from decimal import Decimal

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
from fm_core.sms import parse_sms            # noqa: E402
from fm_core.categorise import classify      # noqa: E402
from fm_core.summary import month_summary    # noqa: E402
from fm_core.caps import cap_alerts          # noqa: E402
from fm_core import tax as T                 # noqa: E402
from fm_core import news_gate                # noqa: E402

OUT = os.path.join(HERE, "..", "..", "fixtures", "core_cases.json")
RECEIVED = date(2026, 12, 21)


def paise(d: Decimal) -> int:
    return int(d * 100)


SMS = [
    # bank debits and credits
    "Rs 1,250.00 debited from a/c XX1234 on 21-12-26 to SWIGGY. UPI Ref 998877. Avl Bal Rs 50,000",
    "INR 1,20,000.00 credited to a/c XX1234 on 01-12-2026 by ACME SALARY. Avl Bal INR 1,50,000",
    "Rs 640.00 spent on HDFC Bank Card XX9876 at ZOMATO on 14-12-2026.",
    "Rs.2150 debited from A/c XXXX1234 on 19Dec26 trf to BIGBASKET. Ref 123",
    "Rs 99 debited from a/c XX1234 to NETFLIX",
    "Rs 1250.5 debited from a/c XX1234 on 03-12-26 to DMART",
    "₹ 799 debited from a/c XX1234 on 05/12/2026 to SPOTIFY",
    "Rs 300 debited from a/c XX1 on 18-12-26 to UBER INDIA.",
    "Rs 2,000 debited from a/c XX1 on 5-Jan-2026 to INDIAN OIL petrol pump.",
    "Rs 1,100 debited from a/c XX1 on 13 December 2026 to APOLLO PHARMACY.",
    "Rs 1,820 debited from a/c XX1 on 11-12-26 to BESCOM electricity.",
    "Rs 14,200 debited from a/c XX1 on 12-12-26 towards LIC premium.",
    "Rs 1,999.00 spent on SBI Card XX4321 at AMAZON on 10-12-2026",
    "Rs 250.50 sent to ravi@oksbi from a/c XX1 on 09-12-26",
    "Rs 1,500 debited from a/c XX1 on 15-12-26 to RAVI KUMAR.",
    # loans, investing, transfers
    "Rs 32,500 debited from a/c XX1 on 05-12-26 towards HOME LOAN EMI.",
    "Rs 6,800 debited from a/c XX1 on 05-12-26 towards PERSONAL LOAN EMI.",
    "Rs 4,100 debited from a/c XX1 on 05-12-26 NACH BAJAJ FINANCE.",
    "Rs 10,000 debited from a/c XX1 on 05-12-26 to ICCL ZERODHA COIN SIP.",
    "Rs 5,000 debited from a/c XX1 on 05-12-26 mutual fund purchase GROWW.",
    "Rs 2,500 debited from a/c XX1 on 06-12-26 for PPF deposit.",
    "Rs 2,500 debited from a/c XX1 on 06-12-26 to NPS Protean.",
    "Rs 18,250 debited from a/c XX1 on 28-12-26 towards CREDIT CARD BILL payment.",
    "Rs 10,000 debited from a/c XX1 on 05-12-26 trf to SELF.",
    # credits
    "INR 5,000 credited to a/c XX1 on 01-12-2026 interest for the quarter.",
    "Rs 500 credited to a/c XX1 on 02-12-26. Refund from AMAZON.",
    "Rs 2,000 credited to a/c XX1 on 03-12-26 by RAVI KUMAR.",
    "Rs 15,000 credited to a/c XX1 on 04-12-26 by TENANT rent for December.",
    "Rs 18,250 credited to card XX9876 on 04-12-26. Payment received on credit card.",
    # dates
    "Rs 100 debited from a/c XX1 on 31-02-2026 to SHOP",
    "Rs 100 debited from a/c XX1 on 12 Xyz 2026 to SHOP",
    "Rs 100 debited from a/c XX1 on 05 January 2026 to SHOP",
    "Rs 100 debited from a/c XX1 on 01-01-26 to SHOP",
    # both directions in one message: the first word wins
    "Rs 500 debited from your a/c XX1 on 02-12-26 and credited to merchant XYZ",
    # things that must be ignored
    "123456 is your OTP for Rs 5,000 payment. Do not share.",
    "Pre-approved loan of Rs 5,00,000 for you! Offer ends soon.",
    "Your credit card bill of Rs 18,250 is due on 28-12-2026. Minimum amount due Rs 912.",
    "Rs 10,000 will be debited from your a/c on 05-01-2027 towards SIP.",
    "Your payment of Rs 500 has failed. Amount not debited.",
    "Your a/c XX1234 statement is ready.",
    "Rs 500 transaction on a/c XX1",
    "Rs , debited from a/c XX1 on 01-01-26",
    "Rs 99999999999999999999 debited from a/c XX1 on 01-01-26",
    "Rs 500 debited from a/c XX1 on 01-01-26 at OFFERZONE",
    "",
]

MSGS = [
    "INR 1,20,000.00 credited to a/c XX1234 on 01-12-2026 by ACME SALARY.",
    "Rs 32,500 debited from a/c XX1234 on 05-12-26 towards HOME LOAN EMI.",
    "Rs 6,800 debited from a/c XX1234 on 05-12-26 towards PERSONAL LOAN EMI.",
    "Rs 10,000 debited from a/c XX1234 on 05-12-26 to ZERODHA COIN SIP.",
    "Rs 2,500 debited from a/c XX1234 on 06-12-26 for PPF deposit.",
    "Rs 2,500 debited from a/c XX1234 on 06-12-26 to NPS Protean.",
    "Rs 3,590 spent on HDFC Bank Card XX9876 at RESTAURANT on 02-12-2026.",
    "Rs 2,150 debited from a/c XX1234 on 19-12-26 to BIGBASKET.",
    "Rs 18,250 debited from a/c XX1234 on 28-12-26 towards CREDIT CARD BILL.",
    "Rs 2,000 credited to a/c XX1234 on 03-12-26 by RAVI KUMAR.",
    "Rs 500 debited from a/c XX1234 on 03-11-26 to SWIGGY.",
]


def sms_cases():
    out = []
    for text in SMS:
        t = parse_sms(text, RECEIVED)
        if t is None:
            exp = None
        else:
            c = classify(t)
            exp = {"day": t.day.isoformat(), "amountPaise": paise(t.amount), "direction": t.direction,
                   "source": t.source, "party": t.party, "account": t.account,
                   "kind": c.kind, "category": c.category, "why": c.why}
        out.append({"text": text, "received": RECEIVED.isoformat(), "expect": exp})
    return out


def summary_cases():
    def run(name, msgs, year, month, override=None):
        items = []
        for m in msgs:
            t = parse_sms(m, RECEIVED)
            if t:
                items.append(classify(t))
        s = month_summary(items, year, month, None if override is None else Decimal(override))
        return {"name": name, "messages": msgs, "received": RECEIVED.isoformat(), "year": year, "month": month,
                "incomeOverridePaise": None if override is None else paise(Decimal(override)),
                "expect": {"incomePaise": paise(s["income"]), "spentPaise": paise(s["spent"]),
                           "investedPaise": paise(s["invested"]), "leftPaise": paise(s["left"]),
                           "overspent": s["overspent"],
                           "spentByCategory": {k: paise(v) for k, v in s["spent_by_category"].items()},
                           "investedByKind": {k: paise(v) for k, v in s["invested_by_kind"].items()},
                           "pctSpent": str(s["pct_spent"]), "pctInvested": str(s["pct_invested"]),
                           "pctLeft": str(s["pct_left"]), "needsATap": len(s["needs_a_tap"])}}
    return [run("a normal month", MSGS, 2026, 12),
            run("spending is more than income", MSGS, 2026, 12, "30000"),
            run("the month before", MSGS, 2026, 11),
            run("empty month", [], 2026, 12),
            run("a month with no messages that match", MSGS, 2027, 1)]


def caps_cases():
    def run(spent, caps, news=None):
        a = cap_alerts({k: Decimal(v) for k, v in spent.items()}, {k: Decimal(v) for k, v in caps.items()}, news or {})
        return {"spentPaise": {k: v * 100 for k, v in spent.items()}, "capsPaise": {k: v * 100 for k, v in caps.items()},
                "news": news or {}, "expect": [{"category": x.category, "level": x.level} for x in a]}
    return [
        run({"transport": 4200, "food": 9800, "bills": 5000}, {"transport": 5000, "food": 15000, "bills": 5000},
            {"transport": ["Oil price swings may raise this."], "food": ["Oil price swings may raise this."]}),
        run({"food": 99999}, {}, {"food": ["x"]}),
        run({"food": 4000}, {"food": 5000}),     # exactly 80%
        run({"food": 3999}, {"food": 5000}),     # just under
        run({"food": 5000}, {"food": 5000}),     # exactly 100%
        run({"food": 100}, {"food": 0}),         # a cap of zero is ignored
        run({}, {"food": 5000}, {"food": ["A news reason."]}),
    ]


SAMPLE = dict(gross_salary=1_440_000, epf_employee=86_400, ppf=30_000, term_premium=14_200,
              health_self=24_500, health_parents=31_800, nps_self=30_000, home_loan_interest=204_000)


def tax_cases():
    inputs = [
        SAMPLE,
        dict(gross_salary=2_000_000, ppf=500_000, health_self=90_000, health_parents=90_000, parents_senior=True,
             nps_self=200_000, home_loan_interest=500_000),
        dict(gross_salary=600_000),
        dict(gross_salary=1_275_000, other_80c=150_000),
        dict(gross_salary=1_210_000 + 75_000),
        dict(gross_salary=0),
        dict(gross_salary=5_000_000, other_80c=150_000, nps_self=50_000),
    ]
    out = []
    for yr in T.RULES:
        for i in inputs:
            ti = T.TaxInputs(**i)
            r = T.compare(ti, yr)
            out.append({"inputs": i, "year": yr, "expect": {
                "verified": r["verified"], "law": r["law"], "lower": r["lower"], "saving": r["saving"],
                "oldNeedsDeductionsOf": r["old_needs_deductions_of"],
                "newTaxable": r["new"]["taxable"], "newTax": r["new"]["tax"],
                "oldTaxable": r["old"]["taxable"], "oldTax": r["old"]["tax"],
                "deductions": r["old"]["deductions"], "roomLeft": T.room_left(ti)}})
    return out


def regime_cases():
    new = []
    for yr in T.RULES:
        for x in (0, 300_000, 400_000, 700_000, 705_000, 800_000, 1_200_000, 1_210_000, 1_275_000, 1_600_000,
                  2_400_000, 5_000_000):
            new.append({"year": yr, "taxable": x, "tax": T.new_regime_tax(x, yr)})
    old = [{"taxable": x, "tax": T.old_regime_tax(x)} for x in (0, 250_000, 400_000, 500_000, 500_001, 1_000_000, 5_000_000)]
    return {"new": new, "old": old}


def news_cases():
    five = ["The Hindu", "Mint", "Business Standard", "The Economic Times", "Financial Express"]
    sets = [
        (five, False), (five[:4], False), (["Mint"] * 10 + five[:3], False), (five[:4] + ["Some Blog", "Random News Site"], False),
        (["the hindu", "LiveMint", "Business  Standard", "ET", "Financial Express"], False),
        (five + ["Reuters", "Bloomberg"], True), (five + ["Reuters", "Bloomberg", "BBC"], True),
        (["Reuters", "Bloomberg", "BBC", "Financial Times"], True), ([], False),
        (five + ["AP", "FT", "BBC News"], True),
    ]
    out = []
    for names, intl in sets:
        g = news_gate.evaluate(names, intl)
        out.append({"outlets": names, "international": intl,
                    "expect": {"ok": g.ok, "indian": g.indian, "international": g.international, "reason": g.reason}})
    return out


def build() -> dict:
    return {"about": "Generated by core/tools/make_fixtures.py from the tested Python rules. Do not edit by hand.",
            "sms": sms_cases(), "summary": summary_cases(), "caps": caps_cases(), "tax": tax_cases(),
            "regimes": regime_cases(), "news": news_cases()}


def render(d: dict) -> str:
    return json.dumps(d, ensure_ascii=False, indent=1, sort_keys=False) + "\n"


if __name__ == "__main__":
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(render(build()))
    print("wrote", os.path.normpath(OUT))
