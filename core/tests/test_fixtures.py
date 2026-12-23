import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tools"))
import make_fixtures as mf


def test_fixture_file_is_up_to_date():
    """If this fails, a rule changed: run  python3 tools/make_fixtures.py  and commit the new file,
    then check that the phone (Dart) version still agrees."""
    with open(mf.OUT, encoding="utf-8") as f:
        on_disk = f.read()
    assert on_disk == mf.render(mf.build())


def test_fixtures_cover_the_important_cases():
    d = mf.build()
    kinds = {c["expect"]["kind"] for c in d["sms"] if c["expect"]}
    assert {"income", "spent", "invested", "transfer", "refund", "unsorted"} <= kinds
    assert any(c["expect"] is None for c in d["sms"])
    assert len(d["tax"]) >= 20 and len(d["news"]) >= 8
