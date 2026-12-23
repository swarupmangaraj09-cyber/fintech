"""The rule that decides whether a news note may appear.

A note appears only when at least 5 listed Indian outlets have reported the event.
An international event also needs at least 3 listed international outlets.
Each outlet counts once, however many stories it ran. Outlets not on the lists do not count.
The lists are starting points to be confirmed by the product owner.
"""
from __future__ import annotations
from dataclasses import dataclass

INDIAN = {
    "the hindu", "the hindu businessline", "business standard", "mint",
    "the economic times", "financial express", "the indian express", "pti",
}
INTERNATIONAL = {"reuters", "bloomberg", "financial times", "bbc", "associated press"}
MIN_INDIAN = 5
MIN_INTERNATIONAL = 3

_ALIASES = {
    "livemint": "mint", "economic times": "the economic times", "et": "the economic times",
    "hindu": "the hindu", "hindu businessline": "the hindu businessline",
    "business line": "the hindu businessline", "indian express": "the indian express",
    "press trust of india": "pti", "ap": "associated press", "ft": "financial times",
    "bbc news": "bbc", "reuters india": "reuters",
}


def _norm(name: str) -> str:
    n = " ".join(name.lower().split())
    return _ALIASES.get(n, n)


@dataclass(frozen=True)
class Gate:
    ok: bool
    indian: int
    international: int
    reason: str


def evaluate(outlets: list[str], international_event: bool = False) -> Gate:
    names = {_norm(o) for o in outlets}
    ind, intl = len(names & INDIAN), len(names & INTERNATIONAL)
    if ind < MIN_INDIAN:
        return Gate(False, ind, intl, f"only {ind} of the {MIN_INDIAN} Indian outlets needed have reported it")
    if international_event and intl < MIN_INTERNATIONAL:
        return Gate(False, ind, intl, f"only {intl} of the {MIN_INTERNATIONAL} international outlets needed have reported it")
    return Gate(True, ind, intl, "enough outlets have reported it")
