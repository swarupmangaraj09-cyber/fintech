# Sign-in, email access and SMS access

Checked against Google's published rules on 23 Dec 2026. Google changes these; re-read before submitting.

## The flow
1. **Sign in with phone number and a one-time code.** Identity only. Nothing about mail or SMS is requested here.
2. **A plain "what we read and why" screen**, straight after sign-in, with two separate switches, both optional:
   - *Bank and card emails* (Gmail). The person picks which Google account to connect. It is separate from how they signed in.
   - *Bank and card text messages* (Android only)
3. If someone says no to either, the app still works (other source, or a statement upload). Google Play requires this.

## Email (Gmail)
- Needs the `gmail.readonly` scope. Google classes it as **restricted**: it needs OAuth app verification.
- Google's rule: an app that **stores or transmits** restricted-scope data on servers must pass an annual third-party security assessment (CASA). That costs money and takes weeks.
- Google's own documents leave on-device-only apps unclear in places; confirm with Google during verification. So the plan is to **read and parse on the phone**, and send the server only derived rows (amount, date, merchant, category), never mail text.
- The scope cannot be narrowed to bank mail. Access is to the whole mailbox, so the screen must say so, the app must filter on the phone by known bank senders, and nothing else is opened. Google's "limited use" rules apply: no ads, no selling, no people reading mail.
- Not requested: anything that sends, changes or deletes mail.

## SMS (Android only; iPhone cannot read SMS)
- Google Play restricts `READ_SMS` and `RECEIVE_SMS`. It lists an exception, **"SMS-based money management"** (apps that track and manage budget), subject to Play review and a declaration in Play Console.
- The exception applies only when SMS is core to the app and there is no alternative way to do it.
- Budgeting apps must not take non-financial SMS off the phone. So: parse on the phone, keep only financial messages' derived rows, never upload message text.
- Google has announced a revised SMS policy effective 27 Jan 2027. Read it before the first submission.

## What this means for the build
- The reading rules (`core/fm_core/sms.py`, `categorise.py`) must run **on the phone**, so they will be ported from Python to Dart (the Flutter language), with the same test cases shared as data so both versions are held to the same answers.
- The server keeps: sign-in checks, derived rows, caps, news, tax. It never receives mail or SMS text.
- Gmail messages need their own parser (bank statements and alerts in email differ from SMS). Not started.

## Needed from the owner
- Google Cloud project for sign-in and the Gmail consent screen (owned by a company or by you; app name, privacy policy page, support email, authorised domain).
- A public privacy policy page that says exactly what is read, kept and never kept.
- Play Console account for the SMS declaration.
