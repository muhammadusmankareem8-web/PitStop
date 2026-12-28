import unittest
from unittest.mock import patch
from fastapi.testclient import TestClient
import main
class Finder(unittest.TestCase):
    def setUp(self):
        main._places.clear()
        self.c=TestClient(main.app,headers={'X-PitStop':'local'})
        self.pin={'lat':30.6682,'lon':73.1114}
    @patch('main._fetch_places')
    def test_fallback(self,m):
        m.side_effect=[TimeoutError(),[{'id':1}]]
        result=self.c.post('/workshops',json=self.pin).json()
        self.assertEqual(result['elements'],[{'id':1}])
        self.assertIn('30.57500,',m.call_args.args[1])
        self.assertTrue(self.c.post('/workshops',json=self.pin).json()['cached'])
        self.assertEqual(m.await_count,2)
    @patch('main._fetch_places',return_value=[])
    def test_empty(self,m):
        self.assertEqual(self.c.post('/workshops',json=self.pin).json()['elements'],[])
        self.assertEqual(m.await_count,1)
    @patch('main._fetch_places',side_effect=ValueError())
    def test_failure(self,m):
        self.assertEqual(self.c.post('/workshops',json=self.pin).status_code,503)
        self.assertEqual(self.c.post('/workshops',json={'lat':91,'lon':0}).status_code,422)
        self.assertTrue(self.c.get('/health').json()['workshop_search'])
