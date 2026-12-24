"""Makes the keystore that signs the Google Play build, just before it is used (D-090).

  UPLOAD_KEY=... UPLOAD_KEYSTORE_PASSWORD=... python3 upload_keystore.py OUT

UPLOAD_KEY is the private key Conor keeps as a GitHub secret: an RSA key of 2048
bits or more, PKCS#8, base64 on one line. Without it a throwaway key is made, so
that the build can still be checked; Google would refuse that one.

Google Play recognises us by the certificate, so the same key must always give
the same certificate: everything in it is fixed, and RSA PKCS#1 v1.5 signatures
have nothing random in them. Never change the values below.

Prints the certificate's fingerprint (not secret). Never prints the key.
"""
import base64
import datetime
import os
import sys

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding, rsa
from cryptography.hazmat.primitives.serialization import pkcs12
from cryptography.x509.oid import NameOID

ALIAS = b"upload"
NAME = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "Slam Stones upload")])
SERIAL = 0x51A3570E5
FROM = datetime.datetime(2026, 1, 1, tzinfo=datetime.timezone.utc)
UNTIL = datetime.datetime(2076, 1, 1, tzinfo=datetime.timezone.utc)


def read_key(text: str) -> rsa.RSAPrivateKey:
    try:
        key = serialization.load_der_private_key(base64.b64decode("".join(text.split()), validate=True), None)
    except Exception:  # the reason could quote part of the key
        sys.exit("UPLOAD_KEY can't be read. Copy the whole key again.")
    if not isinstance(key, rsa.RSAPrivateKey) or key.key_size < 2048:
        sys.exit("UPLOAD_KEY must be an RSA key of at least 2048 bits.")
    return key


def certificate(key: rsa.RSAPrivateKey) -> x509.Certificate:
    return (x509.CertificateBuilder().subject_name(NAME).issuer_name(NAME).public_key(key.public_key())
            .serial_number(SERIAL).not_valid_before(FROM).not_valid_after(UNTIL)
            .sign(key, hashes.SHA256(), rsa_padding=padding.PKCS1v15()))


def main() -> None:
    text = os.environ.get("UPLOAD_KEY", "").strip()
    key = read_key(text) if text else rsa.generate_private_key(65537, 2048)
    cert = certificate(key)
    password = os.environ["UPLOAD_KEYSTORE_PASSWORD"].encode()
    data = pkcs12.serialize_key_and_certificates(ALIAS, key, cert, None, serialization.BestAvailableEncryption(password))
    with open(os.open(sys.argv[1], os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "wb") as out:
        out.write(data)
    print("Upload key" if text else "Throwaway key, not for Google Play", "SHA-1", cert.fingerprint(hashes.SHA1()).hex(":").upper())


main()
