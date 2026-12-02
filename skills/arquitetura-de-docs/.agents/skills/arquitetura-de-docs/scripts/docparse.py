"""Parsing shared by doc_links.py and doc_conserve.py.

Markdown, Org, and HTML notes: which lines are code, which blocks are text,
the headings and the anchors a forge derives from them, and the references a
note makes to other files, in both forms: links ([text](path#anchor),
[[file:path::*Heading][text]], href="path#id") and written paths
(`docs/x.md`, =docs/x.org=, a bare docs/x.md in prose, or a bare file name
such as notas1.md in a list). Standard library only.
"""
import re
from collections import Counter
from dataclasses import dataclass

DOC_EXTS = (".md", ".markdown", ".org", ".html", ".htm")
TEXT_EXTS = DOC_EXTS + (".txt", ".rst", ".tex", ".bib", ".adoc")
_EXTS = r"md|markdown|org|txt|rst|tex|bib|adoc|py|sh|js|ts|json|ya?ml|toml|html?|pdf|csv|tsv|png|svg|jpe?g"
_DOC_EXT = r"md|markdown|org|html?"

# A fence may be indented, as inside a list item.
FENCE_MD = re.compile(r"^\s*(`{3,}|~{3,})")
BEGIN_ORG = re.compile(r"^\s*#\+begin_\w+", re.I)
END_ORG = re.compile(r"^\s*#\+end_\w+", re.I)

# The closing #s of an ATX heading need a space before them: "# C#" keeps its #.
MD_HEADING = re.compile(r"^\s{0,3}(#{1,6})\s+(.*?)(?:\s+#+)?\s*$")
SETEXT = re.compile(r"^\s{0,3}(=+|-+)\s*$")
ORG_HEADING = re.compile(r"^(\*+)\s+(.*?)\s*$")
ORG_TAGS = re.compile(r"\s+:[\w@#%:]+:\s*$")
ORG_KEYWORD = re.compile(r"^(?:TODO|DONE|NEXT|WAIT|WAITING|HOLD|CANCELED|CANCELLED)\s+")
ORG_CUSTOM_ID = re.compile(r"^\s*:CUSTOM_ID:\s*(\S+)", re.I)
HTML_ID = re.compile(r"<[a-zA-Z][^>]*?\s(?:id|name)\s*=\s*[\"']([^\"']+)[\"']")
HTML_HEADING = re.compile(r"<h([1-6])\b[^>]*>(.*?)</h\1\s*>", re.I | re.S)
HTML_REF = re.compile(r"\s(?:href|src)\s*=\s*[\"']([^\"']+)[\"']", re.I)
# What a page shows as code, or a comment, is not a link the reader follows;
# only the content is blanked, so <script src="..."> is still checked.
HTML_CODE = re.compile(r"(<(pre|code|script|style|textarea)\b[^>]*>)(.*?)(</\2\s*>)|<!--.*?-->",
                       re.I | re.S)
# In MD_LINK and MD_REFDEF the destination is group 1 when written in <...>
# (it may hold spaces), else group 2.
MD_LINK = re.compile(
    r"!?\[(?:[^\[\]]|\[[^\[\]]*\])*\]\(\s*(?:<([^<>\n]+)>|([^()\s<>]+(?:\([^()\s]*\))?))"
    r"(?:\s+(?:\"[^\"]*\"|'[^']*'))?\s*\)")
# A reference definition; [^1]: is a footnote, not a link.
MD_REFDEF = re.compile(r"^\s{0,3}\[(?!\^)[^\]]+\]:\s*(?:<([^<>\n]+)>|(\S+))(?:\s|$)", re.M)
ORG_LINK = re.compile(r"\[\[([^\[\]]+)\](?:\[[^\]]*\])?\]")
CODE_SPAN = re.compile(r"`([^`\n]+)`")
ORG_VERBATIM = re.compile(r"(?<![\w=~])([=~])([^\s=~](?:[^\n]*?[^\s])?)\1(?![\w=~])")
_NOT_AFTER = r"(?<![\w/.\-:=~`])"
BARE_PATH = re.compile(
    rf"{_NOT_AFTER}((?:\.{{1,2}}/)?(?:[\w.@+-]+/)+[\w.@+-]+\.(?:{_DOC_EXT}))"
    r"(#[\w-]+)?(?![\w/#-]|\.\w)")  # no backing into the anchor
