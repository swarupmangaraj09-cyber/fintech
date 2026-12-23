from fm_core.tax import TaxInputs, compare, new_regime_tax, old_regime_tax, room_left

# The same sample person as the web prototype: Rs 1,20,000 a month.
SAMPLE = TaxInputs(gross_salary=1_440_000, epf_employee=86_400, ppf=30_000, term_premium=14_200,
                   health_self=24_500, health_parents=31_800, nps_self=30_000, home_loan_interest=204_000)

def test_matches_prototype_numbers():
    r = compare(SAMPLE, "2026-27")
    assert r["new"]["taxable"] == 1_365_000 and r["new"]["tax"] == 88_140
    assert r["old"]["taxable"] == 979_900 and r["old"]["tax"] == 112_819
    assert r["lower"] == "new" and r["saving"] == 24_679
    d = r["old"]["deductions"]
    assert (d["80C"], d["80D"], d["80CCD(1B)"], d["home_loan_interest"]) == (130_600, 49_500, 30_000, 200_000)

def test_old_regime_needs_about_this_much():
    assert compare(SAMPLE)["old_needs_deductions_of"] == 528_800

def test_new_regime_no_tax_up_to_12_lakh():
    assert new_regime_tax(1_200_000) == 0
    assert new_regime_tax(400_000) == 0

def test_marginal_relief_just_above_12_lakh():
    # Tax is never more than the income above Rs 12 lakh (before cess).
    assert new_regime_tax(1_210_000) == round(10_000 * 1.04)

def test_new_regime_slabs_above_rebate():
    assert new_regime_tax(2_400_000) == round((20_000 + 40_000 + 60_000 + 80_000 + 100_000) * 1.04)

def test_old_regime_basics():
    assert old_regime_tax(500_000) == 0                  # rebate
    assert old_regime_tax(1_000_000) == round(112_500 * 1.04)

def test_limits_are_capped():
    i = TaxInputs(gross_salary=2_000_000, ppf=500_000, health_self=90_000, health_parents=90_000,
                  parents_senior=True, nps_self=200_000, home_loan_interest=500_000)
    d = compare(i)["old"]["deductions"]
    assert d["80C"] == 150_000 and d["80D"] == 25_000 + 50_000
    assert d["80CCD(1B)"] == 50_000 and d["home_loan_interest"] == 200_000

def test_room_left_and_saving():
    rooms = {r["section"]: r for r in room_left(SAMPLE)}
    assert rooms["80C"]["room"] == 19_400 and rooms["80C"]["old_regime_tax_saved"] > 0
    assert rooms["80D"]["room"] == 500 and rooms["80CCD(1B)"]["room"] == 20_000

def test_2024_25_is_flagged_unverified():
    assert compare(SAMPLE, "2024-25")["verified"] is False
    assert compare(SAMPLE, "2026-27")["verified"] is True

def test_section_numbers_by_year():
    from fm_core.tax import RULES
    assert RULES["2026-27"]["sections"]["80C"] == "Section 123"
    assert RULES["2025-26"]["sections"]["80C"] == "Section 80C"
