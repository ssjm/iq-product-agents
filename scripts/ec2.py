"""Start Compose with credentials fetched via the instance role."""
import json
import os
from pathlib import Path
import re
import sys

from setup import KEYS


def credentials(payload):
    values = json.loads(payload)
    if not isinstance(values, dict) or set(values) != set(KEYS) or any(
        not isinstance(v, str) or not re.fullmatch("[a-f0-9]{64}", v)
        for v in values.values()
    ) or len(set(values.values())) != len(KEYS):
        raise ValueError("Invalid Paperclip secret format")
    return values


if __name__ == "__main__":
    import boto3

    if len(sys.argv) != 2:
        sys.exit("Usage: sudo /usr/bin/python3 scripts/ec2.py SECRET_ARN")
    os.chdir(Path(__file__).resolve().parents[1])
    client = boto3.client("secretsmanager", region_name="ap-northeast-1")
    data = client.get_secret_value(SecretId=sys.argv[1])
    env = {"PATH": os.environ["PATH"], **credentials(data["SecretString"])}
    os.execvpe("docker", ["docker", "compose", "--env-file", "/dev/null",
                         "up", "-d", "db", "paperclip"], env)
