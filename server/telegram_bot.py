"""A Telegram front door to the same functions the app will use.

How it works: Telegram sends us each message as a small JSON note. We answer by
calling Telegram's send-message address. Telegram only carries the chat; the
rules and the person's data live with us, not with Telegram.

What it cannot do: read SMS (a bot only sees what the person forwards or types),
or show the app's charts. Bot chats are not end-to-end encrypted.
`handle_update` takes `send` as a plain function so it can be tested with no internet.
"""
from __future__ import annotations
import json
import re
import urllib.request
from datetime import date
from store import Store
import handlers as h
from fm_core.tax import RULES

HELP = (
    "Hi. I keep track of money in, money out and money invested.\n\n"
    "Forward or paste a bank or card SMS and I will add it.\n"
    "/month  this month: income, spent, invested, left\n"
    "/cap food 15000  set a monthly limit (/cap food off to remove)\n"
    "/tax salary=1440000 80c=130000 80d=24500 80dp=31800 nps=30000 home=200000\n"
    "old or new regime (80d is you and family, 80dp is parents)\n\n"
    "I only explain. I never say what to buy or sell."
)


def inr(x) -> str:
    n = int(round(float(x)))
    s = str(abs(n))
    if len(s) > 3:
        head, tail = s[:-3], s[-3:]
        parts = []
        while len(head) > 2:
            parts.insert(0, head[-2:]); head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts + [tail])
    return ("-" if n < 0 else "") + "₹" + s


def _month_text(v: dict) -> str:
    lines = [f"Income {inr(v['income'])}", f"Spent {inr(v['spent'])} ({v['pct_spent']}%)",
             f"Invested {inr(v['invested'])} ({v['pct_invested']}%)"]
    lines.append(f"Over by {inr(-v['left'])}" if v["overspent"] else f"Left {inr(v['left'])} ({v['pct_left']}%)")
    if v["spent_by_category"]:
        lines.append("")
        lines += [f"{k}: {inr(a)}" for k, a in sorted(v["spent_by_category"].items(), key=lambda kv: -kv[1])]
    for a in v["alerts"]:
        lines.append(f"\n{a['category']}: {a['text']}")
    for t in v["needs_a_tap"]:
        lines.append(f"\nMoney in {inr(t['amount'])} from {t['party'] or 'someone'} on {t['day']}. "
                     f"Is it income? /income {t['id']}  or  /skip {t['id']}")
    return "\n".join(lines)


def _tax_text(args: str) -> str:
    kv = dict(re.findall(r"(\w+)=(\d+)", args))
    if "salary" not in kv:
        return "Tell me your yearly salary, for example: /tax salary=1440000 80c=130000 80d=24500 80dp=31800 nps=30000 home=200000"
    inputs = {"gross_salary": int(kv["salary"]), "other_80c": int(kv.get("80c", 0)),
              "health_self": int(kv.get("80d", 0)), "health_parents": int(kv.get("80dp", 0)), "nps_self": int(kv.get("nps", 0)),
              "home_loan_interest": int(kv.get("home", 0))}
    r = h.tax_view(inputs)
    if r["status"] != "ok":
        return r["reason"]
    d = r["old"]["deductions"]
    note = "" if r["verified"] else "\n(These year's rules are not checked yet.)"
    return (f"Tax year {r['year']}\nNew regime: {inr(r['new']['tax'])}\nOld regime: {inr(r['old']['tax'])}\n"
            f"{'New' if r['lower'] == 'new' else 'Old'} regime costs {inr(r['saving'])} less.\n"
            f"The old regime would need about {inr(r['old_needs_deductions_of'])} of deductions to win.\n"
            f"Counted in old regime: 80C {inr(d['80C'])}, 80D {inr(d['80D'])}, NPS {inr(d['80CCD(1B)'])}, home loan interest {inr(d['home_loan_interest'])}.\n"
            f"HRA and employer NPS are not included yet.{note}")


def handle_update(store: Store, update: dict, send, today: date | None = None) -> None:
    msg = update.get("message") or {}
    text = (msg.get("text") or "").strip()
    if not text or "from" not in msg:
        return
    user, chat = f"tg:{msg['from']['id']}", msg["chat"]["id"]
    today = today or date.today()
    cmd, _, rest = text.partition(" ")
    cmd = cmd.split("@")[0].lower()
    if cmd in ("/start", "/help"):
        send(chat, HELP)
    elif cmd == "/month":
        send(chat, _month_text(h.month_view(store, user, today.year, today.month)))
    elif cmd == "/cap":
        parts = rest.split()
        if len(parts) != 2:
            send(chat, "Use it like this: /cap food 15000   or   /cap food off")
            return
        r = h.set_cap(store, user, parts[0].lower(), None if parts[1].lower() == "off" else parts[1].replace(",", ""))
        send(chat, {"saved": f"Cap for {parts[0].lower()} is {inr(r.get('cap', 0))} a month. I will tell you at 80% and when you pass it.",
                    "removed": "Cap removed."}.get(r["status"], f"I could not do that: {r.get('reason')}. Categories: {', '.join(r.get('categories', []))}"))
    elif cmd == "/tax":
        send(chat, _tax_text(rest))
    elif cmd in ("/income", "/skip"):
        r = h.resolve(store, user, rest.strip(), "income" if cmd == "/income" else "transfer")
        send(chat, "Done." if r["status"] == "updated" else "I could not find that one.")
    elif text.startswith("/"):
        send(chat, HELP)
    else:
        r = h.ingest_sms(store, user, text, today)
        if r["status"] == "added":
            what = r["category"] or r["kind"]
            send(chat, f"Added {inr(r['amount'])} as {what} ({r['why']}).")
        elif r["status"] == "duplicate":
            send(chat, "I already have that one.")
        else:
            send(chat, "That does not look like a money message, so I left it out.")


def telegram_sender(token: str):
    """The real `send`: calls Telegram. Needs internet and a bot token from @BotFather."""
    def send(chat_id, text):
        body = json.dumps({"chat_id": chat_id, "text": text}).encode()
        req = urllib.request.Request(f"https://api.telegram.org/bot{token}/sendMessage", body,
                                     {"Content-Type": "application/json"})
        urllib.request.urlopen(req, timeout=10).read()
    return send
