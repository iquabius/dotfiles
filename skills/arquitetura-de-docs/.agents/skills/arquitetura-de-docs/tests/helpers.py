"""Shared by the suites: loading a script (or a sabotaged copy), a throwaway git
repository, and reading one section of a script's report."""
import contextlib
import importlib.util
import io
import os
import subprocess
import sys
import tempfile
import textwrap
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent / "scripts"


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


# The parser first, so the scripts import this copy: DOCPARSE_SCRIPT points
# the suites at a sabotaged docparse.py.
docparse = _load("docparse", os.environ.get("DOCPARSE_SCRIPT", SCRIPTS / "docparse.py"))


def load(name, env):
    """Script NAME from scripts/, or from the path in the environment variable ENV."""
    return _load(name, os.environ.get(env, SCRIPTS / f"{name}.py"))


def section(out, name):
    """The non-blank lines under the report header '== NAME (n) ==' or '== NAME =='."""
    lines, inside = [], False
    for line in out.splitlines():
        if line.startswith("== "):
            inside = line.startswith(f"== {name} (") or line == f"== {name} =="
            continue
        if inside and line:
            lines.append(line)
    return lines


class Repo:
    def __init__(self):
        # The repository sits one level down, so its parent is private too.
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name) / "repo"
        self.root.mkdir()
        self.git("init", "-q")
        self.git("config", "user.email", "t@example.com")
        self.git("config", "user.name", "t")
        self.git("config", "commit.gpgsign", "false")

    def git(self, *args):
        return subprocess.run(["git", "-C", str(self.root), *args],
                              capture_output=True, text=True, check=True).stdout

    def write(self, rel, text, dedent=True):
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(textwrap.dedent(text) if dedent else text, encoding="utf-8")

    def commit(self):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "x")

    def run(self, main, *argv, cwd=None):
        """(exit code, stdout, stderr) of main(argv), run from CWD (default: the
        repository root)."""
        out, err, back = io.StringIO(), io.StringIO(), os.getcwd()
        os.chdir(cwd or self.root)
        try:
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                code = main(list(argv))
        finally:
            os.chdir(back)
        return code, out.getvalue(), err.getvalue()

    def close(self):
        self._tmp.cleanup()
