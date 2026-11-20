"""Read GHCR tags from stdin and allocate the next YYYY.MM.N in UTC."""
from datetime import datetime, timezone
import re
import sys


def next_tag(tags, now):
    # Earlier repositories also used unpadded months.
    month = f"(?:{now.month}|{now.month:02d})"
    pattern = re.compile(rf"{now.year}\.{month}\.([1-9][0-9]*)")
    numbers = (int(m[1]) for tag in tags if (m := pattern.fullmatch(tag.strip())))
    return f"{now:%Y.%m}.{max(numbers, default=0) + 1}"


if __name__ == "__main__":
    print(next_tag(sys.stdin, datetime.now(timezone.utc)))
