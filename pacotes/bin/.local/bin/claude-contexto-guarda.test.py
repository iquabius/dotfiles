#!/usr/bin/env python3
"""Testes do claude-contexto-guarda, que lê o JSON do hook no stdin:

    python3 -B pacotes/bin/.local/bin/claude-contexto-guarda.test.py

CLAUDE_CONTEXTO_GUARDA_SCRIPT troca o script conferido, para a cópia
sabotada.
"""
import importlib.machinery
import json
import os
import subprocess
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

SCRIPT = Path(os.environ.get("CLAUDE_CONTEXTO_GUARDA_SCRIPT",
                             Path(__file__).with_name("claude-contexto-guarda")))
JANELA = 1000


def assistente(tokens, lateral=False, saida=10):
    """A mensagem com `tokens` de entrada; a saída não entra na conta."""
    return {"type": "assistant", "isSidechain": lateral,
            "message": {"usage": {"input_tokens": 1,
                                  "cache_creation_input_tokens": 9,
                                  "cache_read_input_tokens": tokens - 10,
                                  "output_tokens": saida}}}


ORIGEM = "local_0a1b2c3d-0000-4000-8000-000000000001"
NOTA = "/srv/x/.config/Claude/side-session-notes/" + ORIGEM + "/2026-11-17-repasse.md"


def retrato(origem=ORIGEM, tipo="prompt_snapshot"):
    """O anexo com o prompt de sistema que o app dá à sessão aninhada."""
    texto = ("## You are a session started from another session\n\n... Send ONE "
             f"short question with `SendMessage` (`to`: `{origem}`) and end "
             "your turn ...")
    return {"type": "attachment", "isSidechain": False,
            "attachment": {"type": tipo,
                           "systemPrompt": [{"type": "text", "text": texto}]}}


def chamada(tokens, nome, dados, ident="toolu_1", lateral=False):
    """A mensagem do assistente que chama a ferramenta `nome`."""
    d = assistente(tokens, lateral=lateral)
    d["message"]["content"] = [{"type": "tool_use", "id": ident, "name": nome,
                                "input": dados}]
    return d


def nota(tokens=700, caminho=NOTA, ident="toolu_1", nome="Write", **extra):
    return chamada(tokens, nome, {"file_path": caminho, "content": "x"}, ident, **extra)


def aviso(para=ORIGEM, tokens=710, ident="toolu_9"):
    return chamada(tokens, "SendMessage", {"to": para, "message": "Repasse"}, ident)


def fecho(ask=None, ident="toolu_w", tokens=300):
    dados = {"recap": "Pronto."}
    if ask is not None:
        dados["ask"] = ask
    return chamada(tokens, "mcp__ccd_turn__wrap_up", dados, ident)


def pedido(texto="Faça X", **extra):
    """A mensagem que abre um turno; o texto de uma skill vem com isMeta. O
    primeiro pedido da aninhada vem sem origin."""
    return {"type": "user", "isSidechain": False,
            "message": {"role": "user", "content": texto}, **extra}


def do_autor(texto="E agora Y"):
    return pedido(texto, origin={"kind": "human"})


def de_sessao(remetente, texto="Another Claude session sent a message"):
    # O app grava com isMeta a mensagem de outra sessão (a da origem, o
    # relato de um subagente), com o origin.kind "peer" e o remetente.
    return pedido(texto, isMeta=True,
                  origin={"kind": "peer", "from": remetente})


def resultado(ident, erro):
    # Como o Claude Code grava: JSON compacto, com o is_error só na falha.
    bloco = {"tool_use_id": ident, "type": "tool_result", "content": "x"}
    if erro:
        bloco["is_error"] = True
    return json.dumps({"type": "user", "isSidechain": False,
                       "message": {"role": "user", "content": [bloco]}},
                      separators=(",", ":"))


