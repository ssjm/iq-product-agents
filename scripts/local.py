"""Validate resolved 1Password values before passing them to Docker."""
import os
import re
import sys

from setup import KEYS


def credentials(env):
    values = {key: env.get("LOCAL_" + key, "") for key in KEYS}
    if len(set(values.values())) != len(KEYS) or not all(
        re.fullmatch("[a-zA-Z0-9]{64}", value) for value in values.values()
    ):
        raise ValueError("Expected three distinct 64-character alphanumeric secrets")
    return values


if __name__ == "__main__":
    try:
        values = credentials(os.environ)
    except ValueError as exc:
        sys.exit(str(exc))
    env = {k: v for k, v in os.environ.items() if not k.startswith(("LOCAL_", "OP_"))}
    env.update(values)
    os.execvpe("docker", ["docker", "compose", "--env-file", "/dev/null",
                         "up", "-d", "db", "paperclip"], env)
