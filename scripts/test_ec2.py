import json
import unittest

from ec2 import credentials
from setup import generate


class SecretTest(unittest.TestCase):
    def test_roundtrip(self):
        values = generate()
        self.assertEqual(credentials(json.dumps(values)), values)

    def test_reject_extra_or_missing(self):
        for payload in ({}, dict(generate(), OPENAI_API_KEY="ignored")):
            with self.assertRaises(ValueError):
                credentials(json.dumps(payload))

    def test_reject_reused_secret(self):
        with self.assertRaises(ValueError):
            credentials(json.dumps(dict.fromkeys(generate(), "a" * 64)))
