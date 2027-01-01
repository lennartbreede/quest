"""Check the typing experiment with a pinned mypy. Run: python check_typing.py

Needs uv, which downloads mypy into its cache on first use. Passes only if mypy
reports exactly the errors that typing_rejected.py marks, and none elsewhere.
"""

import re
import subprocess
import sys
from pathlib import Path

# The empty --config-file stops mypy from reading personal or project settings,
# which could change the errors or their format.
MYPY = ["uvx", "mypy==2.5.0", "--config-file="]
MYPY += ["--strict", "--python-version", "3.14", "."]
HERE = Path(__file__).parent
REJECTED = "typing_rejected.py"


def main() -> int:
    print("$", *MYPY, flush=True)
    result = subprocess.run(MYPY, cwd=HERE, capture_output=True, text=True)
    print(result.stdout, result.stderr, sep="", end="")

    lines = (HERE / REJECTED).read_text().splitlines()
    expected = {
        (REJECTED, number, match[1])
        for number, line in enumerate(lines, start=1)
        if (match := re.search(r"# expect: ([\w-]+)$", line))
    }
    found = re.findall(r"^(.+?):(\d+): error: .*\[([\w-]+)\]$", result.stdout, re.M)
    actual = {(file, int(number), code) for file, number, code in found}

    # mypy exits with 1 for type errors, and with 2 if it could not run properly.
    if result.returncode != 1 or not expected or actual != expected:
        print(f"FAIL: differs from the marked lines: {sorted(actual ^ expected)}")
        return 1
    print(f"OK: mypy reported exactly the {len(expected)} marked errors")
    return 0


if __name__ == "__main__":
    sys.exit(main())