# A file name with no folder: a reference only if it names an existing file.
BARE_NAME = re.compile(rf"{_NOT_AFTER}([\w@+-][\w.@+-]*\.(?:{_DOC_EXT}))(?![\w/]|\.\w)")
PATH_LIKE = re.compile(
    rf"^(?:\.{{1,2}}/)?[\w.@+-]+(?:/[\w.@+-]+)*/?(?:\.(?:{_EXTS}))?(?:#[\w.-]*)?$")
SCHEME = re.compile(r"^[a-zA-Z][a-zA-Z0-9+.-]*:")

# A line that carries structure of its own: list item, heading, table row,
# quote, definition, Org keyword, a label ("_Avoid_:", "**Term**:",
# "**Nota:**"), or a setext underline.
STRUCTURAL = re.compile(
    r"^\s*(?:[-*+]\s|\d+[.)]\s|\||#|>|:\s|\*+\s"
    r"|(?:\*\*|__|_|\*)[^*_\n]+(?:\*\*|__|_|\*):"
    r"|(?:\*\*|__)[^*_\n]+:(?:\*\*|__)"
    r"|[=-]{2,}\s*$)")


def is_org(path):
    return str(path).endswith(".org")


def is_html(path):
    return str(path).endswith((".html", ".htm"))


def code_mask(lines):
    """True for each line inside a fenced (```, ~~~) or #+begin_ block, fences included."""
    mask, fence = [], None
    for line in lines:
        if fence is None:
            m = FENCE_MD.match(line)
            if m:
                fence = m.group(1)
            elif BEGIN_ORG.match(line):
                fence = "org"
            mask.append(fence is not None)
            continue
        mask.append(True)
        if fence == "org":
            if END_ORG.match(line):
                fence = None
        else:
            body = line.strip()
            if body and set(body) == {fence[0]} and len(body) >= len(fence):
                fence = None
    return mask


def blocks(lines):
    """(start, end, kind) for each block: a run of code lines, or text between blank lines."""
    mask = code_mask(lines)
    out, i, n = [], 0, len(lines)
    while i < n:
        if mask[i]:
            j = i
            while j < n and mask[j]:
                j += 1
            out.append((i, j, "code"))
            i = j
        elif not lines[i].strip():
            i += 1
        else:
            j = i
            while j < n and not mask[j] and lines[j].strip():
                j += 1
            out.append((i, j, "text"))
            i = j
    return out


def strip_inline(text):
    """Heading or title text as rendered: no link syntax or emphasis; code spans kept as written."""
    parts = re.split(r"(`[^`]*`)", text)
    for i, part in enumerate(parts):
        if i % 2:
            parts[i] = part[1:-1]
            continue
        part = re.sub(r"\[\[[^\]]*\]\[([^\]]*)\]\]", r"\1", part)
        part = re.sub(r"\[\[([^\]]*)\]\]", r"\1", part)
        part = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", part)
        part = re.sub(r"<[^>]+>", "", part)
        part = re.sub(r"[*=~]", "", part)
        parts[i] = re.sub(r"(?<!\w)_|_(?!\w)", "", part)
    return "".join(parts)


def norm_title(text):
    return " ".join(strip_inline(text).split()).casefold()


def github_slug(text):
    """The anchor GitHub derives from a heading (github-slugger): accented letters stay."""
    text = strip_inline(text).strip().lower()
    text = re.sub(r"[^\w\- ]", "", text)
    return text.replace(" ", "-")


