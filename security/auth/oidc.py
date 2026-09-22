"""OIDC discovery/JWKS validation boundary that fails closed.

Production deployments must provide an issuer and audience. Signature validation
uses cryptography when installed; unsigned or unsupported tokens are rejected.
"""
from __future__ import annotations

import base64
import json
import time
import urllib.request
from dataclasses import dataclass
from typing import Any


@dataclass(frozen=True)
class OIDCConfig:
    issuer_url: str
    audience: str
    clock_skew_seconds: int = 30


def _decode_segment(value: str) -> dict[str, Any]:
    padding = "=" * (-len(value) % 4)
    return json.loads(base64.urlsafe_b64decode(value + padding))


class OIDCVerifier:
    def __init__(self, config: OIDCConfig) -> None:
        self.config = config
        self._metadata: dict[str, Any] | None = None
        self._keys: dict[str, dict[str, Any]] = {}

    def _load(self) -> None:
        issuer = self.config.issuer_url.rstrip("/")
        with urllib.request.urlopen(f"{issuer}/.well-known/openid-configuration", timeout=10) as response:
            self._metadata = json.loads(response.read())
        with urllib.request.urlopen(self._metadata["jwks_uri"], timeout=10) as response:
            self._keys = {key["kid"]: key for key in json.loads(response.read())["keys"]}

    def verify(self, token: str) -> dict[str, Any]:
        parts = token.split(".")
        if len(parts) != 3:
            raise ValueError("malformed JWT")
        header, claims = _decode_segment(parts[0]), _decode_segment(parts[1])
        if header.get("alg") != "RS256" or not header.get("kid"):
            raise ValueError("unsupported JWT algorithm")
        if not self._keys:
            self._load()
        key = self._keys.get(header["kid"])
        if not key:
            raise ValueError("unknown JWT signing key")
        try:
            from cryptography.hazmat.primitives import hashes
            from cryptography.hazmat.primitives.asymmetric import padding, rsa
            public_key = rsa.RSAPublicNumbers(int.from_bytes(base64.urlsafe_b64decode(key["e"] + "=="), "big"), int.from_bytes(base64.urlsafe_b64decode(key["n"] + "=="), "big")).public_key()
            public_key.verify(base64.urlsafe_b64decode(parts[2] + "=="), f"{parts[0]}.{parts[1]}".encode(), padding.PKCS1v15(), hashes.SHA256())
        except ImportError as error:
            raise RuntimeError("cryptography is required for OIDC signature verification") from error
        now = int(time.time())
        audience = claims.get("aud")
        audience_valid = audience == self.config.audience or isinstance(audience, list) and self.config.audience in audience
        if claims.get("iss") != self.config.issuer_url or not audience_valid:
            raise ValueError("issuer or audience mismatch")
        if int(claims.get("exp", 0)) < now - self.config.clock_skew_seconds:
            raise ValueError("token expired")
        if int(claims.get("iat", now)) > now + self.config.clock_skew_seconds:
            raise ValueError("token issued in the future")
        return claims
