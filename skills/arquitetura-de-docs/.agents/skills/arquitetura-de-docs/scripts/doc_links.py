#!/usr/bin/env python3
"""Inventory and link check of a docs tree, links taken in both forms.

    doc_links.py check ROOT [ROOT ...] [--repo DIR]
    doc_links.py refs PATH [--to NEW] [--repo DIR]

check: the Markdown, Org, and HTML files under each ROOT, with their title, size,
and the references in and out; links and written paths that do not resolve
(file, anchor, or section title); references to a section by number;
numbered headings; orphans (files nothing else names); folders with notes
and no entry page. Incoming references are searched in every text file of
the repository; a ROOT git ignores (a built site) is read from disk. Exit 1
when a reference from or into ROOT is broken, 2 when ROOT holds no note.

refs: every reference to PATH in the repository, in both forms (relative
link and written path), plus plain mentions of its repository path; with
--to, what each one becomes after PATH moves to NEW, including PATH's own
relative links.

Section references by title are read from prose such as
`docs/x.md`, section "Title" (also "sections", "seção", "seções"); with no
path right before the keyword, the title is looked up in the same file and
a miss is only a warning. Anchors follow GitHub's rule. Standard library
only.
"""
import argparse
import os
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path
from urllib.parse import quote, unquote

sys.path.insert(0, str(Path(__file__).resolve().parent))

import docparse as dp  # noqa: E402

TITLE_REF = re.compile(
    r"(?i)(?<!\w)(?:se[cç]ç?(?:ão|ões)|sections?)\s+"
    r"((?:[\"“][^\"”]{1,200}[\"”](?:\s*,\s*|\s+(?:e|and|or|ou)\s+)?)+)")
QUOTED = re.compile(r"[\"“]([^\"”]+)[\"”]")
PATH_BEFORE = re.compile(
    r"(?:`([^`\n]+)`|\]\(([^)\s]+)\)|\[\[file:([^\]]+)\](?:\[[^\]]*\])?\]"
    r"|(?<![\w=])=([^=\n]+)=|((?:[\w.@+-]+/)+[\w.@+-]+\.(?:md|markdown|org|html?)))"
    r"\s*,?\s*(?:(?:a|as|na|nas|em|in|in\s+the|the)\s+)?$", re.I)
BY_NUMBER = re.compile(
    r"(?i)(?<!\w)(?:(?:se[cç]ç?(?:ão|ões)|sections?|§)\s*\d+(?:\.\d+)*"
    r"|(?:see|ver|veja|vide)\s+(?:above|below|acima|abaixo))(?!\w)")
NUMBERED = re.compile(r"^\d+(?:\.\d+)*[.)]?\s")
ENTRY_NAMES = {"readme.md", "readme.org", "readme.markdown",
               "index.md", "index.org", "index.html", "index.htm"}


def walk(repo, top):
    """Every file under TOP, relative to REPO, skipping hidden folders and node_modules."""
    names = []
    for here, dirs, files in os.walk(top):
        dirs[:] = [d for d in dirs if not d.startswith(".") and d != "node_modules"]
        names += [os.path.relpath(os.path.join(here, f), repo) for f in files]
    return names