def headings(lines, kind):
    """(line index, level, text) of each heading outside code. kind: "md", "org", or "html"."""
    if kind == "html":
        text = "\n".join(lines)
        return [(text.count("\n", 0, m.start()), int(m.group(1)), " ".join(m.group(2).split()))
                for m in HTML_HEADING.finditer(text)]
    out = []
    mask = code_mask(lines)
    for i, line in enumerate(lines):
        if mask[i]:
            continue
        if kind == "org":
            m = ORG_HEADING.match(line)
            if m:
                text = ORG_KEYWORD.sub("", m.group(2))
                text = re.sub(r"^\[#[A-Z]\]\s*", "", ORG_TAGS.sub("", text))
                out.append((i, len(m.group(1)), text))
            continue
        m = MD_HEADING.match(line)
        if m:
            out.append((i, len(m.group(1)), m.group(2)))
        elif (i + 1 < len(lines) and not mask[i + 1] and SETEXT.match(lines[i + 1])
              and line.strip() and not STRUCTURAL.match(line)
              and not line.startswith("    ") and not line.lstrip().startswith("<")
              and (i == 0 or not lines[i - 1].strip())):
            out.append((i, 1 if lines[i + 1].strip()[0] == "=" else 2, line.strip()))
    return out


def kind_of(path):
    return "org" if is_org(path) else "html" if is_html(path) else "md"


def anchors(lines, kind):
    """Every anchor a link may use: forge slugs (with -1, -2 for repeats), ids, CUSTOM_IDs."""
    out = set()
    if kind != "html":
        seen = Counter()
        for _, _, text in headings(lines, kind):
            slug = github_slug(text)
            out.add(slug if not seen[slug] else f"{slug}-{seen[slug]}")
            seen[slug] += 1
    for line in outside_comments_and_fences(lines, kind):
        out.update(HTML_ID.findall(line))
    return out


def outside_comments_and_fences(lines, kind):
    """The lines with HTML comments and (outside HTML) fenced code blanked.

    One pass, so whichever opens first wins: a fence inside a comment opens
    no block, and a <!-- inside a fence opens no comment. An id inside <pre>
    or <code> is kept: it is an element the reader can land on.
    """
    out, fence, comment = [], None, False
    for line in lines:
        if fence is not None:
            body = line.strip()
            if fence == "org":
                if END_ORG.match(line):
                    fence = None
            elif body and set(body) == {fence[0]} and len(body) >= len(fence):
                fence = None
            out.append("")
            continue
        if not comment and kind != "html":
            m = FENCE_MD.match(line)
            if m or BEGIN_ORG.match(line):
                fence = m.group(1) if m else "org"
                out.append("")
                continue
        kept, rest = "", line
        while rest:
            if comment:
                end = rest.find("-->")
                if end < 0:
                    rest = ""
                    break
                rest, comment = rest[end + 3:], False
            start = rest.find("<!--")
            if start < 0:
                kept, rest = kept + rest, ""
            else:
                kept, rest, comment = kept + rest[:start], rest[start + 4:], True
        out.append(kept)
    return out


def custom_ids(lines):
    """The CUSTOM_IDs of an Org file: the only targets of [[file:x.org::#id]]."""
    return {m.group(1) for m in map(ORG_CUSTOM_ID.match, lines) if m}


@dataclass
class Ref:
    line: int      # 1-based
    kind: str      # md-link, md-refdef, org-link, html-link, written, name
    target: str    # as written, anchor included
    path: str      # the path part ("" for an anchor in the same file)
    query: str     # "?v=2", kept apart so it never reaches a file name
    anchor: str    # "#slug", "::*Heading", "::#id", or ""


def blank(text, pattern, group=0):
    """Replace each match (or its GROUP) with spaces, newlines kept, so offsets stay valid."""
    def spaces(m):
        if m.group(group) is None:
            return re.sub(r"[^\n]", " ", m.group(0))
        start, end = m.start(group) - m.start(), m.end(group) - m.start()
        whole = m.group(0)
        return whole[:start] + re.sub(r"[^\n]", " ", whole[start:end]) + whole[end:]
    return pattern.sub(spaces, text)


def line_at(text, offset, first):
    """The 1-based line of OFFSET in TEXT, whose first line is line FIRST."""
    return first + text.count("\n", 0, offset)


def dest(m):
    """The group holding the destination of an MD_LINK or MD_REFDEF match."""
    return 1 if m.group(1) is not None else 2


def split_anchor(target, org_style):
    """(path, query, anchor) of a link target."""
    if org_style and "::" in target:
        path, _, search = target.partition("::")
        return path, "", "::" + search
    rest, _, frag = target.partition("#")
    path, mark, query = rest.partition("?")
    return path, mark + query, "#" + frag if frag else ""


