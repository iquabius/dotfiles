#!/usr/bin/env python3
"""Prove that a move, split, merge, or reflow of notes kept every line.

    doc_conserve.py --old A.md B.md --new C.md D.md [--rev REV]
                    [--unit line|para] [--ignore-links] [--allow REGEX ...]
                    [--allow-missing REGEX ...] [--allow-rewrap] [--no-hygiene]

The old files are read from git at REV (default HEAD; "-" reads them from
the working tree), the new ones from the working tree. Blank lines aside,
every unit of the old files must appear in the new ones as many times as
before. Reported:

- missing: in the old files more times than in the new ones (lost, or
  changed in a way the plan did not declare), except units matching
  --allow-missing (an old heading that a retitle replaced, a line the plan
  removes);
- added: in the new files more times than in the old ones (a duplicated
  title, a repeated fragment, new text), except units matching --allow;
- rewrapped (para mode): a paragraph whose words did not change but whose
  line breaks did; a reflow must touch only paragraphs that changed;
- hygiene: more double blank lines, trailing spaces, or files without a
  final newline than before.

Units. "line" (default) compares lines with trailing spaces stripped: use it
for a move or a split with no reflow. "para" compares paragraphs with each
run of spaces and line breaks collapsed into one space, so a reflow passes
and a lost, added, or joined word does not; each heading is a unit of its
own, a code block is compared as it is, byte for byte, and a line that
carries structure (list item, table row, a label such as "_Avoid_:", a
setext underline) keeps a mark, so joining it to the line before is
caught; a table row that starts with "|" is marked at its end too, so
splitting it is caught. --allow and --allow-missing declare a unit only
when every one of its lines matches.

--ignore-links drops the targets of Markdown links and Org file: links
and replaces written paths with a placeholder before comparing, for the
commit that moves notes and swaps their paths. The target of a Markdown
link that is an external URL (with a scheme, or starting with //) is
kept: the swap is of relative and written paths, and an absolute URL to
a moved note is declared with --allow. Run doc_links.py afterwards to
prove the new targets resolve. Exit 1 on any finding. Standard library
only.
"""
import argparse
import os
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import docparse as dp  # noqa: E402

# Prefix of a code block's key, so it never equals a paragraph's; a code
# block is compared byte for byte, so it can never count as rewrapped.
CODE = "\x00code\x00"
TABLE_ROW = re.compile(r"^\s*\|")


def repo_root():
    """The repository root, resolved; read as bytes, so a name that ends in
    a space keeps it."""
    r = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True)
    if r.returncode:
        sys.exit(f"doc_conserve: {r.stderr.decode().strip()}")
    top = r.stdout[:-1] if r.stdout.endswith(b"\n") else r.stdout
    return os.path.realpath(os.fsdecode(top))


def in_repo(path, root):
    """PATH from the repository root, with the folders inside it as written.

    The first folder of the path as given, from the top, that resolves to
    the root is the root: an absolute path through a symlinked folder (the
    macOS $TMPDIR, under /var, a link to /private/var) still gets there,
    and a folder of the repository that is now a link to where it moved
    (the root included) keeps the name git knows at REV, which resolving
    the whole path would swap. None when no folder is the root.
    """
    parts = Path(os.path.abspath(path)).parts
    for i in range(1, len(parts)):
        if os.path.realpath(os.path.join(*parts[:i])) == root:
            return "/".join(parts[i:])
    return None


def read_old(path, rev, root):
    if rev == "-":
        return Path(path).read_text(encoding="utf-8")
    rel = in_repo(path, root)
    if rel is None:
        sys.exit(f"doc_conserve: cannot read {path}: outside the repository")
    spec = f"{rev}:{rel}"
    try:
        return subprocess.run(["git", "show", spec], capture_output=True,
                              check=True).stdout.decode("utf-8")
    except subprocess.CalledProcessError as e:
        sys.exit(f"doc_conserve: cannot read {spec}: {e.stderr.decode().strip()}")


def pieces(lines, name):
    """(start, end, kind) per para-mode unit: blocks, with each heading a unit of its own."""
    heads = {}
    for i, _, _ in dp.headings(lines, dp.kind_of(name)):
        one_line = dp.MD_HEADING.match(lines[i]) or (dp.is_org(name) and dp.ORG_HEADING.match(lines[i]))
        heads[i] = 1 if one_line else 2  # a setext heading and its underline
    for start, end, kind in dp.blocks(lines):
        if kind == "code":
            yield start, end, kind
            continue
        i = start
        while i < end:
            if i in heads:
                yield i, min(i + heads[i], end), kind
                i += heads[i]
                continue
            j = i + 1
            while j < end and j not in heads:
                j += 1
            yield i, j, kind
            i = j


