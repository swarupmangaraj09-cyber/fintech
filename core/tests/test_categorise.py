from datetime import date
from decimal import Decimal
from fm_core.sms import parse_sms
from fm_core.categorise import classify

D = date(2026, 12, 21)

def c(text):
    return classify(parse_sms(text, D))

def test_food_and_transport_and_health():
    assert c("Rs 640.00 spent on HDFC Bank Card XX9876 at ZOMATO on 14-12-2026.").category == "food"
    assert c("Rs 300 debited from a/c XX1 on 18-12-26 to UBER INDIA.").category == "transport"
    assert c("Rs 1,100 debited from a/c XX1 on 13-12-26 to APOLLO PHARMACY.").category == "health"

def test_emi_is_spent_in_loans():
    r = c("Rs 32,500 debited from a/c XX1 on 05-12-26 towards HOME LOAN EMI.")
    assert (r.kind, r.category) == ("spent", "loans")

def test_investing_is_not_spending():
    r = c("Rs 10,000 debited from a/c XX1 on 05-12-26 to ICCL ZERODHA COIN SIP.")
    assert (r.kind, r.category) == ("invested", "sip")
    assert c("Rs 2,500 debited from a/c XX1 on 06-12-26 for PPF deposit.").category == "ppf"
    assert c("Rs 2,500 debited from a/c XX1 on 06-12-26 to NPS Protean.").category == "nps"

def test_card_bill_payment_is_a_transfer_so_it_is_not_counted_twice():
    r = c("Rs 18,250 debited from a/c XX1 on 28-12-26 towards CREDIT CARD BILL payment.")
    assert r.kind == "transfer"

def test_unknown_debit_goes_to_other():
    assert c("Rs 1,500 debited from a/c XX1 on 15-12-26 to RAVI KUMAR.").category == "other"

def test_credits():
    assert c("INR 1,20,000 credited to a/c XX1 on 01-12-2026 by ACME SALARY.").kind == "income"
    assert c("Rs 500 credited to a/c XX1 on 02-12-26. Refund from AMAZON.").kind == "refund"
    assert c("Rs 2,000 credited to a/c XX1 on 03-12-26 by RAVI KUMAR.").kind == "unsorted"

def test_reason_is_explained():
    assert "zomato" in c("Rs 640 spent on Card XX9876 at ZOMATO on 14-12-2026.").why
