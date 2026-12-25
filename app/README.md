# Flutter app (step 4)

`lib/core/` is the phone's copy of the rules from `core/` (Python), written in Dart with no screens,
so mail and SMS are read **on the phone** and only derived rows ever leave it (see `PERMISSIONS.md`).
Money is whole paise (an `int`), never a decimal.

`test/core_fixtures_test.dart` holds the Dart rules to the same answers as the Python rules, using
`fixtures/core_cases.json`. If a rule changes in Python, regenerate that file
(`python3 core/tools/make_fixtures.py`) and the Dart tests show whether the phone version agrees.

`lib/main.dart` is a first Home screen with sample figures (income, spent, invested in their three colours, and the big "left" number).

Not here yet: Android and iPhone folders (made by `flutter create . --platforms=android,ios` at build time), sign-in, SMS and Gmail reading, the other screens.

Run: `flutter pub get && flutter analyze && flutter test`
