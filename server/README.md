# Server (step 2)

The back office behind the app. `handlers.py` holds what it can do as plain functions; two thin front doors call them:

| File | Front door | Status |
|---|---|---|
| `app_fastapi.py` | Web addresses for the Flutter app | Written, **not run** (FastAPI cannot be installed in the build workspace). Sign-in is a placeholder. |
| `telegram_bot.py` | A Telegram bot: forward an SMS, `/month`, `/cap`, `/tax` | Tested with no internet. Needs a bot token from @BotFather and a place to run to go live. |

`store.py` keeps each person's data (SQLite now, PostgreSQL later); every query is filtered by user.

Run the tests: `cd server && python3 -m pytest` (it finds `../core` by itself).

## Telegram, honestly
Telegram carries the chat. It does not run our code or keep our data, so something still has to run `handle_update`
(a small hosted function is enough, with no machine to manage). A bot cannot read SMS, only what the person forwards
or types, and bot chats are not end-to-end encrypted. Good for a quick pilot with friends; the app stays the real product.
