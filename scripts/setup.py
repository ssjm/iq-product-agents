"""Prepare local 1Password references or pipe an initial JSON document to Secrets Manager."""
import json
import os
from pathlib import Path
import secrets
import sys

KEYS = ("POSTGRES_PASSWORD", "BETTER_AUTH_SECRET", "PAPERCLIP_TOOL_ACTION_SIGNING_SECRET")


def generate():
    return {key: secrets.token_hex(32) for key in KEYS}


if __name__ == "__main__":
    if sys.argv[1:] == ["--json"] and not sys.stdout.isatty():
        print(json.dumps(generate()))
    elif sys.argv[1:]:
        sys.exit("Use --json only with a pipe to Secrets Manager")
    elif Path("/etc/iq-product-agents-ec2").exists():
        sys.exit("Use scripts/ec2.py on EC2")
    else:
        os.umask(0o077)
        if not Path(".env").exists():
            with Path(".env").open("x") as f:
                f.write(Path(".env.example").read_text())
        refs = dict(line.split("=", 1) for line in Path(".env").read_text().splitlines()
                    if line.strip() and not line.startswith("#"))
        if set(refs) != {"LOCAL_" + key for key in KEYS} or not all(ref.startswith("op://") for ref in refs.values()):
            sys.exit(".env must contain only the three 1Password references")
