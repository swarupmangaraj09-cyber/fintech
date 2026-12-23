from datetime import date
from decimal import Decimal as D
from fm_core.sms import parse_sms
from fm_core.categorise import classify
from fm_core.summary import month_summary
from fm_core.caps import cap_alerts

MSGS = [
    "INR 1,20,000.00 credited to a/c XX1234 on 01-12-2026 by ACME SALARY.",
    "Rs 32,500 debited from a/c XX1234 on 05-12-26 towards HOME LOAN EMI.",
    "Rs 6,800 debited from a/c XX1234 on 05-12-26 towards PERSONAL LOAN EMI.",
    "Rs 10,000 debited from a/c XX1234 on 05-12-26 to ZERODHA COIN SIP.",
    "Rs 2,500 debited from a/c XX1234 on 06-12-26 for PPF deposit.",
    "Rs 2,500 debited from a/c XX1234 on 06-12-26 to NPS Protean.",
    "Rs 3,590 spent on HDFC Bank Card XX9876 at RESTAURANT on 02-12-2026.",
    "Rs 2,150 debited from a/c XX1234 on 19-12-26 to BIGBASKET.",
    "Rs 18,250 debited from a/c XX1234 on 28-12-26 towards CREDIT CARD BILL.",   # must not count
    "Rs 2,000 credited to a/c XX1234 on 03-12-26 by RAVI KUMAR.",                 # unsorted
    "Rs 500 debited from a/c XX1234 on 03-11-26 to SWIGGY.",                     # other month
]

def items():
    return [classify(parse_sms(m, date(2026, 12, 21))) for m in MSGS]

def test_month_summary():
    s = month_summary(items(), 2026, 12)
    assert s["income"] == D("120000.00")
    assert s["spent_by_category"]["loans"] == D("39300")
    assert s["spent_by_category"]["food"] == D("5740")      # restaurant + bigbasket
    assert s["spent"] == D("45040")                          # card bill payment is not counted again
    assert s["invested"] == D("15000")
    assert s["left"] == D("59960.00")
    assert str(s["pct_invested"]) == "12.5"
    assert len(s["needs_a_tap"]) == 1

def test_overspent_is_shown_not_hidden():
    s = month_summary(items(), 2026, 12, income_override=D("30000"))
    assert s["overspent"] and s["left"] < 0 and str(s["pct_left"]) == "0.0"

def test_percent_with_no_income_is_zero():
    assert str(month_summary([], 2026, 12)["pct_spent"]) == "0.0"

def test_cap_alerts_match_the_app():
    spent = {"transport": D(4200), "food": D(9800), "bills": D(5000)}
    caps = {"transport": D(5000), "food": D(15000), "bills": D(5000)}
    news = {"transport": ["Oil price swings may raise this."], "food": ["Oil price swings may raise this."]}
    a = cap_alerts(spent, caps, news)
    by = {(x.category, x.level) for x in a}
    assert ("transport", "near") in by          # 84% of 5,000
    assert ("bills", "over") in by              # 100%
    assert ("food", "near") not in by           # 65%
    assert ("food", "news") in by and ("transport", "news") in by

def test_no_cap_no_alert():
    assert cap_alerts({"food": D(99999)}, {}, {"food": ["x"]}) == []
