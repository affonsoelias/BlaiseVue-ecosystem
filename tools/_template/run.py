#!/usr/bin/env python3
import sys


def main() -> int:
    args = sys.argv[1:]
    print(f"[my-blaisevue-tool] Running with args: {args}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
