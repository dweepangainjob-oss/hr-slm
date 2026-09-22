from __future__ import annotations

import hashlib
import hmac
import json
import time
from dataclasses import dataclass


@dataclass(frozen=True)
class AuthConfig:
    secret: str
    issuer: str = "hrslm"
    ttl_seconds: int = 900


def hash_password(password: str, salt: bytes) -> str:
    return hashlib.scrypt(password.encode(), salt=salt, n=2**14, r=8, p=1).hex()


def verify_password(password: str, salt: bytes, expected_hash: str) -> bool:
    return hmac.compare_digest(hash_password(password, salt), expected_hash)


def issue_dev_token(subject: str, roles: list[str], config: AuthConfig) -> str:
    header = {"alg": "HS256", "typ": "JWT"}
    payload = {"sub": subject, "roles": roles, "iss": config.issuer, "exp": int(time.time()) + config.ttl_seconds}
    encoded = lambda value: __import__("base64").urlsafe_b64encode(json.dumps(value, separators=(",", ":")).encode()).rstrip(b"=").decode()
    unsigned = f"{encoded(header)}.{encoded(payload)}"
    signature = hmac.new(config.secret.encode(), unsigned.encode(), hashlib.sha256).digest()
    return f"{unsigned}.{__import__('base64').urlsafe_b64encode(signature).rstrip(b'=').decode()}"
