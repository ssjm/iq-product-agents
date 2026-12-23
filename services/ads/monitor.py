"""Offline demo. Each row represents one campaign and one matched time window."""
import json
import math
import sys
from pathlib import Path


def evaluate(row):
    cost, cv, baseline = (row[k] for k in ("cost_jpy", "cv", "baseline_cpa_jpy"))
    for value in (cost, cv, baseline):
        if type(value) not in (int, float) or not math.isfinite(value) or value < 0:
            raise ValueError("Expected finite non-negative metrics")
    if baseline == 0:
        raise ValueError("Baseline CPA must be positive")
    cpa = cost / cv if cv else None
    if cv == 0:
        status = "zero_cv" if cost >= 2 * baseline else "insufficient_data"
    else:
        status = "high_cpa" if cpa >= 2 * baseline else "ok"
    return {**row, "cpa_jpy": cpa, "status": status}


if __name__ == "__main__":
    rows = json.loads(Path(sys.argv[1]).read_text())
    print(json.dumps([evaluate(row) for row in rows], ensure_ascii=False, indent=2))
