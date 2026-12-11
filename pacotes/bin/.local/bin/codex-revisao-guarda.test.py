#!/usr/bin/env python3
"""Testes do codex-revisao-guarda, com o JSON de entrada e o código de saída
do hook PreToolUse do Codex:

    python3 -B pacotes/bin/.local/bin/codex-revisao-guarda.test.py

CODEX_REVISAO_GUARDA_SCRIPT troca o script conferido, para a cópia
sabotada; ponha a cópia numa pasta com um link para o
claude-revisao-guarda, que ela acha ao lado de si. CODEX_HOOKS_JSON
troca o hooks.json do pacote codex que a suíte confere.
"""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

BIN = Path(__file__).resolve().parent
SCRIPT = Path(os.environ.get("CODEX_REVISAO_GUARDA_SCRIPT",
                             BIN / "codex-revisao-guarda"))
# O caminho inteiro, como o repositório o escreve, para o
# scripts/testes-da-revisao achar esta suíte quando só o hooks.json muda.
CONFIG = Path(os.environ.get("CODEX_HOOKS_JSON",
                             BIN.parents[3] / "pacotes/codex/.codex/hooks.json"))
GIT = ["git", "-c", "core.hooksPath=/dev/null", "-c", "user.name=Teste",
       "-c", "user.email=teste@localhost", "-c", "commit.gpgSign=false"]


class Guarda(unittest.TestCase):
    def setUp(self):
        temporaria = tempfile.TemporaryDirectory()
        self.addCleanup(temporaria.cleanup)
        self.pasta = Path(temporaria.name)
        self.env = {**os.environ, "GIT_CONFIG_GLOBAL": os.devnull,
                    "GIT_CONFIG_NOSYSTEM": "1"}

    def roda(self, comando, cwd=None, ferramenta="Bash", script=SCRIPT):
        dados = {"hook_event_name": "PreToolUse", "session_id": "sessao-de-teste",
                 "turn_id": "turno-de-teste", "cwd": str(cwd or self.pasta),
                 "tool_name": ferramenta, "tool_input": {"command": comando}}
        return subprocess.run([sys.executable, "-I", str(script)],
                              input=json.dumps(dados), capture_output=True,
                              text=True, env=self.env)

    def test_o_hooks_json_chama_so_este_guarda_e_so_no_bash(self):
        regras = json.loads(CONFIG.read_text())["hooks"]
        self.assertEqual(list(regras), ["PreToolUse"])
        comandos = [(r.get("matcher"), h["command"]) for r in regras["PreToolUse"]
                    for h in r["hooks"]]
        self.assertEqual(comandos, [
            ("^Bash$", 'python3 "$HOME/.local/bin/codex-revisao-guarda"')])

    def test_recusa_tirar_do_main_o_checkout_principal_e_nao_a_worktree(self):
        principal, trabalho = self.pasta / "repo", self.pasta / "trabalho"
        subprocess.run([*GIT, "init", "-q", "-b", "main", str(principal)],
                       check=True, env=self.env)
        subprocess.run([*GIT, "commit", "-qm", "Base", "--allow-empty"],
                       cwd=principal, check=True, env=self.env)
        subprocess.run([*GIT, "worktree", "add", "-qb", "trabalho", str(trabalho)],
                       cwd=principal, check=True, env=self.env)
        for pasta, esperado in [(principal, 2), (trabalho, 0)]:
            with self.subTest(pasta=pasta):
                p = self.roda("git switch -c tarefa", pasta)
                self.assertEqual(p.returncode, esperado, p.stderr)
        p = self.roda("git switch -c tarefa", principal)
        self.assertIn("checkout principal", p.stderr)
        self.assertEqual(p.stdout, "")
        self.assertEqual(self.roda("git status", principal).returncode, 0)

    def test_recusa_pular_os_hooks(self):
        p = self.roda("git commit --no-verify -m x")
        self.assertEqual(p.returncode, 2, p.stderr)
        self.assertIn("--no-verify", p.stderr)

    def test_o_que_pede_o_aprovo_vira_recusa_que_manda_ao_terminal(self):
        p = self.roda('git revisao excecao -m "motivo"')
        self.assertEqual(p.returncode, 2, p.stderr)
        self.assertIn("terminal", p.stderr)

    def test_o_comando_que_o_guarda_deixa_passa_calado(self):
        p = self.roda("git status")
        self.assertEqual((p.returncode, p.stdout, p.stderr), (0, "", ""))

    def test_outra_ferramenta_passa_calada(self):
        p = self.roda("git commit --no-verify", ferramenta="apply_patch")
        self.assertEqual((p.returncode, p.stdout, p.stderr), (0, "", ""))

    def test_sem_o_guarda_ao_lado_recusa(self):
        copia = self.pasta / "codex-revisao-guarda"
        shutil.copy(SCRIPT, copia)
        p = self.roda("git status", script=copia)
        self.assertEqual(p.returncode, 2, p.stderr)
        self.assertIn("não pôde conferir", p.stderr)

    def test_pelo_link_acha_o_guarda_ao_lado_do_script(self):
        link = self.pasta / "codex-revisao-guarda"
        link.symlink_to(SCRIPT.resolve())
        p = self.roda("git commit --no-verify -m x", script=link)
        self.assertEqual(p.returncode, 2, p.stderr)
        self.assertIn("--no-verify", p.stderr)

    def test_entrada_que_nao_e_json_recusa(self):
        p = subprocess.run([sys.executable, "-I", str(SCRIPT)], input="{",
                           capture_output=True, text=True, env=self.env)
        self.assertEqual(p.returncode, 2, p.stderr)


if __name__ == "__main__":
    unittest.main()
