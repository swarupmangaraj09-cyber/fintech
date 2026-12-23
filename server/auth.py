"""Who is asking? Sign-in checks for the server.

Plan: the person signs in with their Google account through a managed sign-in service
(passwords, 2-step checks and account recovery are Google's, not ours). The app sends
us the signed token that service returns. We check its signature and who it is for,
then give back our own short session token. We do not store the email address: our
user id comes from the token's stable subject id. Signing in is only identity; reading
mail or SMS are separate permissions the person grants later, each on its own.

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


ALLOWED_PROVIDERS = ("google.com",)


def verify_provider_token(token: str, project_id: str, public_keys: dict[str, str],
                          providers: tuple[str, ...] = ALLOWED_PROVIDERS) -> str:
    """Check a sign-in token (Firebase Auth format, RS256) and return our user id.

    `public_keys` maps key id (the token's `kid`) to a PEM public key or certificate, taken from
    the provider's published list and refreshed regularly. Checks: signature, expiry, issued-for
    this project, issuer, that the sign-in method is an allowed one (Google by default),
    and that Google has verified the email address.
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
    if (c.get("firebase") or {}).get("sign_in_provider") not in providers:
        raise AuthError("sign-in method not allowed")
    if "google.com" in providers and c["firebase"]["sign_in_provider"] == "google.com" \
            and c.get("email_verified") is not True:
        raise AuthError("email not verified")
    sub = c.get("sub")
    if not isinstance(sub, str) or not sub or len(sub) > 128:
        raise AuthError("invalid sign-in")
    return "fb:" + sub


def _load_key(pem: str):
    if "BEGIN CERTIFICATE" in pem:
        from cryptography import x509
        return x509.load_pem_x509_certificate(pem.encode()).public_key()
    return pem
