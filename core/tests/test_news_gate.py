from fm_core.news_gate import evaluate

FIVE = ["The Hindu", "Mint", "Business Standard", "The Economic Times", "Financial Express"]

def test_five_indian_outlets_pass_a_domestic_event():
    g = evaluate(FIVE)
    assert g.ok and g.indian == 5

def test_four_is_not_enough():
    g = evaluate(FIVE[:4])
    assert not g.ok and "only 4" in g.reason

def test_same_outlet_many_stories_counts_once():
    assert not evaluate(["Mint"] * 10 + FIVE[:3]).ok

def test_unlisted_outlets_do_not_count():
    assert not evaluate(FIVE[:4] + ["Some Blog", "Random News Site"]).ok

def test_names_are_matched_loosely():
    g = evaluate(["the hindu", "LiveMint", "Business  Standard", "ET", "Financial Express"])
    assert g.ok

def test_international_event_needs_three_more():
    assert not evaluate(FIVE + ["Reuters", "Bloomberg"], international_event=True).ok
    assert evaluate(FIVE + ["Reuters", "Bloomberg", "BBC"], international_event=True).ok

def test_international_outlets_alone_never_enough():
    assert not evaluate(["Reuters", "Bloomberg", "BBC", "Financial Times"], international_event=True).ok
