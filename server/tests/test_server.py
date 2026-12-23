from datetime import date
from store import Store
import handlers as h

D = date(2026, 12, 21)
SAL = "INR 1,20,000.00 credited to a/c XX1234 on 01-12-2026 by ACME SALARY."
EMI = "Rs 32,500 debited from a/c XX1234 on 05-12-26 towards HOME LOAN EMI."
SIP = "Rs 10,000 debited from a/c XX1234 on 05-12-26 to ZERODHA COIN SIP."
FOOD = "Rs 3,590 spent on HDFC Bank Card XX9876 at RESTAURANT on 02-12-2026."
BILL = "Rs 18,250 debited from a/c XX1234 on 28-12-26 towards CREDIT CARD BILL."

def filled():
    s = Store()
    for m in (SAL, EMI, SIP, FOOD, BILL):
        h.ingest_sms(s, "u1", m, D)
    return s

def test_same_message_twice_is_added_once():
    s = Store()
    assert h.ingest_sms(s, "u1", SAL, D)["status"] == "added"
    assert h.ingest_sms(s, "u1", SAL, D)["status"] == "duplicate"

def test_junk_is_ignored():
    assert h.ingest_sms(Store(), "u1", "123456 is your OTP", D)["status"] == "ignored"

def test_month_view_numbers():
    v = h.month_view(filled(), "u1", 2026, 12)
    assert (v["income"], v["spent"], v["invested"], v["left"]) == (120000, 36090, 10000, 73910)
    assert v["spent_by_category"] == {"loans": 32500, "food": 3590}

def test_one_person_never_sees_another():
    s = filled()
    v = h.month_view(s, "someone-else", 2026, 12)
    assert v["income"] == 0 and v["spent"] == 0

def test_caps_flow_into_alerts():
    s = filled()
    assert h.set_cap(s, "u1", "food", 4000)["status"] == "saved"
    a = h.month_view(s, "u1", 2026, 12)["alerts"]
    assert a and a[0]["level"] == "near"          # 3,590 of 4,000 is 90%
    h.set_cap(s, "u1", "food", 3000)
    assert h.month_view(s, "u1", 2026, 12)["alerts"][0]["level"] == "over"
    assert h.set_cap(s, "u1", "food", None)["status"] == "removed"
    assert h.month_view(s, "u1", 2026, 12)["alerts"] == []

def test_bad_caps_are_refused():
    s = Store()
    assert h.set_cap(s, "u1", "nonsense", 100)["status"] == "error"
    assert h.set_cap(s, "u1", "food", -5)["status"] == "error"
    assert h.set_cap(s, "u1", "food", "abc")["status"] == "error"

def test_unsure_money_in_waits_for_a_tap_then_counts():
    s = Store()
    r = h.ingest_sms(s, "u1", "Rs 2,000 credited to a/c XX1234 on 03-12-26 by RAVI KUMAR.", D)
    assert r["kind"] == "unsorted"
    v = h.month_view(s, "u1", 2026, 12)
    assert v["income"] == 0 and len(v["needs_a_tap"]) == 1
    assert h.resolve(s, "u1", v["needs_a_tap"][0]["id"], "income")["status"] == "updated"
    assert h.month_view(s, "u1", 2026, 12)["income"] == 2000

def test_someone_else_cannot_resolve_my_item():
    s = Store()
    r = h.ingest_sms(s, "u1", "Rs 2,000 credited to a/c XX1234 on 03-12-26 by RAVI KUMAR.", D)
    assert h.resolve(s, "intruder", r["id"], "income")["status"] == "not_found"

def test_tax_matches_the_prototype():
    r = h.tax_view({"gross_salary": 1_440_000, "epf_employee": 86_400, "ppf": 30_000, "term_premium": 14_200,
                    "health_self": 24_500, "health_parents": 31_800, "nps_self": 30_000, "home_loan_interest": 204_000})
    assert r["new"]["tax"] == 88_140 and r["old"]["tax"] == 112_819
    assert h.tax_view({})["status"] == "error"
    assert h.tax_view({"gross_salary": 1}, "1999-00")["status"] == "error"

def test_news_check():
    five = ["The Hindu", "Mint", "Business Standard", "The Economic Times", "Financial Express"]
    assert h.news_check(five)["ok"] and not h.news_check(five[:4])["ok"]