class Guarda(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.base = Path(self.dir.name)
        self.transcricao = self.base / "sessao.jsonl"
        self.env = dict(os.environ, CLAUDE_CONTEXTO_JANELA=str(JANELA),
                        CLAUDE_CONTEXTO_ESTADO=str(self.base / "estado"))

    def escreve(self, *entradas):
        with open(self.transcricao, "w", encoding="utf-8") as f:
            for e in entradas:
                f.write((e if isinstance(e, str) else json.dumps(e, ensure_ascii=False))
                        + "\n")

    def roda(self, evento, ferramenta=None, caminho=None, env=None, dados=None,
             **extra):
        entrada = {"hook_event_name": evento, "session_id": "s1",
                   "transcript_path": str(self.transcricao), **extra}
        if ferramenta:
            entrada["tool_name"] = ferramenta
            # O tool_input em extra vai como veio, para a entrada malformada.
            entrada.setdefault("tool_input",
                               dados or ({"file_path": caminho} if caminho else {}))
        p = subprocess.run([sys.executable, "-I", str(SCRIPT)],
                           input=json.dumps(entrada), capture_output=True,
                           text=True, env=env or self.env)
        self.assertEqual(p.returncode, 0, p.stderr)
        return p.stdout

    def decisao(self, saida):
        return json.loads(saida)["hookSpecificOutput"].get("permissionDecision") if saida else None

    def parada(self, **extra):
        """A razão com que o Stop segura a parada, ou None."""
        saida = self.roda("Stop", stop_hook_active=False, **extra)
        if not saida:
            return None
        d = json.loads(saida)
        self.assertEqual(d["decision"], "block")
        return d["reason"]

    def test_segura_a_parada_da_aninhada_que_nao_avisou_a_origem(self):
        self.escreve(retrato(), assistente(300), nota(), resultado("toolu_1", False),
                     assistente(720))
        motivo = self.parada()
        self.assertIn(f'to "{ORIGEM}"', motivo)
        self.assertIn(NOTA, motivo)
        self.assertIn("70%", motivo)

    def test_o_sendmessage_a_origem_depois_da_nota_solta_a_parada(self):
        for para in (ORIGEM, ORIGEM + " [3fa9c1]"):
            with self.subTest(para=para):
                self.escreve(retrato(), nota(), aviso(para))
                self.assertIsNone(self.parada())

    def test_o_sendmessage_a_outra_sessao_ou_antes_da_nota_nao_solta(self):
        # Em 2026-11-17, a derivados-dos-contratos mandou o repasse à sessão
        # avó, e não à que a abriu.
        outra = "local_ffffffff-0000-4000-8000-000000000002"
        for entradas in ((nota(), aviso(outra)), (aviso(), nota())):
            with self.subTest(entradas=entradas):
                self.escreve(retrato(), *entradas)
                self.estado_limpo()
                self.assertIsNotNone(self.parada())

    def test_a_nota_nova_depois_do_aviso_pede_outro(self):
        self.escreve(retrato(), nota(), aviso(), nota(ident="toolu_2", tokens=750))
        self.assertIn("75%", self.parada())

    def test_segura_uma_vez_por_nota(self):
        # A sessão que não consegue mandar o SendMessage não fica presa: a
        # segunda parada pela mesma nota passa, e a nota seguinte segura de
        # novo.
        self.escreve(retrato(), nota())
        self.assertIsNotNone(self.parada())
        self.assertIsNone(self.parada())
        self.escreve(retrato(), nota(), nota(ident="toolu_2", nome="Edit"))
        self.assertIsNotNone(self.parada())

    def test_a_nota_abaixo_de_60_nao_e_repasse(self):
        self.escreve(retrato(), nota(tokens=590), assistente(900))
        self.assertIsNone(self.parada())

    def test_so_a_escrita_em_side_session_notes_conta(self):
        for caminho in ("/srv/x/repo/tmp/devlogs/2026-11-17-repasse.md",
                        "/srv/x/side-session-notes-velhas/a.md",
                        "/srv/x/side-session-notes",
                        "/srv/x/side-session-notes/../relatorio.md"):
            with self.subTest(caminho=caminho):
                self.escreve(retrato(), nota(caminho=caminho))
                self.assertIsNone(self.parada())
        for ferramenta in ("Edit", "MultiEdit"):
            with self.subTest(ferramenta=ferramenta):
                self.escreve(retrato(), nota(nome=ferramenta, ident=ferramenta))
                self.assertIsNotNone(self.parada())

    def test_a_nota_por_um_link_conta(self):
        # O caminho escrito não cita a pasta, mas o destino fica nela.
        pasta = self.base / "side-session-notes" / ORIGEM
        pasta.mkdir(parents=True)
        atalho = self.base / "repasse.md"
        atalho.symlink_to(pasta / "repasse.md")
        self.escreve(retrato(), nota(caminho=str(atalho)))
        self.assertIsNotNone(self.parada())

    def test_a_escrita_que_falhou_nao_conta(self):
        # Aos 80%, o próprio guarda recusa o Write fora de tmp/scripts e de
        # /tmp: a nota não foi escrita, e não há caminho para mandar.
        self.escreve(retrato(), nota(), resultado("toolu_1", True))
        self.assertIsNone(self.parada())
        self.escreve(retrato(), nota(), resultado("toolu_1", True),
                     nota(ident="toolu_2"), resultado("toolu_2", False))
        self.assertIsNotNone(self.parada())

    def test_a_sessao_que_nao_foi_aberta_por_outra_fica_calada(self):
        # Sem o anexo, ou com o texto do prompt fora dele (numa chamada que
        # o cita, como esta suíte), não há origem.
        citacao = chamada(300, "Write", {"file_path": "/srv/x/t.py",
                                         "content": retrato()["attachment"]})
        for entradas in ((nota(),), (retrato(tipo="outro"), nota()),
                         (citacao, nota())):
            with self.subTest(entradas=entradas):
                self.escreve(*entradas)
                self.estado_limpo()
                self.assertIsNone(self.parada())

    def test_a_nota_de_um_subagente_nao_conta(self):
        self.escreve(retrato(), nota(lateral=True))
        self.assertIsNone(self.parada())
        self.escreve(retrato(), nota())
        self.assertIsNone(self.parada(agent_id="x1"))

    def test_sem_gravar_o_estado_nao_segura(self):
        # A marca de "já segurada" não se grava: segurar sem ela seguraria
        # a cada parada, e o hook falha aberto.
        arquivo = self.base / "nao-e-pasta"
        arquivo.write_text("x")
        env = dict(self.env, CLAUDE_CONTEXTO_ESTADO=str(arquivo))
        self.escreve(retrato(), nota())
        for _ in range(2):
            self.assertEqual(self.roda("Stop", env=env), "")

    def test_o_aviso_que_falhou_nao_solta(self):
        # O SendMessage recusado (a origem arquivada, por exemplo) não
        # chegou a ela.
        self.escreve(retrato(), nota(), aviso(), resultado("toolu_9", True))
        self.assertIsNotNone(self.parada())

    def test_o_aviso_nao_entregue_sem_is_error_nao_solta(self):
        # O SendMessage à origem arquivada volta sem is_error, com o
        # toolUseResult.success false, como numa transcrição de 2026-11-17.
        falha = json.loads(resultado("toolu_9", False))
        falha["toolUseResult"] = {"success": False,
                                  "message": "Not delivered to Claude Desktop session"}
        self.escreve(retrato(), nota(), aviso(),
                     json.dumps(falha, separators=(",", ":")))
        self.assertIsNotNone(self.parada())

    def test_o_retrato_so_vale_no_anexo_dele(self):
        # Outro anexo que traga o texto do prompt, com o nome do tipo no
        # conteúdo, não dá origem.
        outro = retrato(tipo="file")
        outro["attachment"]["content"] = {"type": "prompt_snapshot"}
        self.escreve(outro, nota())
        self.assertIsNone(self.parada())

    def test_sem_janela_a_nota_nao_conta(self):
        # Sem o autoCompactWindow, não há porcentagem para dizer repasse.
        env = {k: v for k, v in self.env.items() if k != "CLAUDE_CONTEXTO_JANELA"}
        env["CLAUDE_CONTEXTO_SETTINGS"] = str(self.base / "nao-existe.json")
        self.escreve(retrato(), nota())
        self.assertEqual(self.roda("Stop", env=env), "")

    def test_segura_tambem_depois_da_compactacao(self):
        # O uso da última chamada some na compactação, mas a nota de antes
        # dela continua sem o aviso.
        self.escreve(retrato(), nota(),
                     {"type": "system", "subtype": "compact_boundary"})
        self.assertIsNotNone(self.parada())

    def test_segura_o_fim_do_pedido_sem_aviso_a_origem(self):
        # Em 2026-11-17, o autor pediu o SendMessage também à aninhada que
        # termina o pedido; o fim é o wrap_up sem pergunta.
        self.escreve(retrato(), pedido(), fecho())
        motivo = self.parada()
        self.assertIn(f'to "{ORIGEM}"', motivo)
        self.assertIn("commit", motivo)
        # O prompt do app reserva o SendMessage à pergunta que bloqueia; a
        # razão diz que a regra do autor vale sobre ele.
        self.assertIn("never for progress or results", motivo)
        # O hook não sabe se o pedido acabou (o turno que uma notificação
        # abre depois do fim já relatado, a sessão intermediária): na
        # dúvida, a razão manda perguntar ao autor (decisão de 2026-11-17).
        self.assertIn("já foi relatado", motivo)
        self.assertIn("pergunte ao autor", motivo)
        # O turno seguinte à resposta do autor fecha de novo pelo wrap_up e
        # é segurado de novo: a razão manda seguir a resposta dele.
        self.assertIn("siga a resposta", motivo)

    def test_o_aviso_no_mesmo_turno_solta_o_fim(self):
        # Antes ou depois do wrap_up, e com o texto de uma skill (isMeta)
        # no meio do turno, que não abre outro.
        for entradas in ((aviso(), fecho()), (fecho(), aviso()),
                         (aviso(), pedido("skill", isMeta=True), fecho()),
                         (aviso(), {"type": "system", "subtype": "compact_boundary"},
                          pedido("resumo", isCompactSummary=True), fecho())):
            with self.subTest(entradas=entradas):
                self.escreve(retrato(), pedido(), *entradas)
                self.estado_limpo()
                self.assertIsNone(self.parada())

    def test_o_aviso_de_outro_turno_nao_solta_o_fim(self):
        for turno in (do_autor(), de_sessao(ORIGEM)):
            with self.subTest(turno=turno):
                self.escreve(retrato(), pedido(), aviso(), turno, fecho())
                self.estado_limpo()
                self.assertIsNotNone(self.parada())

    def test_um_relato_por_pedido(self):
        # O autor decidiu em 2026-11-17: o pedido começa no turno do
        # primeiro pedido, do autor ou da origem, e o fim de qualquer turno
        # dele pede o SendMessage só se nenhum foi mandado desde o começo.
        # A aninhada do merge fechou o pedido no turno que a notificação
        # do "git revisao pronto" abriu.
        notificacao = pedido("<task-notification>", origin={
            "kind": "task-notification"})
        self.escreve(retrato(), pedido(), notificacao, fecho())
        self.assertIsNotNone(self.parada())
        self.escreve(retrato(), pedido(), aviso(), do_autor(), notificacao,
                     fecho())
        self.estado_limpo()
        self.assertIsNotNone(self.parada())

    def test_o_pedido_do_fork_abre_outro_pedido(self):
        # O fork (hand_off_to_session) herda a transcrição da sessão que o
        # abriu, com o relato dela, e o pedido dele chega sem origin, com o
        # cabeçalho do app; a mesma frase citada adiante não abre pedido.
        fork = pedido("<system-reminder>\n## You are a session started "
                      "from another session\n\n... Send ONE short question "
                      f"with `SendMessage` (`to`: `{ORIGEM}`) and end your turn")
        self.escreve(retrato(), pedido(), aviso(), fecho(ident="toolu_m"),
                     fork, fecho())
        self.estado_limpo()
        self.assertIsNotNone(self.parada())
        citado = pedido("Veja: ## You are a session started from another "
                        "session")
        self.escreve(retrato(), pedido(), aviso(), fecho(ident="toolu_m"),
                     citado, fecho())
        self.estado_limpo()
        self.assertIsNone(self.parada())

    def test_a_mensagem_da_origem_sem_origin_abre_o_pedido(self):
        # O app também entrega a mensagem de outra sessão sem origin, com o
        # remetente no texto (turnOrigin "sdk").
        texto = (f'<cross-session-message from="{ORIGEM}">\nE agora Y\n'
                 "</cross-session-message>")
        self.escreve(retrato(), pedido(), aviso(), pedido(texto), fecho())
        self.estado_limpo()
        self.assertIsNotNone(self.parada())
        outra = texto.replace(ORIGEM, "local_outra")
        self.escreve(retrato(), pedido(), aviso(), pedido(outra), fecho())
        self.estado_limpo()
        self.assertIsNone(self.parada())

    def test_so_o_autor_ou_a_origem_abrem_outro_pedido(self):
        # O relato de um subagente, a notificação de uma tarefa, a mensagem
        # de outra sessão e o aviso do app (sem origin, depois do primeiro)
        # abrem turno, mas não outro pedido: o aviso já mandado nele vale.
        notificacao = pedido("<task-notification>", origin={
            "kind": "task-notification"})
        aviso_do_app = pedido("<system-reminder>\nThe session")
        for turno in (de_sessao("a1b2c3d4e5f6a7b8c"), de_sessao("local_outra"),
                      notificacao, aviso_do_app):
            with self.subTest(turno=turno):
                self.escreve(retrato(), pedido(), aviso(), turno, fecho())
                self.estado_limpo()
                self.assertIsNone(self.parada())
        # A nota segue valendo em qualquer turno.
        self.escreve(retrato(), pedido(), aviso(), notificacao, nota(), fecho())
        self.estado_limpo()
        self.assertIn(NOTA, self.parada())

    def test_a_origem_do_fork_vem_do_pedido(self):
        # O prompt de sistema do fork é o da sessão que o abriu, com a
        # origem dela (a avó do fork), e o app o grava de novo depois do
        # pedido; a origem do fork é a que o pedido nomeia.
        mae = "local_0a1b2c3d-0000-4000-8000-0000000000aa"
        fork = pedido("<system-reminder>\n## You are a session started "
                      "from another session\n\n... Send ONE short question "
                      f"with `SendMessage` (`to`: `{mae}`) and end your turn")
        self.escreve(retrato(), pedido(), fecho(ident="toolu_m"), fork,
                     retrato(), aviso(), fecho())
        self.estado_limpo()
        razao = self.parada()
        self.assertIn(mae, razao)
        self.assertNotIn(ORIGEM, razao)
        self.escreve(retrato(), pedido(), fecho(ident="toolu_m"), fork,
                     retrato(), aviso(para=mae), fecho())
        self.estado_limpo()
        self.assertIsNone(self.parada())

    def test_o_fork_le_so_o_que_vem_depois_do_pedido(self):
        # A nota da sessão que abriu o fork, já relatada à origem dela, é
        # da mãe, e não do fork; sem a origem no pedido, o hook fica calado.
        mae = "local_0a1b2c3d-0000-4000-8000-0000000000aa"
        fork = pedido("<system-reminder>\n## You are a session started "
                      "from another session\n\n... Send ONE short question "
                      f"with `SendMessage` (`to`: `{mae}`) and end your turn")
        self.escreve(retrato(), pedido(), nota(), aviso(), fork, retrato(),
                     fecho(ask="Continuo?", ident="toolu_p"))
        self.estado_limpo()
        self.assertIsNone(self.parada())
        sem_origem = pedido("<system-reminder>\n## You are a session started "
                            "from another session\n\nTask: continue")
        self.escreve(retrato(), pedido(), sem_origem, retrato(), fecho())
        self.estado_limpo()
        self.assertIsNone(self.parada())

    def test_o_wrap_up_com_pergunta_nao_e_fim(self):
        self.escreve(retrato(), pedido(), fecho(ask="Mesclo o ramo?"))
        self.assertIsNone(self.parada())
        self.escreve(retrato(), pedido(), fecho(ask=""))
        self.assertIsNotNone(self.parada())

    def test_a_pergunta_depois_do_fim_no_mesmo_turno_solta_o_fim(self):
        # O turno termina com o que o último wrap_up diz: depois do fim, a
        # pergunta ao autor (a saída da dúvida, decisão de 2026-11-17)
        # deixa o pedido em aberto. O fim depois da pergunta segura.
        self.escreve(retrato(), pedido(), fecho(),
                     fecho(ask="Mando o SendMessage?", ident="toolu_p"))
        self.assertIsNone(self.parada())
        self.escreve(retrato(), pedido(),
                     fecho(ask="Mando o SendMessage?", ident="toolu_p"), fecho())
        self.estado_limpo()
        self.assertIsNotNone(self.parada())
        # A pergunta que voltou com erro não chegou ao autor.
        self.escreve(retrato(), pedido(), fecho(),
                     fecho(ask="Mando o SendMessage?", ident="toolu_p"),
                     resultado("toolu_p", True))
        self.estado_limpo()
        self.assertIsNotNone(self.parada())

    def test_o_wrap_up_que_voltou_com_erro_nao_e_fim(self):
        # O wrap_up recusado não fechou o turno: o turno segue, e o fim é o
        # do wrap_up seguinte, se houver.
        self.escreve(retrato(), pedido(), fecho(), resultado("toolu_w", True))
        self.assertIsNone(self.parada())

    def test_a_razao_diz_as_saidas_antes_da_ordem(self):
        # Quem lê de cima para baixo vê antes quando não mandar: o fim ou a
        # nota já relatados, e a dúvida, que se pergunta ao autor.
        for entradas in ((nota(),), (fecho(),)):
            with self.subTest(entradas=entradas):
                self.escreve(retrato(), pedido(), *entradas)
                self.estado_limpo()
                motivo = self.parada()
                self.assertLess(motivo.index("já foi relatad"),
                                motivo.index("Senão, mande agora"))
                self.assertIn("pergunte ao autor", motivo)

    def test_o_fim_segura_uma_vez_e_o_seguinte_de_novo(self):
        self.escreve(retrato(), pedido(), fecho())
        self.assertIsNotNone(self.parada())
        self.assertIsNone(self.parada())
        self.escreve(retrato(), pedido(), fecho(), do_autor("E Y"),
                     fecho(ident="toolu_w2"))
        self.assertIsNotNone(self.parada())

    def test_a_nota_do_turno_vence_o_fim(self):
        # O repasse típico escreve a nota e fecha pelo wrap_up no mesmo
        # turno: a razão leva o caminho da nota.
        self.escreve(retrato(), pedido(), nota(), fecho())
        self.assertIn(NOTA, self.parada())

    def test_a_nota_de_outro_turno_nao_cala_o_fim(self):
        # A nota antiga, já segurada uma vez, não dispensa o aviso do fim
        # de um turno seguinte.
        self.escreve(retrato(), pedido(), nota())
        self.assertIsNotNone(self.parada())
        self.escreve(retrato(), pedido(), nota(), do_autor("E Y"), fecho())
        self.assertIn("wrap_up", self.parada())

    def test_o_fim_de_um_turno_nao_passa_ao_seguinte(self):
        # O wrap_up pede o aviso no turno dele; o turno seguinte, sem
        # wrap_up, não herda a pendência.
        self.escreve(retrato(), pedido(), fecho())
        self.assertIsNotNone(self.parada())
        self.estado_limpo()
        self.escreve(retrato(), pedido(), fecho(), pedido("E Y"))
        self.assertIsNone(self.parada())

    def test_o_fim_sem_janela_segura(self):
        # O fim não depende da porcentagem.
        env = {k: v for k, v in self.env.items() if k != "CLAUDE_CONTEXTO_JANELA"}
        env["CLAUDE_CONTEXTO_SETTINGS"] = str(self.base / "nao-existe.json")
        self.escreve(retrato(), pedido(), fecho())
        self.assertIn("decision", self.roda("Stop", env=env))

    def test_a_continuacao_da_recusa_nao_segura_de_novo(self):
        # A recusa entra como isMeta, no mesmo turno; a sessão que fecha de
        # novo pelo wrap_up, com outro id, não é segurada em laço.
        self.escreve(retrato(), pedido(), fecho())
        self.assertIsNotNone(self.parada())
        self.escreve(retrato(), pedido(), fecho(),
                     pedido("Stop hook feedback", isMeta=True),
                     fecho(ident="toolu_w2"))
        self.assertEqual(self.roda("Stop", stop_hook_active=True), "")

    def test_o_fim_fora_da_aninhada_fica_calado(self):
        self.escreve(pedido(), fecho())
        self.assertIsNone(self.parada())

    def estado_limpo(self):
        for arquivo in (self.base / "estado").glob("*.repasse"):
            arquivo.unlink()

    def test_abaixo_de_60_nao_diz_nada(self):
        self.escreve(assistente(590))
        self.assertEqual(self.roda("UserPromptSubmit"), "")
        self.assertEqual(self.roda("PostToolUse", "Read"), "")
        self.assertEqual(self.roda("PreToolUse", "Edit", "/srv/x/a.py"), "")

    def test_aos_60_avisa_na_mensagem_do_autor_sem_recusar(self):
        self.escreve(assistente(600))
        self.assertIn("Contexto em 60%", self.roda("UserPromptSubmit"))
        self.assertEqual(self.roda("PreToolUse", "Edit", "/srv/x/a.py"), "")

    def test_o_aviso_depois_da_ferramenta_sai_uma_vez_por_degrau(self):
        self.escreve(assistente(610))
        primeiro = json.loads(self.roda("PostToolUse", "Read"))
        self.assertIn("Contexto em 61%",
                      primeiro["hookSpecificOutput"]["additionalContext"])
        self.escreve(assistente(640))
        self.assertEqual(self.roda("PostToolUse", "Read"), "")
        self.escreve(assistente(650))
        self.assertIn("65%", self.roda("PostToolUse", "Read"))

    def test_a_queda_abaixo_de_60_baixa_o_degrau(self):
        self.escreve(assistente(700))
        self.assertIn("70%", self.roda("PostToolUse", "Read"))
        self.escreve(assistente(200))
        self.assertEqual(self.roda("PostToolUse", "Read"), "")
        self.escreve(assistente(700))
        self.assertIn("70%", self.roda("PostToolUse", "Read"))

    def test_so_grava_o_degrau_quando_ele_muda(self):
        # Abaixo de 60%, o PostToolUse passa pelo degrau a cada ferramenta;
        # a data antiga do arquivo mostra que a segunda chamada não o regravou.
        arquivo = self.base / "estado" / "s1"
        self.escreve(assistente(310))
        self.roda("PostToolUse", "Read")
        self.assertEqual(arquivo.read_text(), "6")
        os.utime(arquivo, (1_000_000_000, 1_000_000_000))
        self.escreve(assistente(340))
        self.roda("PostToolUse", "Read")
        self.assertEqual(arquivo.stat().st_mtime, 1_000_000_000)
        self.escreve(assistente(350))
        self.roda("PostToolUse", "Read")
        self.assertEqual(arquivo.read_text(), "7")

    def test_acima_de_60_so_grava_o_degrau_quando_ele_muda(self):
        # De 60% em diante, o aviso sai uma vez por degrau, e a chamada no
        # mesmo degrau, calada, também não regrava o arquivo.
        arquivo = self.base / "estado" / "s1"
        self.escreve(assistente(610))
        self.roda("PostToolUse", "Read")
        self.assertEqual(arquivo.read_text(), "12")
        os.utime(arquivo, (1_000_000_000, 1_000_000_000))
        self.escreve(assistente(640))
        self.assertEqual(self.roda("PostToolUse", "Read"), "")
        self.assertEqual(arquivo.stat().st_mtime, 1_000_000_000)

    def test_aos_80_recusa_as_ferramentas_de_trabalho(self):
        self.escreve(assistente(800))
        for ferramenta in ("Edit", "Write", "MultiEdit", "NotebookEdit",
                           "Agent", "Task", "Workflow"):
            with self.subTest(ferramenta=ferramenta):
                saida = self.roda("PreToolUse", ferramenta, "/srv/x/a.py")
                self.assertEqual(self.decisao(saida), "deny")
                self.assertIn("pare e repasse", saida)

    def test_aos_80_deixa_o_repasse_e_a_leitura(self):
        self.escreve(assistente(850))
        for ferramenta in ("Read", "Grep", "mcp__ccd_session__start_session"):
            with self.subTest(ferramenta=ferramenta):
                self.assertEqual(self.roda("PreToolUse", ferramenta), "")

    def test_aos_80_o_bash_e_o_terminal_pedem_o_aprovo_do_autor(self):
        self.escreve(assistente(850))
        for ferramenta in ("Bash", "mcp__terminal__run_in_terminal"):
            with self.subTest(ferramenta=ferramenta):
                saida = self.roda("PreToolUse", ferramenta)
                self.assertEqual(self.decisao(saida), "ask")
                self.assertIn("do Bash e do terminal do app pede", saida)

    def test_aos_80_o_hand_off_pede_o_aprovo_do_autor(self):
        # O hand_off_to_session faz um fork da conversa inteira.
        self.escreve(assistente(850))
        saida = self.roda("PreToolUse", "mcp__ccd_session__hand_off_to_session",
                          dados={"title": "Resto", "remaining_plan": "x"})
        self.assertEqual(self.decisao(saida), "ask")
        self.assertIn("conversa inteira", saida)

    def test_aos_80_o_start_session_so_pede_o_aprovo_fora_do_fresh(self):
        self.escreve(assistente(850))
        sessao = "mcp__ccd_session__start_session"
        for dados in ({"title": "Resto", "prompt": "x"},
                      {"title": "Resto", "prompt": "x", "context": "fresh"}):
            with self.subTest(dados=dados):
                self.assertEqual(self.roda("PreToolUse", sessao, dados=dados), "")
        # Só passa o "fresh", dito ou dado pelo hook ao context ausente ou
        # vazio: um context que o app venha a ter além do "fork" também
        # pergunta.
        for contexto in ("fork", "outro"):
            with self.subTest(contexto=contexto):
                saida = self.roda("PreToolUse", sessao,
                                  dados={"title": "Resto", "prompt": "x",
                                         "context": contexto})
                self.assertEqual(self.decisao(saida), "ask")
                self.assertIn("conversa inteira", saida)

    def test_aos_80_o_start_session_com_context_vazio_passa_calado(self):
        # O hook dá ao context vazio o padrão, o "fresh", como ao que falta.
        self.escreve(assistente(850))
        self.assertEqual(self.roda("PreToolUse", "mcp__ccd_session__start_session",
                                   dados={"title": "Resto", "prompt": "x",
                                          "context": ""}), "")

    def test_aos_80_o_start_session_malformado_passa_calado(self):
        # O hook cuida de custo e falha aberto: sem um dicionário na
        # entrada, não há context que diga um fork.
        self.escreve(assistente(850))
        for dados in (["fork"], "fork", None):
            with self.subTest(dados=dados):
                self.assertEqual(self.roda("PreToolUse",
                                           "mcp__ccd_session__start_session",
                                           tool_input=dados), "")

    def test_aos_80_o_start_session_so_com_proposal_id_passa_calado(self):
        # Limite que o autor decidiu manter em 2026-11-11: a proposta que
        # se começa só pelo proposal_id não traz o context dela na entrada,
        # e o hook não sabe se ela é um fork.
        self.escreve(assistente(850))
        self.assertEqual(self.roda("PreToolUse", "mcp__ccd_session__start_session",
                                   dados={"proposal_id": "p1"}), "")

    def test_aos_80_a_escrita_malformada_passa_sem_cair(self):
        # O hook cuida de custo e falha aberto: o tool_input que não é
        # dicionário (lista, string, null) passa calado. O dicionário sem
        # destino continua recusado.
        self.escreve(assistente(850))
        for ferramenta in ("Write", "Agent"):
            for dados in (["/tmp/a"], "/tmp/a", None):
                with self.subTest(ferramenta=ferramenta, dados=dados):
                    self.assertEqual(self.roda("PreToolUse", ferramenta,
                                               tool_input=dados), "")
            with self.subTest(ferramenta=ferramenta, dados={}):
                saida = self.roda("PreToolUse", ferramenta, tool_input={})
                self.assertEqual(self.decisao(saida), "deny")

    def test_aos_80_o_aprovo_continua_com_o_tool_input_malformado(self):
        # A falha aberta solta só o que o hook recusaria: o Bash, o terminal
        # e o hand_off_to_session pedem o aprovo também sem um dicionário.
        self.escreve(assistente(850))
        for ferramenta in ("Bash", "mcp__terminal__run_in_terminal",
                           "mcp__ccd_session__hand_off_to_session"):
            for dados in (["x"], "x", None):
                with self.subTest(ferramenta=ferramenta, dados=dados):
                    saida = self.roda("PreToolUse", ferramenta, tool_input=dados)
                    self.assertEqual(self.decisao(saida), "ask")

    def test_abaixo_de_80_o_bash_passa_sem_perguntar(self):
        self.escreve(assistente(790))
        self.assertEqual(self.roda("PreToolUse", "Bash"), "")

    def test_aos_80_deixa_escrever_a_mensagem_em_tmp_scripts(self):
        self.escreve(assistente(900))
        for caminho in ("/srv/x/repo/tmp/scripts/msg.txt",
                        "/tmp/claude-1000/scratchpad/pedido.md"):
            with self.subTest(caminho=caminho):
                self.assertEqual(self.roda("PreToolUse", "Write", caminho), "")

    def test_aos_80_deixa_escrever_a_nota_de_repasse(self):
        # Aos 80%, a aninhada escreve a nota de
        # repasse, que o Stop conta só em side-session-notes.
        self.escreve(assistente(900))
        for ferramenta in ("Write", "Edit", "MultiEdit"):
            with self.subTest(ferramenta=ferramenta):
                self.assertEqual(self.roda("PreToolUse", ferramenta, NOTA), "")
        for caminho in ("/srv/x/side-session-notes", "/srv/x/side-session-notes-velhas/a.md"):
            with self.subTest(caminho=caminho):
                self.assertEqual(
                    self.decisao(self.roda("PreToolUse", "Write", caminho)), "deny")

    def test_aos_80_tmp_scripts_solta_o_multiedit_e_nao_o_notebookedit(self):
        # Só o Edit, o Write e o MultiEdit escrevem a mensagem e o pedido. O
        # NotebookEdit real leva o notebook_path; o file_path vai junto para
        # o destino contar se o NotebookEdit entrar entre os soltos.
        self.escreve(assistente(900))
        caminho = "/srv/x/repo/tmp/scripts/msg.txt"
        self.assertEqual(self.roda("PreToolUse", "MultiEdit", caminho), "")
        saida = self.roda("PreToolUse", "NotebookEdit",
                          dados={"notebook_path": caminho, "file_path": caminho})
        self.assertEqual(self.decisao(saida), "deny")

    def test_aos_80_deixa_escrever_sob_o_tmp_que_e_link(self):
        # No macOS, /tmp é link para /private/tmp. O script entra como módulo,
        # com um realpath que resolve /tmp assim, e o livre() é chamado direto.
        carregador = importlib.machinery.SourceFileLoader("guarda", str(SCRIPT))
        guarda = types.ModuleType(carregador.name)
        carregador.exec_module(guarda)

        def realpath(caminho, **_):
            caminho = os.path.normpath(caminho)
            if caminho == "/tmp" or caminho.startswith("/tmp/"):
                return "/private" + caminho
            return caminho

        with mock.patch.object(guarda.os.path, "realpath", realpath):
            for caminho, livre in (("/tmp/claude-501/scratchpad/pedido.md", True),
                                   ("/srv/x/a.py", False)):
                with self.subTest(caminho=caminho):
                    self.assertIs(guarda.livre("Write", {"file_path": caminho}), livre)

    def test_aos_80_recusa_a_escrita_que_sai_de_tmp_scripts(self):
        self.escreve(assistente(900))
        # O link leva tmp/scripts a uma pasta fora de /tmp que já existe; o
        # arquivo não precisa existir para o destino se resolver.
        atalho = self.base / "repo" / "tmp" / "scripts"
        atalho.parent.mkdir(parents=True)
        atalho.symlink_to("/usr/share")
        for caminho in ("/srv/x/repo/tmp/scripts/../../src/a.py",
                        "/tmp/../srv/x/a.py", str(atalho / "a.py")):
            with self.subTest(caminho=caminho):
                self.assertEqual(
                    self.decisao(self.roda("PreToolUse", "Write", caminho)), "deny")

    def test_aos_80_deixa_so_o_verificador_entre_os_subagentes(self):
        self.escreve(assistente(900))
        self.assertEqual(self.roda("PreToolUse", "Agent",
                                   dados={"subagent_type": "verificador"}), "")
        for tipo in ("general-purpose", None):
            with self.subTest(tipo=tipo):
                saida = self.roda("PreToolUse", "Agent", dados={"subagent_type": tipo})
                self.assertEqual(self.decisao(saida), "deny")

    def test_dentro_de_um_subagente_fica_calado(self):
        self.escreve(assistente(900))
        self.assertEqual(self.roda("PreToolUse", "Edit", "/a", agent_id="x1"), "")
        self.assertEqual(self.roda("PostToolUse", "Read", agent_id="x1"), "")
        self.assertIn("90%", self.roda("PostToolUse", "Read"))

    def test_conta_como_o_app_sem_a_saida_e_arredondando(self):
        self.escreve(assistente(595, saida=300))
        self.assertIn("Contexto em 60%", self.roda("UserPromptSubmit"))
        self.escreve(assistente(794, saida=300))
        self.assertEqual(self.roda("PreToolUse", "Edit", "/a"), "")

    def test_conta_a_ultima_mensagem_da_sessao_principal(self):
        self.escreve(assistente(900), assistente(100),
                     assistente(950, lateral=True),
                     {"type": "user", "message": {"content": "oi"}})
        self.assertEqual(self.roda("UserPromptSubmit"), "")

    def test_pula_a_mensagem_sintetica_sem_chamada(self):
        # Depois de uma interrupção ou de um erro da API, o Claude Code
        # grava uma mensagem do assistente com o modelo <synthetic> e o uso
        # zerado.
        sintetica = {"type": "assistant", "isSidechain": False,
                     "message": {"model": "<synthetic>",
                                 "usage": {"input_tokens": 0,
                                           "cache_creation_input_tokens": 0,
                                           "cache_read_input_tokens": 0,
                                           "output_tokens": 0}}}
        self.escreve(assistente(850), sintetica)
        self.assertEqual(self.decisao(self.roda("PreToolUse", "Edit", "/a")), "deny")

    def test_depois_da_compactacao_fica_calado_ate_a_proxima_chamada(self):
        # O resumo da compactação não traz uso: a última chamada com uso é a
        # de antes, e a porcentagem dela já não vale.
        self.escreve(assistente(900),
                     {"type": "system", "subtype": "compact_boundary"},
                     {"type": "user", "isCompactSummary": True,
                      "message": {"content": "resumo"}})
        self.assertEqual(self.roda("UserPromptSubmit"), "")
        self.assertEqual(self.roda("PreToolUse", "Edit", "/a"), "")
        with open(self.transcricao, "a", encoding="utf-8") as f:
            f.write(json.dumps(assistente(820)) + "\n")
        self.assertEqual(self.decisao(self.roda("PreToolUse", "Edit", "/a")), "deny")

    def test_acha_o_uso_atras_de_uma_linha_maior_que_o_bloco(self):
        grande = {"type": "user", "message": {"content": "x" * (3 << 20)}}
        self.escreve(assistente(820), grande)
        self.assertEqual(self.decisao(self.roda("PreToolUse", "Edit", "/a")), "deny")

    def test_le_a_janela_do_settings_json(self):
        settings = self.base / "settings.json"
        settings.write_text(json.dumps({"autoCompactWindow": 2000}))
        env = {k: v for k, v in self.env.items() if k != "CLAUDE_CONTEXTO_JANELA"}
        env["CLAUDE_CONTEXTO_SETTINGS"] = str(settings)
        self.escreve(assistente(1300))
        self.assertIn("Contexto em 65%", self.roda("UserPromptSubmit", env=env))

    def test_sem_janela_nem_transcricao_fica_calado(self):
        env = {k: v for k, v in self.env.items() if k != "CLAUDE_CONTEXTO_JANELA"}
        env["CLAUDE_CONTEXTO_SETTINGS"] = str(self.base / "nao-existe.json")
        self.escreve(assistente(990))
        self.assertEqual(self.roda("PreToolUse", "Edit", "/a", env=env), "")
        self.transcricao.unlink()
        self.assertEqual(self.roda("PreToolUse", "Edit", "/a"), "")

    def test_linha_quebrada_nao_derruba_o_hook(self):
        self.escreve(assistente(820), '{"usage": quebrado')
        self.assertEqual(self.decisao(self.roda("PreToolUse", "Write", "/a")), "deny")

    def test_abaixo_de_80_o_repasse_por_fork_passa(self):
        self.escreve(assistente(790))
        for ferramenta, dados in (
                ("mcp__ccd_session__hand_off_to_session", {"title": "Resto"}),
                ("mcp__ccd_session__start_session",
                 {"title": "Resto", "prompt": "x", "context": "fork"}),
        ):
            with self.subTest(ferramenta=ferramenta):
                self.assertEqual(self.roda("PreToolUse", ferramenta, dados=dados), "")


if __name__ == "__main__":
    unittest.main()
