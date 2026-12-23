"""Stop guessing and flooding: at most `limit` calls per `window` seconds for each key
(a person, or an internet address for sign-in). In memory, so it resets on restart and
covers one server only; a shared store (Redis) replaces it when there is more than one server."""
from __future__ import annotations
import time
from collections import defaultdict, deque


class RateLimiter:
    def __init__(self, limit: int, window: float, clock=time.monotonic):
        self.limit, self.window, self.clock = limit, window, clock
        self.hits: dict[str, deque] = defaultdict(deque)

    def allow(self, key: str) -> bool:
        now, q = self.clock(), self.hits[key]
        while q and now - q[0] >= self.window:
            q.popleft()
        if len(q) >= self.limit:
            return False
        q.append(now)
        return True