def repo_files(repo, roots=()):
    """Text files of the repository: tracked and untracked-not-ignored, as they exist now.

    A ROOT git lists nothing under (a built site in _site/ or public/, which
    is usually ignored) is walked on disk, so its pages are checked too.
    """
    try:
        out = subprocess.run(
            ["git", "-C", str(repo), "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
            capture_output=True, check=True).stdout.decode()
        names = [n for n in out.split("\0") if n]
    except (OSError, subprocess.CalledProcessError):
        names = walk(repo, repo)
    for root in roots:
        inside = Repo.relative(Path(repo), Path(repo) / root) is not None
        if inside and not any(under(n, [root]) for n in names):
            names += walk(repo, Path(repo) / root)
    return sorted({Path(n).as_posix() for n in names
                   if n.endswith(dp.TEXT_EXTS) and (Path(repo) / n).is_file()})


class Repo:
    def __init__(self, root, roots=()):
        self.root = Path(root).resolve()
        self.files = repo_files(self.root, roots)
        self._lines = {}

    def lines(self, rel):
        if rel not in self._lines:
            try:
                text = (self.root / rel).read_text(encoding="utf-8", errors="replace")
            except OSError:
                text = ""
            self._lines[rel] = text.splitlines()
        return self._lines[rel]

    @staticmethod
    def relative(root, path):
        """PATH relative to ROOT, or None outside it."""
        try:
            return Path(os.path.normpath(path)).relative_to(root).as_posix()
        except ValueError:
            return None

    def rel(self, path):
        """Repository-relative form of an absolute path, or None outside the repository."""
        return self.relative(self.root, path)

    def resolve(self, src, ref):
        """Repository path a reference points to (may not exist), or None if outside."""
        if not ref.path:
            return src
        path = unquote(ref.path)
        if ref.kind == "name":
            # A bare file name counts only when it names a file beside the note.
            here = (self.root / src).parent / path
            return self.rel(here) if here.is_file() else None
        if ref.kind == "written":
            for base in (self.root, (self.root / src).parent):
                cand = os.path.normpath(base / path)
                if os.path.exists(cand):
                    return self.rel(cand)
            return self.rel(self.root / path)
        if path.startswith("/"):
            return self.rel(self.root / path.lstrip("/"))
        return self.rel((self.root / src).parent / path)

    def exists(self, rel):
        return rel is not None and (self.root / rel).exists()


def anchor_ok(repo, target, anchor):
    """None when the anchor resolves or cannot be checked; otherwise the reason."""
    if not anchor or not target.endswith(dp.DOC_EXTS) or not (repo.root / target).is_file():
        return None
    lines, kind = repo.lines(target), dp.kind_of(target)
    if anchor.startswith("#"):
        if kind == "org":
            return None
        frag = unquote(anchor[1:])
        return None if not frag or frag in dp.anchors(lines, kind) else f'no anchor "{frag}"'
    search = anchor[2:]
    if search.startswith("*"):
        found = dp.norm_title(search[1:]) in heading_titles(repo, target)
        return None if found else f'no heading "{search[1:]}"'
    if search.startswith("#"):
        return None if search[1:] in dp.custom_ids(lines) else f'no CUSTOM_ID "{search[1:]}"'
    return None


def heading_titles(repo, rel):
    """Normalized heading texts, each also without a trailing parenthesis ("Kiss 2014 (`kiss2014`)")."""
    out = set()
    for _, _, text in dp.headings(repo.lines(rel), dp.kind_of(rel)):
        out.add(dp.norm_title(text))
        out.add(dp.norm_title(re.sub(r"\s*\([^()]*\)\s*$", "", text)))
    return out


def title_refs(repo, src):
    """(line, target or None when implicit, title, found) for each section-by-title reference."""
    lines = repo.lines(src)
    out = []
    for start, end, kind in dp.blocks(lines):
        if kind != "text":
            continue
        text = "\n".join(lines[start:end])
        for m in TITLE_REF.finditer(text):
            before = PATH_BEFORE.search(text[max(0, m.start() - 300):m.start()])
            target = None
            if before:
                written = before.group(1) or before.group(4) or before.group(5)
                linked = before.group(2) or before.group(3)
                if written:
                    ref = dp.Ref(0, "written", written, *dp.split_anchor(written, False))
                else:
                    ref = dp.Ref(0, "md-link", linked, *dp.split_anchor(linked, "::" in linked))
                target = repo.resolve(src, ref)
                if target is None or not target.endswith(dp.DOC_EXTS) or not repo.exists(target):
                    continue
            where = target or src
            titles = heading_titles(repo, where)
            line = dp.line_at(text, m.start(), start + 1)
            for q in QUOTED.finditer(m.group(1)):
                out.append((line, target, " ".join(q.group(1).split()),
                            dp.norm_title(q.group(1)) in titles))
    return out


def under(rel, roots):
    return any(r == "" or rel == r or rel.startswith(r.rstrip("/") + "/") for r in roots)


def check(repo, roots):
    docs = [f for f in repo.files if f.endswith(dp.DOC_EXTS) and under(f, roots)]
    if not docs:
        print(f"doc_links: no Markdown, Org, or HTML file under {', '.join(roots) or '.'}",
              file=sys.stderr)
        return 2
    incoming = defaultdict(set)
    outgoing = defaultdict(int)
    broken, missing_written, titles_bad, titles_warn = [], [], [], []
    for src in repo.files:
        in_scope = under(src, roots)
        for ref in dp.references(repo.lines(src), src):
            target = repo.resolve(src, ref)
            if target is not None and target != src:
                incoming[target].add(src)
            if in_scope:
                outgoing[src] += 1
            if not (in_scope or (target and under(target, roots))):
                continue
            if not repo.exists(target):
                if ref.kind == "name":
                    continue
                if ref.kind == "written":
                    # A bare file name (`refs.bib`) names a file whose folder the
                    # sentence gives; only a path with a folder is checked.
                    if in_scope and "/" in ref.path and not ref.path.startswith("@"):
                        missing_written.append(f"{src}:{ref.line}: {ref.target}")
                else:
                    broken.append(f"{src}:{ref.line}: {ref.kind} -> {ref.target}: no such file")
                continue
            why = anchor_ok(repo, target, ref.anchor)
            if why:
                broken.append(f"{src}:{ref.line}: {ref.kind} -> {ref.target}: {why}")
        for line, target, title, found in title_refs(repo, src):
            if found or not (in_scope or (target and under(target, roots))):
                continue
            if target:
                titles_bad.append(f'{src}:{line}: {target}, section "{title}": no such heading')
            elif in_scope:
                titles_warn.append(f'{src}:{line}: section "{title}": not a heading of this file '
                                   "(no path right before; check by hand)")

    by_number, numbered = [], []
    for src in docs:
        lines = repo.lines(src)
        for start, end, kind in dp.blocks(lines):
            if kind != "text":
                continue
            text = "\n".join(lines[start:end])
            for m in BY_NUMBER.finditer(text):
                line = dp.line_at(text, m.start(), start + 1)
                by_number.append(f"{src}:{line}: {' '.join(m.group(0).split())}")
        for i, _, text in dp.headings(lines, dp.kind_of(src)):
            if NUMBERED.match(text):
                numbered.append(f"{src}:{i + 1}: {text}")

    orphans = [f for f in docs
               if Path(f).name.lower() not in ENTRY_NAMES and not (incoming[f] - {f})]
    folders = defaultdict(list)
    for f in docs:
        folders[str(Path(f).parent)].append(Path(f).name.lower())
    no_entry = [d for d, names in sorted(folders.items())
                if len(names) >= 2 and not ENTRY_NAMES & set(names)]

    print(f"== Files ({len(docs)}) ==")
    for f in docs:
        lines = repo.lines(f)
        hs = dp.headings(lines, dp.kind_of(f))
        title = next((ln.split(":", 1)[1].strip() for ln in lines[:10]
                      if ln.lower().startswith("#+title:")), hs[0][2] if hs else "")
        print(f'{f}  {len(lines)} lines  {len(hs)} headings  out {outgoing[f]}  '
              f'in {len(incoming[f] - {f})}  "{title}"')
    sections = [
        ("Broken links", broken),
        ("Section titles not found", titles_bad),
        ("Section titles to check by hand", titles_warn),
        ("Written paths not found (may be examples or outside the repository)", missing_written),
        ("References by number or position", by_number),
        ("Numbered headings", numbered),
        ("Orphans (nothing else names them)", orphans),
        ("Folders with notes and no entry page", no_entry),
    ]
    for name, items in sections:
        print(f"\n== {name} ({len(items)}) ==")
        for item in items:
            print(item)
    print("\n== Summary ==")
    print(", ".join(f"{name.split(' (')[0].lower()}: {len(items)}" for name, items in sections))
    return 1 if broken or titles_bad else 0


def refs(repo, path, new):
    path = repo.rel(Path.cwd() / path) or path
    if new:
        new = repo.rel(Path.cwd() / new) or new
    print(f"== References to {path} ==")
    seen, names = set(), []
    for src in repo.files:
        for ref in dp.references(repo.lines(src), src):
            if src == path and ref.path == "":
                continue
            if repo.resolve(src, ref) != path:
                continue
            seen.add((src, ref.line))
            if ref.kind == "name":
                names.append(f"{src}:{ref.line}: {ref.target}")
                continue
            line = f"{src}:{ref.line}: {ref.kind}: {ref.target}"
            if new:
                line += f"  =>  {rewrite(repo, src, ref, path, new)}"
            print(line)
    if names:
        print(f"\n== File names in prose that name {path} (change by hand if its name changes) ==")
        print("\n".join(names))
    mentions = [(src, i + 1) for src in repo.files
                for i, text in enumerate(repo.lines(src)) if path in text]
    rest = [m for m in mentions if m not in seen]
    if rest:
        print(f"\n== Other lines that mention {path} (check by hand) ==")
        for src, n in rest:
            print(f"{src}:{n}: {repo.lines(src)[n - 1].strip()[:120]}")
    if new and path.endswith(dp.DOC_EXTS) and (repo.root / path).is_file():
        print(f"\n== Relative links inside {path} that change when it moves to {new} ==")
        for ref in dp.references(repo.lines(path), path):
            if ref.kind in ("written", "name") or not ref.path or ref.path.startswith("/"):
                continue
            target = repo.resolve(path, ref)
            if target is None or target == path:  # a link to itself is in the list above
                continue
            moved = Path(os.path.relpath(repo.root / target, (repo.root / new).parent)).as_posix()
            if moved != unquote(ref.path):
                print(f"{path}:{ref.line}: {ref.target}  =>  {encoded(moved, ref)}{ref.query}{ref.anchor}")
    return 0


def rewrite(repo, src, ref, path, new):
    """The reference's new text once PATH moves to NEW (and SRC, if it is PATH, with it)."""
    return encoded(moved_path(repo, src, ref, path, new), ref) + ref.query + ref.anchor


def encoded(path, ref):
    """PATH written the way REF writes its own: %20 where it used escapes, or where a
    space would end a bare link; as is in a written path and inside <...>."""
    if ref.kind in ("written", "name") or (" " in ref.path and "%" not in ref.path):
        return path
    return quote(path, safe="/") if "%" in ref.path or " " in path else path


def moved_path(repo, src, ref, path, new):
    if ref.kind == "written":
        as_written = os.path.normpath(repo.root / unquote(ref.path))
        if as_written == os.path.normpath(repo.root / path):  # written from the root
            return new
    if ref.path.startswith("/"):
        return "/" + new
    home = new if src == path else src
    moved = os.path.relpath(repo.root / new, (repo.root / home).parent)
    return Path(moved).as_posix()


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("check", help="inventory and link check of ROOTs")
    c.add_argument("roots", nargs="+")
    c.add_argument("--repo")
    r = sub.add_parser("refs", help="every reference to PATH, and what it becomes with --to")
    r.add_argument("path")
    r.add_argument("--to")
    r.add_argument("--repo")
    args = ap.parse_args(argv)
    first = args.roots[0] if args.cmd == "check" else args.path
    repo_dir = args.repo
    if not repo_dir:
        start = Path(first).resolve()
        start = start if start.is_dir() else start.parent
        try:
            repo_dir = subprocess.run(["git", "-C", str(start), "rev-parse", "--show-toplevel"],
                                      capture_output=True, text=True, check=True).stdout.strip()
        except (OSError, subprocess.CalledProcessError):
            repo_dir = str(start)
    if args.cmd == "refs":
        return refs(Repo(repo_dir), args.path, args.to)
    roots = []
    for r in args.roots:
        # A root outside the cwd's view of the repository stays as given,
        # read from the repository root (check --repo R docs).
        rel = Repo.relative(Path(repo_dir).resolve(), Path.cwd() / r)
        rel = r if rel is None else rel
        roots.append("" if rel == "." else rel)
    return check(Repo(repo_dir, roots), roots)


if __name__ == "__main__":
    sys.exit(main())
