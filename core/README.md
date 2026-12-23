# Finance Manager core (step 1: the money brain)

Plain Python, no outside packages. Tested with `python3 -m pytest`.

| File | What it does |
|---|---|
| `fm_core/sms.py` | Reads bank and card alert messages into transactions. Ignores OTPs, offers and unpaid bills. |
| `fm_core/categorise.py` | Income, spent or invested, and which category. Card-bill payments are transfers, so spending is never counted twice. |
| `fm_core/summary.py` | A month in income, spent, invested, left, and percent of income. |
| `fm_core/caps.py` | Alerts at 80% of a cap, when over, and when news may push a category up. |
| `fm_core/tax.py` | Old vs new regime for 2026-27, 2025-26 and 2024-25 (flagged unverified). |
| `fm_core/news_gate.py` | A note appears only if 5 listed Indian outlets reported it, plus 3 international for international events. |

The numbers match the clickable web version (new regime Rs 88,140 vs old Rs 1,12,819 for the sample person).

Not done yet, on purpose: reading real messages from a phone (Android only, needs Google Play approval),
statement import, news collection, the server, the Flutter screens.
Sample messages in `tests/` are written by hand in common bank wording; real banks differ, so each real
sample we collect becomes a new test before the patterns change.
Tax rules must be checked against the Income Tax Department's published pages before launch,
and again after each Budget.
