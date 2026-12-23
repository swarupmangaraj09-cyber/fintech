from datetime import date
from decimal import Decimal
from fm_core.sms import parse_sms

D = date(2026, 12, 21)

def test_bank_debit_upi():
    t = parse_sms("Rs 1,250.00 debited from a/c XX1234 on 21-12-26 to SWIGGY. UPI Ref 998877. Avl Bal Rs 50,000", D)
    assert t.amount == Decimal("1250.00") and t.direction == "debit" and t.source == "bank"
    assert t.day == date(2026, 12, 21) and t.party == "SWIGGY" and t.account == "1234"

def test_salary_credit():
    t = parse_sms("INR 1,20,000.00 credited to a/c XX1234 on 01-12-2026 by ACME SALARY. Avl Bal INR 1,50,000", D)
    assert t.direction == "credit" and t.amount == Decimal("120000.00") and t.day == date(2026, 12, 1)

def test_card_spend():
    t = parse_sms("Rs 640.00 spent on HDFC Bank Card XX9876 at ZOMATO on 14-12-2026.", D)
    assert t.source == "card" and t.party == "ZOMATO" and t.direction == "debit" and t.account == "9876"

def test_month_name_date():
    t = parse_sms("Rs.2150 debited from A/c XXXX1234 on 19Dec26 trf to BIGBASKET. Ref 123", D)
    assert t.day == date(2026, 12, 19) and t.party == "BIGBASKET"

def test_no_date_uses_received_day():
    t = parse_sms("Rs 99 debited from a/c XX1234 to NETFLIX", D)
    assert t.day == D

def test_ignores_otp_offers_and_unpaid_bills():
    for s in ["123456 is your OTP for Rs 5,000 payment. Do not share.",
              "Pre-approved loan of Rs 5,00,000 for you! Offer ends soon.",
              "Your credit card bill of Rs 18,250 is due on 28-12-2026. Minimum amount due Rs 912.",
              "Rs 10,000 will be debited from your a/c on 05-01-2027 towards SIP.",
              "Your payment of Rs 500 has failed. Amount not debited."]:
        assert parse_sms(s, D) is None

def test_no_amount_returns_none():
    assert parse_sms("Your a/c XX1234 statement is ready.", D) is None
