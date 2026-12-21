import os, re, time
import jwt
from jwt import PyJWKClient

KEYS = PyJWKClient('https://www.gstatic.com/iap/verify/public_key-jwk', lifespan=300, timeout=5)

def verify_identity(identity, token):
    audience = os.environ.get('IAP_JWT_AUDIENCE', '')
    if not re.fullmatch(r'accounts[.]google[.]com:[0-9]+', identity) or not audience or len(token)>12000:
        return False
    try:
        key = KEYS.get_signing_key_from_jwt(token).key
        claims = jwt.decode(token, key, algorithms=['ES256'], audience=audience,
                            issuer='https://cloud.google.com/iap', leeway=30,
                            options={'require':['sub','iat','exp','aud','iss']})
        return claims['sub']==identity and claims['exp']-claims['iat']<=660
    except Exception:
        return False
