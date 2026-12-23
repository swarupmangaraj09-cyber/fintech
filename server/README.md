# Server (step 2)

The back office behind the app. `handlers.py` holds what it can do as plain functions; a thin web layer calls them:

| File | What it is | Status |
|---|---|---|
| `handlers.py` | What the server can do: add an SMS, month view, caps and alerts, tax, news rule | Tested |
| `store.py` | Each person's data (SQLite now, PostgreSQL later), filtered by user on every query | Tested |
| `app_fastapi.py` | Web addresses for the Flutter app, a thin wrapper over `handlers.py` | Written, **not run** (FastAPI cannot be installed in the build workspace). Sign-in is a placeholder and must be replaced before any real data goes in. |

Run the tests: `cd server && python3 -m pytest` (it finds `../core` by itself).