def external(target):
    """A URL with a scheme, or a protocol-relative one (//host/path): not a file here."""
    return SCHEME.match(target) is not None or target.startswith("//")


def written(token):
    """A code or verbatim token that names a path: has a slash or a known extension."""
    if not PATH_LIKE.match(token) or SCHEME.match(token):
        return False
    return "/" in token or re.search(rf"\.(?:{_EXTS})(?:#|$)", token) is not None


def references(lines, path):
    """Every reference to another file (or to an anchor of this one), outside code blocks."""
    if is_html(path):
        text = blank("\n".join(lines), HTML_CODE, group=3)
        out = []
        for m in HTML_REF.finditer(text):
            target = m.group(1)
            if not external(target):
                p, q, a = split_anchor(target, False)
                out.append(Ref(line_at(text, m.start(), 1), "html-link", target, p, q, a))
        return out
    org = is_org(path)
    markdown = str(path).endswith((".md", ".markdown"))
    out = []
    for start, end, kind in blocks(lines):
        if kind != "text":
            continue
        text = "\n".join(lines[start:end])
        spans = [CODE_SPAN] + ([ORG_VERBATIM] if org else [])
        for pat in spans:
            grp = 2 if pat is ORG_VERBATIM else 1
            for m in pat.finditer(text):
                token = m.group(grp)
                if written(token):
                    p, q, a = split_anchor(token, False)
                    out.append(Ref(line_at(text, m.start(), start + 1), "written", token, p, q, a))
        scan = text
        for pat in spans:
            scan = blank(scan, pat)
        if markdown:
            for pat, kind in ((MD_LINK, "md-link"), (MD_REFDEF, "md-refdef")):
                for m in pat.finditer(scan):
                    target = m.group(dest(m))
                    if not external(target):
                        p, q, a = split_anchor(target, False)
                        out.append(Ref(line_at(scan, m.start(), start + 1), kind, target, p, q, a))
            scan = blank(blank(scan, MD_LINK), MD_REFDEF)
        if org:
            for m in ORG_LINK.finditer(scan):
                target = m.group(1)
                if target.startswith("file:"):
                    p, q, a = split_anchor(target[5:], True)
                elif target.startswith(("*", "#")):
                    p, q, a = "", "", "::" + target
                elif SCHEME.match(target) or not written(target.split("::")[0]):
                    continue
                else:
                    p, q, a = split_anchor(target, True)
                out.append(Ref(line_at(scan, m.start(), start + 1), "org-link", target, p, q, a))
            scan = blank(scan, ORG_LINK)
        for m in BARE_PATH.finditer(scan):
            out.append(Ref(line_at(scan, m.start(), start + 1), "written", m.group(0),
                           m.group(1), "", m.group(2) or ""))
        scan = blank(scan, BARE_PATH)
        for m in BARE_NAME.finditer(scan):
            out.append(Ref(line_at(scan, m.start(), start + 1), "name", m.group(1), m.group(1), "", ""))
    return out


def link_free(text, names=frozenset()):
    """The text with link targets and written paths replaced by a placeholder.

    A bare file name counts as a link only when it is in NAMES (the notes
    being moved), so a changed word that merely ends in .md is still a change.
    An external URL is kept: a move never changes it.
    """
    def drop_target(m):
        if external(m.group(dest(m))):
            return m.group(0)
        return m.group(0)[:m.start(dest(m)) - m.start()] + m.group(0)[m.end(dest(m)) - m.start():]

    for pat in (MD_LINK, MD_REFDEF):
        text = pat.sub(drop_target, text)
    text = re.sub(r"\[\[file:[^\]]*\]", "[[file:]", text)
    text = CODE_SPAN.sub(lambda m: "`<path>`" if written(m.group(1)) else m.group(0), text)
    text = ORG_VERBATIM.sub(
        lambda m: m.group(1) + "<path>" + m.group(1) if written(m.group(2)) else m.group(0), text)
    text = BARE_PATH.sub("<path>", text)
    return BARE_NAME.sub(lambda m: "<path>" if m.group(1) in names else m.group(0), text)
