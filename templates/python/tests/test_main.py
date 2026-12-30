import subprocess
import sys
from pathlib import Path


def test_entry_point() -> None:
    entry_point = Path(__file__).resolve().parents[1] / "main.py"
    result = subprocess.run(
        [sys.executable, str(entry_point)],
        check=True,
        capture_output=True,
        text=True,
    )

    assert result.stdout == "Hello from Enershift!\n"