def units(name, text, mode, ignore_links, names=frozenset()):
    """(key, full, raw, line, name) per unit. key is compared; full keeps the links."""
    lines = text.splitlines()
    out = []
    if mode == "line":
        for i, line in enumerate(lines):
            raw = line.rstrip()
            if raw:
                key = dp.link_free(raw, names) if ignore_links else raw
                out.append((key, raw, raw, i + 1, name))
        return out
    for start, end, kind in pieces(lines, name):
        chunk = [ln.rstrip() for ln in lines[start:end]]
        raw = "\n".join(chunk)
        if kind == "code":
            full = key = CODE + raw
        else:
            # A table row also marks its end: it is one line, so splitting
            # it is caught as joining is.
            marked = "\n".join(("¶" if j and dp.STRUCTURAL.match(ln) else "") + ln
                               + ("¶" if TABLE_ROW.match(ln) else "")
                               for j, ln in enumerate(chunk))
            full = " ".join(marked.split())
            key = " ".join(dp.link_free(marked, names).split()) if ignore_links else full
        out.append((key, full, raw, start + 1, name))
    return out


def hygiene(name, text):
    """(kind, where) for each double blank line, trailing space, and missing final newline."""
    found = []
    lines = text.splitlines()
    mask = dp.code_mask(lines)
    for i, line in enumerate(lines):
        if mask[i]:
            continue
        if line != line.rstrip():
            found.append(("trailing space", f"{name}:{i + 1}"))
        if i and not line.strip() and not lines[i - 1].strip() and not mask[i - 1]:
            found.append(("double blank line", f"{name}:{i + 1}"))
    if text and not text.endswith("\n"):
        found.append(("no final newline", name))
    return found


def show(unit):
    _, _, raw, line, name = unit
    first = raw.splitlines()[0]
    more = " …" if "\n" in raw else ""
    return f"{name}:{line}: {first[:120]}{more}"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--old", nargs="+", required=True, help="the notes before")
    ap.add_argument("--new", nargs="+", required=True, help="the notes after")
    ap.add_argument("--rev", default="HEAD", help='git revision of the old notes; "-" = working tree')
    ap.add_argument("--unit", choices=("line", "para"), default="line")
    ap.add_argument("--ignore-links", action="store_true")
    ap.add_argument("--allow", action="append", default=[], metavar="REGEX",
                    help="an added unit matching this is declared new (repeatable)")
    ap.add_argument("--allow-missing", action="append", default=[], metavar="REGEX",
                    help="a missing unit matching this is declared removed (repeatable)")
    ap.add_argument("--allow-rewrap", action="store_true")
    ap.add_argument("--no-hygiene", action="store_true")
    args = ap.parse_args(argv)

    root = repo_root() if args.rev != "-" else None
    old_text = {p: read_old(p, args.rev, root) for p in args.old}
    new_text = {p: Path(p).read_text(encoding="utf-8") for p in args.new}
    # The file names a bare-name reference may swap: the notes on both sides.
    names = {Path(p).name for p in args.old + args.new}
    old = [u for p, t in old_text.items() for u in units(p, t, args.unit, args.ignore_links, names)]
    new = [u for p, t in new_text.items() for u in units(p, t, args.unit, args.ignore_links, names)]
    allow = [re.compile(a) for a in args.allow]
    drop = [re.compile(a) for a in args.allow_missing]

    def declared(unit, patterns):
        """Every line of the unit matches one of the patterns: a declared line, not a hidden loss."""
        return bool(patterns) and all(any(p.search(ln) for p in patterns)
                                      for ln in unit[2].splitlines() if ln.strip())

    old_count, new_count = Counter(u[0] for u in old), Counter(u[0] for u in new)
    missing, added, seen = [], [], Counter()
    for u in old:
        seen[u[0]] += 1
        if seen[u[0]] > new_count[u[0]] and not declared(u, drop):
            missing.append(u)
    seen = Counter()
    for u in new:
        seen[u[0]] += 1
        if seen[u[0]] > old_count[u[0]] and not declared(u, allow):
            added.append(u)

    rewrapped = []
    if args.unit == "para" and not args.allow_rewrap:
        old_full = {u[1] for u in old}
        old_raw = {u[2] for u in old}
        rewrapped = [u for u in new if u[1] in old_full and u[2] not in old_raw]

    worse = []
    if not args.no_hygiene:
        before = Counter(k for p, t in old_text.items() for k, _ in hygiene(p, t))
        after = [h for p, t in new_text.items() for h in hygiene(p, t)]
        now = Counter(k for k, _ in after)
        worse = [h for h in after if now[h[0]] > before[h[0]]]

    print(f"{len(old)} units before, {len(new)} after ({args.unit} mode"
          f"{', links ignored' if args.ignore_links else ''})")
    for title, items, fmt in (("Missing", missing, show), ("Added", added, show),
                              ("Rewrapped without a change of text", rewrapped, show),
                              ("Hygiene, worse than before", worse, lambda h: f"{h[1]}: {h[0]}")):
        print(f"\n== {title} ({len(items)}) ==")
        for item in items:
            print(fmt(item))
    ok = not (missing or added or rewrapped or worse)
    print("\n== Result ==\n" + ("conserved" if ok else "NOT conserved"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
