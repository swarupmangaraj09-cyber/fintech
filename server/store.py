"""Where each person's transactions, caps and answers are kept.

SQLite for now (one file, no setup, fully testable). The same methods will sit
on PostgreSQL when the app goes live; nothing outside this file knows which.
Every row carries the user id, and every query filters by it, so one person can
never see another's money.
"""
from __future__ import annotations
import hashlib
import sqlite3
from datetime import date
from decimal import Decimal
from fm_core.types import Txn, Classified


def txn_id(user: str, t: Txn) -> str:
    return hashlib.sha1(f"{user}|{t.day}|{t.amount}|{t.direction}|{t.party}|{t.raw}".encode()).hexdigest()[:10]


class Store:
    def __init__(self, path: str = ":memory:"):
        self.db = sqlite3.connect(path)
        self.db.row_factory = sqlite3.Row
        self.db.executescript("""
            CREATE TABLE IF NOT EXISTS txn(
              id TEXT, user TEXT, day TEXT, amount TEXT, direction TEXT, source TEXT,
              party TEXT, account TEXT, raw TEXT, kind TEXT, category TEXT, why TEXT,
              PRIMARY KEY(user, id));
            CREATE TABLE IF NOT EXISTS cap(user TEXT, category TEXT, amount TEXT, PRIMARY KEY(user, category));
        """)

    def add(self, user: str, c: Classified) -> tuple[str, bool]:
        """Returns (id, added). Adding the same message twice does nothing."""
        t, i = c.txn, txn_id(user, c.txn)
        cur = self.db.execute(
            "INSERT OR IGNORE INTO txn VALUES(?,?,?,?,?,?,?,?,?,?,?,?)",
            (i, user, t.day.isoformat(), str(t.amount), t.direction, t.source, t.party,
             t.account, t.raw, c.kind, c.category, c.why))
        self.db.commit()
        return i, cur.rowcount == 1

    def month(self, user: str, year: int, month: int) -> list[Classified]:
        rows = self.db.execute("SELECT * FROM txn WHERE user=? AND day LIKE ? ORDER BY day",
                               (user, f"{year:04d}-{month:02d}-%")).fetchall()
        return [self._row(r) for r in rows]

    def get(self, user: str, i: str) -> Classified | None:
        r = self.db.execute("SELECT * FROM txn WHERE user=? AND id=?", (user, i)).fetchone()
        return self._row(r) if r else None

    def override(self, user: str, i: str, kind: str, category: str | None, why: str) -> bool:
        cur = self.db.execute("UPDATE txn SET kind=?, category=?, why=? WHERE user=? AND id=?",
                              (kind, category, why, user, i))
        self.db.commit()
        return cur.rowcount == 1

    def caps(self, user: str) -> dict[str, Decimal]:
        return {r["category"]: Decimal(r["amount"]) for r in
                self.db.execute("SELECT category, amount FROM cap WHERE user=?", (user,))}

    def set_cap(self, user: str, category: str, amount: Decimal | None) -> None:
        if amount is None:
            self.db.execute("DELETE FROM cap WHERE user=? AND category=?", (user, category))
        else:
            self.db.execute("INSERT OR REPLACE INTO cap VALUES(?,?,?)", (user, category, str(amount)))
        self.db.commit()

    @staticmethod
    def _row(r) -> Classified:
        t = Txn(day=date.fromisoformat(r["day"]), amount=Decimal(r["amount"]), direction=r["direction"],
                source=r["source"], party=r["party"], account=r["account"], raw=r["raw"])
        return Classified(t, r["kind"], r["category"], r["why"])
