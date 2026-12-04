"""check-skill-restructure: a skill restructure moved prose and changed nothing else.

Usage: check-skill-restructure <skill> <old-SKILL.md> [--stub HEADING]...

Compares the skill's old SKILL.md (a copy taken from the base revision,
for example with `vrg-git show origin/develop:skills/<skill>/SKILL.md`)
with the skills/<skill>/SKILL.md and skills/<skill>/references/*.md in
this tree. Line by line, as a multiset, and ignoring:

- link targets (the text inside `](...)`);
- heading levels (moved sections are demoted);
- blank lines;

the old and new prose must match, except for exactly the allowed
additions:

- one link line in SKILL.md per moved section: `See [<title>](references/<file>.md#<anchor>).`
- the first line of each reference file, its `# <title>` heading, unless
  that line is a heading of the old SKILL.md (a moved section's own
  heading promoted to the file's title);
- each --stub HEADING: a heading kept in SKILL.md and also present in
  its reference file, so it appears twice in the new text.

Exit 0 when the prose is unchanged, 1 otherwise, printing every
difference.
"""

import collections
import glob
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
LINK = re.compile(r"\]\([^)]*\)")
HEAD = re.compile(r"^#{1,6}\s+")
LINK_LINE = re.compile(r"^See \[[^\]]+\]\(references/[a-z0-9-]+\.md#[^)]+\)\.$")


def norm(line):
    line = LINK.sub("](X)", line.rstrip())
    return HEAD.sub("# ", line) if HEAD.match(line) else line


def lines_of(path):
    with open(path, encoding="utf-8") as fh:
        return [ln.rstrip("\n") for ln in fh]


def main(argv):
    args = argv[1:]
    stubs = []
    while "--stub" in args:
        k = args.index("--stub")
        stubs.append(args[k + 1])
        del args[k:k + 2]
    if len(args) != 2:
        print(__doc__, file=sys.stderr)
        return 2
    skill, old_path = args
    old = [norm(ln) for ln in lines_of(old_path) if ln.strip()]
    old_headings = {ln for ln in old if ln.startswith("# ")}
    skill_dir = os.path.join(ROOT, "skills", skill)
    new = []
    added = []
    for ln in lines_of(os.path.join(skill_dir, "SKILL.md")):
        if LINK_LINE.match(ln):
            added.append(ln)
        elif ln.strip():
            new.append(norm(ln))
    for ref in sorted(glob.glob(os.path.join(skill_dir, "references", "*.md"))):
        body = [ln for ln in lines_of(ref) if ln.strip()]
        if body and norm(body[0]) not in old_headings:
            added.append(body[0])
            body = body[1:]
        new += [norm(ln) for ln in body]
    for stub in stubs:
        h = "# " + stub
        if h not in new:
            print(f"ERROR: stub heading '{stub}' is missing", file=sys.stderr)
            return 1
        new.remove(h)
    o, n = collections.Counter(old), collections.Counter(new)
    missing = o - n
    extra = n - o
    for ln, c in sorted(missing.items()):
        print(f"ERROR: lost x{c}: {ln}", file=sys.stderr)
    for ln, c in sorted(extra.items()):
        print(f"ERROR: added x{c}: {ln}", file=sys.stderr)
    if missing or extra:
        return 1
    print(f"Skill restructure: {skill} prose unchanged ({sum(o.values())} lines; {len(added)} added link or title lines, {len(stubs)} stubs)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
