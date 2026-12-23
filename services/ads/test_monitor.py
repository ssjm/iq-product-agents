import unittest
from monitor import evaluate


class MonitorTest(unittest.TestCase):
    def check(self, cost, cv):
        return evaluate(dict(cost_jpy=cost, cv=cv, baseline_cpa_jpy=100))

    def test_threshold(self):
        self.assertEqual(self.check(400, 2)["status"], "high_cpa")
        self.assertEqual(self.check(399, 2)["status"], "ok")

    def test_zero(self):
        self.assertEqual(self.check(200, 0)["status"], "zero_cv")
        self.assertIsNone(self.check(200, 0)["cpa_jpy"])
        self.assertEqual(self.check(199, 0)["status"], "insufficient_data")

    def test_invalid(self):
        for value in (-1, None, float("nan")):
            with self.assertRaises(ValueError):
                self.check(200, value)
