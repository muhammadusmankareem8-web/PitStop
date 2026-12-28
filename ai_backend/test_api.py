import unittest, os, base64
from unittest.mock import patch
from fastapi.testclient import TestClient
import main
class Tests(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(main.app,headers={"X-PitStop":"local"})
        self.photo = {"image":base64.b64encode(b"\xff\xd8\xffx").decode()}
    def test_health(self):
        self.assertEqual(self.client.get('/health').json()['status'],'ok')
    def test_chat(self):
        payload=dict(question='Explain my vehicle expenses.',vehicle='Car',total=3000,fuel=1200,reminder='Oil')
        self.assertIn('3,000',self.client.post('/chat',json=payload).json()['reply'])
        payload['question']='Next reminder?'
        self.assertIn('Oil',self.client.post('/chat',json=payload).json()['reply'])
    @patch.dict(os.environ,{'GEMINI_API_KEY':''})
    def test_no_key(self):
        self.assertEqual(self.client.post('/bill',json=self.photo).status_code,503)
    @patch('main.ask')
    def test_bill(self,ask):
        ask.return_value={'items':[{'name':'Oil filter','amount':800},{'name':'part','amount':1200}]}
        bill=self.client.post('/bill',json=self.photo).json()
        self.assertEqual(bill['total'],2000)
        self.assertEqual(bill['items'][0]['hi'],700)
        self.assertIsNone(bill['items'][1]['hi'])
        ask.return_value={'items':[]}
        self.assertEqual(self.client.post('/bill',json=self.photo).status_code,422)
    @patch('main.ask')
    def test_warning(self,ask):
        ask.return_value={'symbol':'Battery','meaning':'Check charging','urgency':'urgent'}
        self.assertTrue(self.client.post('/warning',json=self.photo).json()['urgent'])
        ask.return_value={}
        self.assertEqual(self.client.post('/warning',json=self.photo).status_code,422)
    def test_browser(self):
        headers={'origin':'http://localhost:54831','access-control-request-method':'POST','access-control-request-headers':'content-type,x-pitstop'}
        self.assertEqual(self.client.options('/chat',headers=headers).status_code,200)
        headers['origin']='https://other.example'
        self.assertEqual(self.client.options('/chat',headers=headers).status_code,400)
