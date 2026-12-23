"""Who is asking? Sign-in checks for the server.

Plan: the phone proves the person's number to a managed phone sign-in service
(codes, expiry, guess limits and SMS delivery are theirs, not ours). The app sends
us the signed token that service returns. We check its signature and who it is for,
then give back our own short session token. We never see or store the phone number.

Everything here is checked in the tests with generated keys; nothing is trusted from
a header, a body field or a URL.
"""
from __future__ import annotations
import time
import jwt  # PyJWT

SESSION_TTL = 3600           # one hour; the app gets a new one by signing in again silently
MIN_SECRET_BYTES = 32


class AuthError(Exception):
    pass


def require_secret(secret: str | bytes | None) -> bytes:
    """Refuse to start with a missing or weak signing secret."""
    b = secret.encode() if isinstance(secret, str) else (secret or b"")
    if len(b) < MIN_SECRET_BYTES:
        raise AuthError("signing secret must be at least 32 characters")
    return b


def make_session(user: str, secret, now: float | None = None, ttl: int = SESSION_TTL) -> str:
    now = int(now if now is not None else time.time())
    return jwt.encode({"sub": user, "iat": now, "exp": now + ttl, "aud": "fm-api", "iss": "fm-server"},
                      require_secret(secret), algorithm="HS256")


def read_session(token: str, secret) -> str:
    """Return the user id, or raise AuthError. Only HS256 is accepted (never 'none')."""
    try:
        c = jwt.decode(token, require_secret(secret), algorithms=["HS256"], audience="fm-api",
                       issuer="fm-server", options={"require": ["exp", "iat", "sub", "aud", "iss"]}, leeway=5)
    except jwt.PyJWTError as e:
        raise AuthError("invalid or expired session") from e
    sub = c.get("sub")
    if not isinstance(sub, str) or not sub:
        raise AuthError("invalid session")
    return sub


def verify_provider_token(token: str, project_id: str, public_keys: dict[str, str]) -> str:
    """Check a phone-sign-in token (Firebase Phone Auth format, RS256) and return our user id.

    `public_keys` maps key id (the token's `kid`) to a PEM public key or certificate, taken from
    the provider's published list and refreshed regularly. Checks: signature, expiry, issued-for
    this project, issuer, and that the person signed in with a phone number.
    """
    try:
        kid = jwt.get_unverified_header(token).get("kid")
        pem = public_keys.get(kid or "")
        if not pem:
            raise AuthError("unknown signing key")
        key = _load_key(pem)
        c = jwt.decode(token, key, algorithms=["RS256"], audience=project_id,
                       issuer=f"https://securetoken.google.com/{project_id}",
                       options={"require": ["exp", "iat", "sub", "aud", "iss"]}, leeway=10)
    except jwt.PyJWTError as e:
        raise AuthError("invalid or expired sign-in") from e
    if (c.get("firebase") or {}).get("sign_in_provider") != "phone":
        raise AuthError("not a phone sign-in")
    sub = c.get("sub")
    if not isinstance(sub, str) or not sub or len(sub) > 128:
        raise AuthError("invalid sign-in")
    return "fb:" + sub


def _load_key(pem: str):
    if "BEGIN CERTIFICATE" in pem:
        from cryptography import x509
        return x509.load_pem_x509_certificate(pem.encode()).public_key()
    return pem
