#!/usr/bin/env python3
"""Testes do claude-statusline, que lê o JSON da linha de status no stdin:

    python3 -B pacotes/bin/.local/bin/claude-statusline.test.py

CLAUDE_STATUSLINE_SCRIPT troca o script conferido, para a cópia sabotada.
"""
import json
import os
import subprocess
import sys
import unittest
from pathlib import Path

SCRIPT = Path(os.environ.get("CLAUDE_STATUSLINE_SCRIPT",
                             Path(__file__).with_name("claude-statusline")))
AVISO = "fora do padrão"


def linha(entrada):
    p = subprocess.run([sys.executable, "-I", str(SCRIPT)], input=entrada,
                       capture_output=True, text=True)
    return p.returncode, p.stdout, p.stderr


def sessao(modelo_id, nome, esforco=None):
    d = {"model": {"id": modelo_id, "display_name": nome}}
    if esforco is not None:
        d["effort"] = {"level": esforco}
    return json.dumps(d)


class LinhaDeStatus(unittest.TestCase):
    def test_o_padrao_mostra_modelo_e_esforco_sem_aviso(self):
        status, saida, _ = linha(sessao("claude-opus-5-5", "Opus 5.5", "medium"))
        self.assertEqual(status, 0)
        self.assertIn("Opus 5.5", saida)
        self.assertIn("esforço médio", saida)
        self.assertNotIn(AVISO, saida)

    def test_o_opus_alto_nao_avisa(self):
        _, saida, _ = linha(sessao("claude-opus-5-5", "Opus 5.5", "high"))
        self.assertIn("esforço alto", saida)
        self.assertNotIn(AVISO, saida)

    def test_o_fable_esquecido_avisa(self):
        _, saida, _ = linha(sessao("claude-fable-5-1", "Fable 5.1", "high"))
        self.assertIn("Fable 5.1", saida)
        self.assertIn(AVISO, saida)

    def test_o_sonnet_na_sessao_principal_avisa(self):
        _, saida, _ = linha(sessao("claude-sonnet-5-5", "Sonnet 5.5", "medium"))
        self.assertIn(AVISO, saida)

    def test_esforco_fora_do_medio_e_do_alto_avisa(self):
        for nivel, nome in (("low", "baixo"), ("xhigh", "muito alto"), ("max", "máximo")):
            with self.subTest(nivel=nivel):
                _, saida, _ = linha(sessao("claude-opus-5-5", "Opus 5.5", nivel))
                self.assertIn(f"esforço {nome}", saida)
                self.assertIn(AVISO, saida)

    def test_sem_campo_de_esforco_mostra_so_o_modelo(self):
        status, saida, _ = linha(sessao("claude-opus-5-5", "Opus 5.5"))
        self.assertEqual(status, 0)
        self.assertIn("Opus 5.5", saida)
        self.assertNotIn("esforço", saida)

    def test_entrada_quebrada_nao_derruba_a_linha(self):
        status, saida, _ = linha("não é json")
        self.assertEqual(status, 0)
        self.assertIn("?", saida)


if __name__ == "__main__":
    unittest.main()
