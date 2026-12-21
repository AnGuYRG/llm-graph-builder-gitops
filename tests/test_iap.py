import os, time, unittest
from unittest.mock import patch, Mock
import jwt
from cryptography.hazmat.primitives.asymmetric import ec
from iap_auth import verify_identity

class IdentityTests(unittest.TestCase):
    def test_identity(self):
        subject='accounts.google.com:1234567890'
        audience='/projects/1/global/backendServices/2'
        private=ec.generate_private_key(ec.SECP256R1())
        now=int(time.time())
        claims=dict(sub=subject,aud=audience,iss='https://cloud.google.com/iap',iat=now,exp=now+600)
        with patch.dict(os.environ,{'IAP_JWT_AUDIENCE':audience}), patch('iap_auth.KEYS.get_signing_key_from_jwt',return_value=Mock(key=private.public_key())):
            token=jwt.encode(claims,private,algorithm='ES256')
            self.assertTrue(verify_identity(subject,token))
            self.assertFalse(verify_identity('accounts.google.com:999',token))
            self.assertFalse(verify_identity(subject,'fake'))
            for diff in ({'aud':'wrong'},{'iss':'wrong'},{'exp':now-100},{'exp':now+3600}):
                self.assertFalse(verify_identity(subject,jwt.encode(claims|diff,private,algorithm='ES256')))
            evil=ec.generate_private_key(ec.SECP256R1())
            self.assertFalse(verify_identity(subject,jwt.encode(claims,evil,algorithm='ES256')))
        with patch.dict(os.environ,{'IAP_JWT_AUDIENCE':''}):
            self.assertFalse(verify_identity(subject,token))

if __name__=='__main__': unittest.main()
