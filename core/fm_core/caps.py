"""Category caps: warn at 80%, again when over, and when news may push a category up."""
from __future__ import annotations
from dataclasses import dataclass
from decimal import Decimal


@dataclass(frozen=True)
class Alert:
    category: str
    level: str      # "near" | "over" | "news"
    text: str


def cap_alerts(spent_by_category: dict[str, Decimal], caps: dict[str, Decimal],
               news_reasons: dict[str, list[str]] | None = None) -> list[Alert]:
    """`news_reasons` maps a category to plain sentences, e.g. {"transport": ["Oil price swings may raise this."]}.
    A news alert is raised only for categories that have a cap, because the cap is what the person asked to be warned about.
    """
    news_reasons = news_reasons or {}
    out: list[Alert] = []
    for cat, cap in caps.items():
        if cap is None or cap <= 0:
            continue
        spent = spent_by_category.get(cat, Decimal(0))
        ratio = spent / cap
        if ratio >= 1:
            out.append(Alert(cat, "over", f"{spent:,.0f} spent, over your {cap:,.0f} cap."))
        elif ratio >= Decimal("0.8"):
            out.append(Alert(cat, "near", f"{spent:,.0f} of your {cap:,.0f} cap used."))
        for why in news_reasons.get(cat, []):
            out.append(Alert(cat, "news", why))
    return out
