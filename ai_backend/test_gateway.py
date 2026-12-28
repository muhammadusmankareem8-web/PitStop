from unittest import TestCase
from unittest.mock import patch
from fastapi.testclient import TestClient
import render_app as gateway

class Gateway(TestCase):
    def test_missing_config(self):
        with patch.object(gateway,'USERS',set()), TestClient(gateway.app) as c:
            self.assertFalse(c.get('/health').json()['auth_configured'])
            self.assertEqual(c.post('/chat').status_code,503)
    def test_unauthenticated(self):
        with patch.object(gateway,'PROJECT','test'),patch.object(gateway,'USERS',{'example'}),TestClient(gateway.app) as c:
            for route in gateway.routes:
                self.assertEqual(c.post(route,headers={'X-PitStop':'local'}).status_code,401)
            self.assertEqual(c.get('/docs').status_code,403)
