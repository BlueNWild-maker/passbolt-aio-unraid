#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Summarize only a complete generic Passbolt HTML 500 page."""
import re
import sys

START = re.compile(r"^\s*(?:<!doctype\s+html\b|<html\b|<head\b)", re.I)
END = re.compile(r"</html\s*>", re.I)
ERROR = re.compile(r'class=["\x27][^"\x27]*\berror-500\b', re.I)
# Preserve interleaved timestamped application/service diagnostics.
DIAGNOSTIC = re.compile(r"^\s*(?:\d{4}-\d\d-\d\d[ T]|\d{4}/\d\d/\d\d|AIO:|PHP (?:Warning|Fatal error|Notice)|(?:error|warning|exception):)", re.I)
LIMIT = 128 * 1024
KEY_PROGRESS = re.compile(r'^\s*[.+*]+\s*

def filter_lines(lines, out):
    pending = []
    size = 0
    for line in lines:
        if not pending and len(line.strip()) >= 40 and KEY_PROGRESS.fullmatch(line):
            continue
        if not pending and not START.search(line):
            out.write(line)
            out.flush()
            continue
        if pending and DIAGNOSTIC.search(line):
            out.write(line)
            out.flush()
            continue
        pending.append(line)
        size += len(line)
        if END.search(line):
            page = "".join(pending)
            if ERROR.search(page) and "Passbolt | Error" in page and "An Internal Error Has Occurred" in page:
                out.write("AIO: Passbolt returned HTTP 500 (generic HTML error page). See application diagnostics and run passbolt-cli healthcheck if it persists.\n")
            else:
                out.write(page)
            pending, size = [], 0
            out.flush()
        elif size > LIMIT:
            out.write("".join(pending))
            out.flush()
            pending, size = [], 0
    if pending:
        out.write("".join(pending))
        out.flush()

if __name__ == "__main__":
    filter_lines(sys.stdin, sys.stdout)
)

def filter_lines(lines, out):
    pending = []
    size = 0
    for line in lines:
        if not pending and not START.search(line):
            out.write(line)
            out.flush()
            continue
        if pending and DIAGNOSTIC.search(line):
            out.write(line)
            out.flush()
            continue
        pending.append(line)
        size += len(line)
        if END.search(line):
            page = "".join(pending)
            if ERROR.search(page) and "Passbolt | Error" in page and "An Internal Error Has Occurred" in page:
                out.write("AIO: Passbolt returned HTTP 500 (generic HTML error page). See application diagnostics and run passbolt-cli healthcheck if it persists.\n")
            else:
                out.write(page)
            pending, size = [], 0
            out.flush()
        elif size > LIMIT:
            out.write("".join(pending))
            out.flush()
            pending, size = [], 0
    if pending:
        out.write("".join(pending))
        out.flush()

if __name__ == "__main__":
    filter_lines(sys.stdin, sys.stdout)
