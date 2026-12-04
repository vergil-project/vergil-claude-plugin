"""check-markdown-links: every link in every markdown file of the plugin resolves.

Checks inline links and reference definitions:

- a relative file or directory path exists, resolved from the file the
  link is in;
- a same-file or cross-file `#anchor` names a heading of the target
  markdown file, slugged as GitHub slugs it (duplicates get -1, -2, ...);
- an absolute
  https://github.com/vergil-project/vergil-claude-plugin/blob/develop/<path>#<anchor>
  URL names a file of this tree and, for markdown, a heading in it.

Other absolute URLs are not resolved. Fenced code blocks and inline code
spans are skipped. Run from anywhere: the root is this script's
parent directory. Exit 0 when every link resolves, 1 otherwise.
"""

import os
import re
import sys
from urllib.parse import unquote

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SKIP_DIRS = {".git", ".worktrees", "build", "node_modules", ".venv"}
SELF_URL = "https://github.com/vergil-project/vergil-claude-plugin/blob/develop/"

INLINE = re.compile(r"\[(?:[^\]\\]|\\.)*\]\(\s*<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\s*\)")
REFDEF = re.compile(r"^\s{0,3}\[[^\]]+\]:\s*<?(\S+?)>?(?:\s+.*)?$")
HEADING = re.compile(r"^ {0,3}(#{1,6})\s+(.*?)\s*#*\s*$")
FENCE = re.compile(r"^\s*(```|~~~)")
CODESPAN = re.compile(r"`+[^`]*`+")


def markdown_files():
    for base, dirs, files in os.walk(ROOT):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        for name in sorted(files):
            if name.endswith(".md"):
                yield os.path.join(base, name)


def heading_text(raw):
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", raw)
    text = re.sub(r"<[^>]+>", "", text)
    return text.replace("`", "").replace("*", "").replace("~", "")


def slug(text):
    out = []
    for ch in text.strip().lower():
        if ch.isalnum() or ch in "-_":
            out.append(ch)
        elif ch == " ":
            out.append("-")
    return "".join(out)


_anchor_cache = {}


def anchors_of(path):
    if path in _anchor_cache:
        return _anchor_cache[path]
    seen = {}
    found = set()
    in_fence = False
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            if FENCE.match(line):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            m = HEADING.match(line)
            if not m:
                continue
            base = slug(heading_text(m.group(2)))
            n = seen.get(base, 0)
            seen[base] = n + 1
            found.add(base if n == 0 else f"{base}-{n}")
    _anchor_cache[path] = found
    return found


def links_of(path):
    in_fence = False
    with open(path, encoding="utf-8") as fh:
        for no, line in enumerate(fh, 1):
            if FENCE.match(line):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            bare = CODESPAN.sub("", line)
            for m in INLINE.finditer(bare):
                yield no, m.group(1)
            m = REFDEF.match(bare)
            if m:
                yield no, m.group(1)


def check(path, no, target):
    rel = os.path.relpath(path, ROOT)
    if target.startswith(SELF_URL):
        dest, _, frag = target[len(SELF_URL):].partition("#")
        dest = os.path.join(ROOT, unquote(dest))
    elif re.match(r"^[a-zA-Z][a-zA-Z0-9+.-]*:", target):
        return None
    else:
        dest, _, frag = target.partition("#")
        dest = dest.partition("?")[0]
        dest = path if dest == "" else os.path.normpath(os.path.join(os.path.dirname(path), unquote(dest)))
    if not os.path.exists(dest):
        return f"{rel}:{no}: {target}: no such file or directory"
    if frag and dest.endswith(".md") and os.path.isfile(dest):
        if unquote(frag).lower() not in anchors_of(dest):
            return f"{rel}:{no}: {target}: no heading with that anchor in {os.path.relpath(dest, ROOT)}"
    return None


def main():
    problems = []
    count = 0
    files = 0
    for path in markdown_files():
        files += 1
        for no, target in links_of(path):
            count += 1
            err = check(path, no, target)
            if err:
                problems.append(err)
    for p in problems:
        print(f"ERROR: {p}", file=sys.stderr)
    if problems:
        print(f"Markdown links: {len(problems)} of {count} broken in {files} files", file=sys.stderr)
        return 1
    print(f"Markdown links: {count} links in {files} files OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
