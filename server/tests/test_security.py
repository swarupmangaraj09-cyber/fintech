import time
import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives import serialization
from auth import AuthError, make_session, read_session, require_secret, verify_provider_token
from ratelimit import RateLimiter
from store import Store, txn_id
import handlers as h
from datetime import date

SECRET = "x" * 40
PROJECT = "fm-test"


# ---- session tokens ----
def test_session_round_trip():
    assert read_session(make_session("fb:abc", SECRET), SECRET) == "fb:abc"

def test_wrong_secret_expired_and_tampered_are_refused():
    t = make_session("fb:abc", SECRET)
    for bad in (lambda: read_session(t, "y" * 40),
                lambda: read_session(make_session("fb:abc", SECRET, now=time.time() - 7200), SECRET),
                lambda: read_session(t[:-3] + "AAA", SECRET),
                lambda: read_session("", SECRET), lambda: read_session("not.a.token", SECRET)):
        with pytest.raises(AuthError):
            bad()

def test_alg_none_is_refused():
    forged = jwt.encode({"sub": "fb:abc", "exp": int(time.time()) + 999, "iat": int(time.time()),
                         "aud": "fm-api", "iss": "fm-server"}, key=None, algorithm="none")
    with pytest.raises(AuthError):
        read_session(forged, SECRET)

def test_token_for_someone_else_cannot_be_reused_across_audiences():
    other = jwt.encode({"sub": "fb:abc", "exp": int(time.time()) + 999, "iat": int(time.time()),
                        "aud": "another-app", "iss": "fm-server"}, SECRET, algorithm="HS256")
    with pytest.raises(AuthError):
        read_session(other, SECRET)

def test_weak_secret_is_refused():
    for s in (None, "", "short"):
        with pytest.raises(AuthError):
            require_secret(s)


# ---- provider (phone sign-in) tokens ----
def keypair():
    k = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    priv = k.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption())
    pub = k.public_key().public_bytes(serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo).decode()
    return priv, pub

PRIV, PUB = keypair()
OTHER_PRIV, _ = keypair()

def provider_token(priv=PRIV, **over):
    now = int(time.time())
    c = {"sub": "user123", "iat": now, "exp": now + 600, "aud": PROJECT,
         "iss": f"https://securetoken.google.com/{PROJECT}", "firebase": {"sign_in_provider": "phone"}}
    c.update(over)
    return jwt.encode({k: v for k, v in c.items() if v is not None}, priv, algorithm="RS256", headers={"kid": "k1"})

def test_good_phone_token_gives_our_user_id():
    assert verify_provider_token(provider_token(), PROJECT, {"k1": PUB}) == "fb:user123"

@pytest.mark.parametrize("make", [
    lambda: provider_token(priv=OTHER_PRIV),                                   # signed by someone else
    lambda: provider_token(exp=int(time.time()) - 600, iat=int(time.time()) - 1200),   # expired
    lambda: provider_token(aud="someone-elses-project"),                       # issued for another app
    lambda: provider_token(iss="https://evil.example/" + PROJECT),             # wrong issuer
    lambda: provider_token(firebase={"sign_in_provider": "password"}),         # a method we do not allow
    lambda: provider_token(firebase={"sign_in_provider": "google.com"}),       # Google sign-in is not enabled
    lambda: provider_token(sub=None),                                          # no subject
    lambda: provider_token(sub="x" * 500),                                     # absurd subject
])
def test_bad_provider_tokens_are_refused(make):
    with pytest.raises(AuthError):
        verify_provider_token(make(), PROJECT, {"k1": PUB})

def test_other_methods_work_only_if_deliberately_enabled():
    tok = provider_token(firebase={"sign_in_provider": "google.com"}, email_verified=True)
    assert verify_provider_token(tok, PROJECT, {"k1": PUB}, providers=("google.com",)) == "fb:user123"
    unverified = provider_token(firebase={"sign_in_provider": "google.com"}, email_verified=False)
    with pytest.raises(AuthError):
        verify_provider_token(unverified, PROJECT, {"k1": PUB}, providers=("google.com",))

def test_unknown_key_id_and_garbage_are_refused():
    with pytest.raises(AuthError):
        verify_provider_token(provider_token(), PROJECT, {"other": PUB})
    with pytest.raises(AuthError):
        verify_provider_token("garbage", PROJECT, {"k1": PUB})

def test_key_confusion_attack_is_refused():
    """The classic trick: sign with HS256 using the provider's PUBLIC key as the secret."""
    import base64, hashlib, hmac, json
    b64 = lambda b: base64.urlsafe_b64encode(b).rstrip(b"=").decode()
    now = int(time.time())
    head = b64(json.dumps({"alg": "HS256", "typ": "JWT", "kid": "k1"}).encode())
    body = b64(json.dumps({"sub": "victim", "iat": now, "exp": now + 600, "aud": PROJECT,
                           "iss": f"https://securetoken.google.com/{PROJECT}",
                           "firebase": {"sign_in_provider": "phone"}}).encode())
    sig = b64(hmac.new(PUB.encode(), f"{head}.{body}".encode(), hashlib.sha256).digest())
    with pytest.raises(AuthError):
        verify_provider_token(f"{head}.{body}.{sig}", PROJECT, {"k1": PUB})


# ---- rate limit ----
def test_rate_limiter():
    now = [0.0]
    r = RateLimiter(3, 60, clock=lambda: now[0])
    assert [r.allow("a") for _ in range(4)] == [True, True, True, False]
    assert r.allow("b")                       # another key is unaffected
    now[0] = 61
    assert r.allow("a")                       # window passed


# ---- stored data ----
SMS = "Rs 640.00 spent on HDFC Bank Card XX9876 at ZOMATO on 14-12-2026. Avl Bal Rs 51,234.00"

def test_original_message_text_is_never_stored():
    s = Store()
    h.ingest_sms(s, "u1", SMS, date(2026, 12, 21))
    rows = s.db.execute("SELECT * FROM txn").fetchall()
    assert len(rows) == 1 and all("51,234" not in str(v) and "Avl Bal" not in str(v) for v in tuple(rows[0]))

def test_ids_are_full_length_and_user_specific():
    s = Store()
    a = h.ingest_sms(s, "u1", SMS, date(2026, 12, 21))["id"]
    b = h.ingest_sms(s, "u2", SMS, date(2026, 12, 21))["id"]
    assert len(a) == 64 and a != b

def test_oversized_message_is_ignored():
    assert h.ingest_sms(Store(), "u1", "Rs 5 debited " + "a" * 2000, date(2026, 12, 21))["status"] == "ignored"

def test_delete_account_erases_everything_for_that_person_only():
    s = Store()
    for u in ("u1", "u2"):
        h.ingest_sms(s, u, SMS, date(2026, 12, 21))
        h.set_cap(s, u, "food", 5000)
    assert h.delete_account(s, "u1")["status"] == "deleted"
    assert s.month("u1", 2026, 12) == [] and s.caps("u1") == {}
    assert len(s.month("u2", 2026, 12)) == 1 and s.caps("u2")
