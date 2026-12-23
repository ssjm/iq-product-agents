import unittest

from local import credentials
from setup import KEYS, generate


class LocalTest(unittest.TestCase):
    def test_resolved(self):
        values = generate()
        self.assertEqual(credentials({"LOCAL_" + k: v for k, v in values.items()}), values)

    def test_reject_unresolved(self):
        with self.assertRaises(ValueError):
            credentials({"LOCAL_" + k: "op://vault/item/" + k for k in KEYS})
