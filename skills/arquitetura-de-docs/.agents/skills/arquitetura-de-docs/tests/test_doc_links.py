"""Tests of scripts/doc_links.py. Standard library only, no network:

    python3 -m unittest discover -s tests -v      # from the skill's root

Point DOC_LINKS_SCRIPT at a copy of the script to check that a test fails
on a sabotaged version; DOCPARSE_SCRIPT does the same for the parser.
"""
import tempfile
import unittest

from helpers import Repo, docparse as dp, load, section

doc_links = load("doc_links", "DOC_LINKS_SCRIPT")


class Slugs(unittest.TestCase):

    def test_github_keeps_accents_and_drops_punctuation(self):
        self.assertEqual(dp.github_slug("Swing × JavaFX (Java)"), "swing--javafx-java")
        self.assertEqual(dp.github_slug("Seção é ótima"), "seção-é-ótima")
        self.assertEqual(dp.github_slug("*Callbacks*, eventos e `x`"), "callbacks-eventos-e-x")

    def test_repeated_heading_gets_a_suffix(self):
        lines = ["# A", "## Notas", "## Notas"]
        self.assertEqual(dp.anchors(lines, "md"), {"a", "notas", "notas-1"})

    def test_code_span_keeps_its_underscores_and_a_closing_hash_needs_a_space(self):
        self.assertEqual(dp.github_slug("`__init__` hook"), "__init__-hook")
        self.assertEqual([t for _, _, t in dp.headings(["# C#", "## Fim ##"], "md")], ["C#", "Fim"])

    def test_setext_heading(self):
        lines = ["Título", "======", "", "Seção", "-----", "", "texto", "", "- item", "---"]
        self.assertEqual([(lv, t) for _, lv, t in dp.headings(lines, "md")],
                         [(1, "Título"), (2, "Seção")])

    def test_org_heading_without_keyword_priority_and_tags(self):
        lines = ["* TODO [#A] Estado   :fontes:", "* DONE Eventos"]
        self.assertEqual([t for _, _, t in dp.headings(lines, "org")], ["Estado", "Eventos"])

    def test_html_ids_count_as_anchors_in_markdown_and_html(self):
        self.assertIn("topo", dp.anchors(['<a id="topo"></a>', "# A"], "md"))
        self.assertEqual(dp.anchors(['<h2 id="config">Configuração</h2>'], "html"), {"config"})

    def test_id_in_a_comment_or_code_block_is_not_an_anchor(self):
        md = ["# A", '<!-- <a id="ghost"></a> -->', "<!--", '<a id="ghost2"></a>', "-->",
              "```", '<a id="ghost3"></a>', "```", '<a id="real"></a>']
        self.assertEqual(dp.anchors(md, "md"), {"a", "real"})
        html = ['<!-- <p id="ghost"> -->', '<h2 id="config">Configuração</h2>']
        self.assertEqual(dp.anchors(html, "html"), {"config"})

    def test_id_inside_pre_or_code_is_an_anchor(self):
        html = ['<pre id="bloco"><code id="exemplo">x</code></pre>', '<code id="c">y</code>']
        self.assertEqual(dp.anchors(html, "html"), {"bloco", "exemplo", "c"})

    def test_a_comment_and_a_fence_hide_only_themselves(self):
        # A fence inside a comment opens no block; a <!-- inside a fence
        # opens no comment; an id is read within one line.
        md = ["# A", "<!--", "```", "-->", '<a id="real"></a>']
        self.assertEqual(dp.anchors(md, "md"), {"a", "real"})
        md = ["# A", "```html", "<!-- abre", "```", '<a id="real"></a>', "<!-- fim -->"]
        self.assertEqual(dp.anchors(md, "md"), {"a", "real"})
        self.assertEqual(dp.anchors(["# A", "<x", 'id="fantasma"'], "md"), {"a"})

    def test_bare_path_anchor_at_a_sentence_end_and_before_a_suffix(self):
        refs = dp.references(["Ver docs/x.md#sec-1. E docs/y.md#sec-1.bak."], "a.md")
        self.assertEqual([(r.path, r.anchor) for r in refs], [("docs/x.md", "#sec-1")])

    def test_heading_inside_code_is_not_a_heading(self):
        lines = ["# A", "```", "# not a heading", "```"]
        self.assertEqual([t for _, _, t in dp.headings(lines, "md")], ["A"])


class Check(unittest.TestCase):

    def setUp(self):
        self.repo = Repo()

    def tearDown(self):
        self.repo.close()

    def check(self, *roots):
        return self.repo.run(doc_links.main, "check", *roots)

    def test_relative_link_broken_by_a_move_is_reported(self):
        # The case that motivated the two forms: the move swapped the written
        # path `docs/plataformas.md` and left the relative link behind.
        self.repo.write("docs/plataformas/README.md", "# Plataformas\n\n## Web\n")
        self.repo.write("docs/delineamento.md", """\
            # Delineamento

            Ver `docs/plataformas/README.md` e [a web](plataformas.md#web).
            """)
        self.repo.write("docs/README.md", "# Notas\n\n`docs/delineamento.md`\n")
        code, out, _ = self.check("docs")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"),
                         ["docs/delineamento.md:3: md-link -> plataformas.md#web: no such file"])

    def test_missing_anchor_is_reported_and_a_good_one_is_not(self):
        self.repo.write("docs/a.md", "# A\n\n## Swing × JavaFX (Java)\n")
        self.repo.write("docs/README.md", """\
            # Notas

            [ok](a.md#swing--javafx-java) e [não](a.md#swing-javafx).
            """)
        code, out, _ = self.check("docs")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"),
                         ['docs/README.md:3: md-link -> a.md#swing-javafx: no anchor "swing-javafx"'])

    def test_links_in_code_blocks_are_ignored(self):
        self.repo.write("docs/README.md", """\
            # Notas

            ```
            [exemplo](nao-existe.md)
            ```
            """)
        code, out, _ = self.check("docs")
        self.assertEqual(code, 0)
        self.assertEqual(section(out, "Broken links"), [])

    def test_section_title_after_a_written_path(self):
        self.repo.write("docs/metodo.md", """\
            # Método

            ## Kiss 2014 (`kiss2014`)

            ## Como as fontes aplicaram as DCs
            """)
        self.repo.write("docs/README.md", """\
            # Notas

            Em `docs/metodo.md`, seções "Kiss 2014" e "Como as fontes
            aplicaram as DCs"; e `docs/metodo.md`, seção "Não existe".
            """)
        code, out, _ = self.check("docs")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Section titles not found"),
                         ['docs/README.md:4: docs/metodo.md, section "Não existe": no such heading'])

    def test_section_title_with_no_path_is_only_a_warning(self):
        self.repo.write("docs/README.md", '# Notas\n\nCada nota fecha pela seção "Histórico".\n')
        code, out, _ = self.check("docs")
        self.assertEqual(code, 0)
        self.assertEqual(len(section(out, "Section titles to check by hand")), 1)

    def test_reference_from_outside_the_tree_counts_as_incoming_and_is_checked(self):
        self.repo.write("docs/a.md", "# A\n\n## Estado\n")
        self.repo.write("docs/README.md", "# Notas\n")
        self.repo.write("texto/refs.bib", """\
            @book{x, annotation = {Em (docs/a.md, seção "Estado") e
              (docs/a.md, seção "Eventos").}}
            """)
        code, out, _ = self.check("docs")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Orphans (nothing else names them)"), [])
        self.assertEqual(section(out, "Section titles not found"),
                         ['texto/refs.bib:2: docs/a.md, section "Eventos": no such heading'])

    def test_org_links_written_paths_and_headings(self):
        self.repo.write("docs/a.org", "#+TITLE: A\n\n* Estado\n")
        self.repo.write("docs/README.org", """\
            #+TITLE: Notas

            [[file:a.org::*Estado][ok]], [[file:a.org::*Eventos][não]], =docs/a.org=.
            """)
        code, out, _ = self.check("docs")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"),
                         ['docs/README.org:3: org-link -> file:a.org::*Eventos: no heading "Eventos"'])
        self.assertIn('docs/a.org  3 lines  1 headings  out 0  in 1  "A"', out)

    def test_orphan_folder_without_entry_numbers_and_numbered_headings(self):
        self.repo.write("docs/README.md", "# Notas\n\n`docs/guias/a.md`\n")
        self.repo.write("docs/guias/a.md", "# A\n\n## 2.1 Instalação\n\nVer a seção 3.2 e veja abaixo.\n")
        self.repo.write("docs/guias/b.md", "# B\n")
        code, out, _ = self.check("docs")
        self.assertEqual(code, 0)
        self.assertEqual(section(out, "Orphans (nothing else names them)"), ["docs/guias/b.md"])
        self.assertEqual(section(out, "Folders with notes and no entry page"), ["docs/guias"])
        self.assertEqual(section(out, "Numbered headings"), ["docs/guias/a.md:3: 2.1 Instalação"])
        self.assertEqual(section(out, "References by number or position"),
                         ["docs/guias/a.md:5: seção 3.2", "docs/guias/a.md:5: veja abaixo"])

    def test_bare_file_name_is_not_reported_as_a_missing_path(self):
        self.repo.write("docs/README.md", "# Notas\n\nO peso fica no `refs.bib`; ver `docs/sumiu.md`.\n")
        _, out, _ = self.check("docs")
        self.assertEqual(section(out, "Written paths not found (may be examples or outside the repository)"),
                         ["docs/README.md:3: docs/sumiu.md"])

    def test_footnote_reference_definition_and_root_link(self):
        self.repo.write("docs/a.md", "# A\n")
        self.repo.write("docs/README.md", """\
            # Notas

            Ver [a][ref], [b][old], [c](/docs/a.md) e [d](/docs/sumiu.md).[^1]

            [ref]: a.md
            [old]: velha.md
            [^1]: Uma nota de rodapé.
            """)
        code, out, _ = self.check("docs")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"), [
            "docs/README.md:3: md-link -> /docs/sumiu.md: no such file",
            "docs/README.md:6: md-refdef -> velha.md: no such file"])

    def test_protocol_relative_url_is_external(self):
        self.repo.write("docs/README.md", """\
            # Notas

            Ver o [manual](//example.org/manual.md) e o [guia][g].

            [g]: //example.org/guia.md
            """)
        code, out, _ = self.check("docs")
        self.assertEqual(code, 0, out)
        self.assertEqual(dp.references(["[m](//example.org/m.md)"], "a.md"), [])

    def test_org_custom_id_is_the_only_target_of_a_hash_search(self):
        # The heading "Eventos" has the slug "eventos", but ::# looks up a
        # CUSTOM_ID, and only the first heading has one.
        self.repo.write("docs/a.org", "* Estado\n:PROPERTIES:\n:CUSTOM_ID: est\n:END:\n* Eventos\n")
        self.repo.write("docs/README.org", "[[file:a.org::#est][ok]] [[file:a.org::#eventos][não]]\n")
        _, out, _ = self.check("docs")
        self.assertEqual(section(out, "Broken links"),
                         ['docs/README.org:1: org-link -> file:a.org::#eventos: no CUSTOM_ID "eventos"'])

    def test_org_verbatim_written_path(self):
        self.repo.write("docs/README.org", "* Notas\n\nVer =docs/sumiu.org= e ~docs/README.org~.\n")
        _, out, _ = self.check("docs")
        self.assertEqual(section(out, "Written paths not found (may be examples or outside the repository)"),
                         ["docs/README.org:3: docs/sumiu.org"])

    def test_section_title_after_a_link_or_org_verbatim(self):
        self.repo.write("docs/a.md", "# A\n\n## Estado\n")
        self.repo.write("docs/b.org", "* Eventos\n")
        self.repo.write("docs/README.org", "Em =docs/b.org=, seção \"Eventos\"; em =docs/a.md=, seção \"Nada\".\n")
        self.repo.write("docs/c.md", "# C\n\nVer [a](a.md), seção \"Estado\", e [a](a.md), seção \"Nada\".\n")
        code, out, _ = self.check("docs")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Section titles not found"), [
            'docs/README.org:1: docs/a.md, section "Nada": no such heading',
            'docs/c.md:3: docs/a.md, section "Nada": no such heading'])

    def test_package_names_are_not_missing_paths(self):
        self.repo.write("docs/README.md", "# Notas\n\nUsa `@angular/core` e `docs/sumiu/`.\n")
        _, out, _ = self.check("docs")
        self.assertEqual(section(out, "Written paths not found (may be examples or outside the repository)"),
                         ["docs/README.md:3: docs/sumiu/"])

    def test_bare_file_name_in_a_list_counts_as_incoming(self):
        # The entry page of a small folder lists its notes by name, with no path.
        self.repo.write("notes/README.md", "# Notas\n\n- notas1.md\n- inexistente.md\n")
        self.repo.write("notes/notas1.md", "# Notas 1\n")
        # At the end of a sentence it counts; notas3.md.bak is another file.
        self.repo.write("notes/banco.md", "# Banco\n\nVer a seção 2 de notas2.md. Não o notas3.md.bak.\n")
        self.repo.write("notes/notas2.md", "# Notas 2\n")
        self.repo.write("notes/notas3.md", "# Notas 3\n")
        self.repo.write("notes/notas4.md", "# Notas 4\n")
        self.repo.write("notes/x.md", "Nem o notes/notas4.md.bak.\n")
        code, out, _ = self.check("notes")
        self.assertEqual(code, 0)
        self.assertEqual(section(out, "Orphans (nothing else names them)"),
                         ["notes/banco.md", "notes/notas3.md", "notes/notas4.md", "notes/x.md"])

    def test_html_page_links_and_anchors(self):
        self.repo.write("site/guia.html", """\
            <h1>Guia</h1>
            <h4 id="portas">Portas</h4>
            <a href="#portas">ok</a> <a href="#config">aqui</a>
            <a href="avancada.md">clique aqui</a> <a href="https://exemplo.org/x.md">FAQ</a>
            <pre>&lt;a href="exemplo.html"&gt;</pre> <code><a href="outro.html"></code>
            <script src="app.js?v=2"></script> <link href="estilo.css?v=3">
            <script src="sumiu.js">let x = '<a href="nao.html">';</script>
            """)
        self.repo.write("site/estilo.css", "")
        self.repo.write("site/app.js", "")
        code, out, _ = self.check("site")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"), [
            'site/guia.html:3: html-link -> #config: no anchor "config"',
            "site/guia.html:4: html-link -> avancada.md: no such file",
            "site/guia.html:7: html-link -> sumiu.js: no such file"])

    def test_anchor_defined_only_in_a_comment_is_reported(self):
        self.repo.write("docs/README.md", """\
            # Notas

            <!-- <a id="ghost"></a> -->
            Ver [a seção](#ghost).
            """)
        self.repo.write("site/index.html", """\
            <h1>Guia</h1>
            <!-- <p id="ghost"> -->
            <a href="#ghost">a seção</a>
            """)
        code, out, _ = self.check("docs", "site")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"), [
            'docs/README.md:4: md-link -> #ghost: no anchor "ghost"',
            'site/index.html:3: html-link -> #ghost: no anchor "ghost"'])

    def test_built_site_ignored_by_git_is_still_checked(self):
        self.repo.write(".gitignore", "_site/\n")
        self.repo.write("_site/index.html", '<a href="sumiu.html">x</a>\n')
        code, out, _ = self.check("_site")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"),
                         ["_site/index.html:1: html-link -> sumiu.html: no such file"])

    def test_repo_option_from_another_folder_keeps_the_root(self):
        self.repo.write("docs/README.md", "[x](sumiu.md)\n")
        self.repo.write("outros/a.md", "[y](sumiu.md)\n")
        with tempfile.TemporaryDirectory() as elsewhere:
            code, out, _ = self.repo.run(doc_links.main, "check", "--repo", str(self.repo.root), "docs",
                                         cwd=elsewhere)
            self.assertEqual(section(out, "Broken links"),
                             ["docs/README.md:1: md-link -> sumiu.md: no such file"])
            code, out, _ = self.repo.run(doc_links.main, "check", "--repo", str(self.repo.root), "/usr/share",
                                         cwd=elsewhere)
            self.assertEqual(code, 2)

    def test_dot_is_the_whole_repository_and_outside_is_not_walked(self):
        self.repo.write("docs/README.md", "[x](sumiu.md)\n")
        code, out, _ = self.check(".")
        self.assertEqual(section(out, "Broken links"),
                         ["docs/README.md:1: md-link -> sumiu.md: no such file"])
        # A root outside the repository given with --repo is not walked.
        self.repo.write("../irmao.md", "[z](sumiu.md)\n")
        code, _, _ = self.repo.run(doc_links.main, "check", "--repo", str(self.repo.root), "..")
        self.assertEqual(code, 2)

    def test_root_with_no_note_fails_loudly(self):
        self.repo.write("docs/README.md", "# Notas\n")
        self.assertEqual(self.check("vazio"),
                         (2, "", "doc_links: no Markdown, Org, or HTML file under vazio\n"))

    def test_html_entry_page_named_index_htm(self):
        self.repo.write("site/index.htm", '<a href="a.html">a</a> <a href="b.html">b</a>\n')
        self.repo.write("site/a.html", "<h1>A</h1>\n")
        self.repo.write("site/b.html", "<h1>B</h1>\n")
        _, out, _ = self.check("site")
        self.assertEqual(section(out, "Folders with notes and no entry page"), [])

    def test_setext_needs_a_text_line(self):
        lines = ["    código", "---", "", "<div>x</div>", "---"]
        self.assertEqual(dp.headings(lines, "md"), [])


class Refs(unittest.TestCase):

    def setUp(self):
        self.repo = Repo()
        self.repo.write("docs/plataformas.md",
                        "# Plataformas\n\n[início](README.md), [topo](plataformas.md#plataformas)\n"
                        "\n- README.md\n")
        self.repo.write("docs/README.md",
                        "# Notas\n\n[web](plataformas.md#web), `docs/plataformas.md`.\n\n- plataformas.md\n")
        self.repo.write("texto/intro.org", "Ver [[file:../docs/plataformas.md][plataformas]].\n")
        self.repo.write("texto/fontes/x.org", "(docs/plataformas.md, seção Web)\n")

    def tearDown(self):
        self.repo.close()

    def test_every_form_and_what_it_becomes(self):
        code, out, _ = self.repo.run(doc_links.main, "refs", "docs/plataformas.md",
                                     "--to", "docs/plataformas/README.md")
        self.assertEqual(code, 0)
        self.assertEqual(section(out, "References to docs/plataformas.md"), [
            "docs/README.md:3: written: docs/plataformas.md  =>  docs/plataformas/README.md",
            "docs/README.md:3: md-link: plataformas.md#web  =>  plataformas/README.md#web",
            "docs/plataformas.md:3: md-link: plataformas.md#plataformas  =>  README.md#plataformas",
            "texto/fontes/x.org:1: written: docs/plataformas.md  =>  docs/plataformas/README.md",
            "texto/intro.org:1: org-link: file:../docs/plataformas.md  =>  ../docs/plataformas/README.md",
        ])
        self.assertEqual(
            section(out, "Relative links inside docs/plataformas.md that change when it moves to "
                         "docs/plataformas/README.md"),
            ["docs/plataformas.md:3: README.md  =>  ../README.md"])
        # A bare name in prose is listed apart, never rewritten into a path,
        # and the moving note's own bare names are not relative links.
        self.assertEqual(
            section(out, "File names in prose that name docs/plataformas.md "
                         "(change by hand if its name changes)"),
            ["docs/README.md:5: plataformas.md"])


class RefsEdges(unittest.TestCase):

    def setUp(self):
        self.repo = Repo()

    def tearDown(self):
        self.repo.close()

    def test_bare_name_counts_only_beside_the_note(self):
        self.repo.write("LEIAME.md", "# Leia\n")
        self.repo.write("docs/n.md", "- LEIAME.md\n")
        _, out, _ = self.repo.run(doc_links.main, "refs", "LEIAME.md")
        self.assertEqual(section(out, "References to LEIAME.md"), [])
        self.assertEqual(section(out, "File names in prose that name LEIAME.md "
                                      "(change by hand if its name changes)"), [])
        self.assertEqual(section(out, "Other lines that mention LEIAME.md (check by hand)"),
                         ["docs/n.md:1: - LEIAME.md"])

    def test_query_only_link_points_to_its_own_page(self):
        self.repo.write("site/guia.html", '<h2 id="topo">Topo</h2>\n<a href="?p=2#nada">x</a>\n')
        code, out, _ = self.repo.run(doc_links.main, "check", "site")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Broken links"),
                         ['site/guia.html:2: html-link -> ?p=2#nada: no anchor "nada"'])
        _, out, _ = self.repo.run(doc_links.main, "refs", "site/guia.html", "--to", "site/sub/guia.html")
        self.assertNotIn("?p=2", out)

    def test_query_kept_in_the_moving_note_links(self):
        self.repo.write("docs/a.md", "# A\n")
        self.repo.write("docs/b.md", "[p](a.md?v=1#a)\n")
        _, out, _ = self.repo.run(doc_links.main, "refs", "docs/b.md", "--to", "docs/sub/b.md")
        self.assertEqual(
            section(out, "Relative links inside docs/b.md that change when it moves to docs/sub/b.md"),
            ["docs/b.md:1: a.md?v=1#a  =>  ../a.md?v=1#a"])

    def test_paths_with_spaces_keep_their_form(self):
        self.repo.write("docs/a b.md", "# A\n")
        self.repo.write("docs/n.md", "[x](<a b.md>) e [y](a%20b.md#a) e [z][r]\n\n[r]: <a b.md>\n")
        code, out, _ = self.repo.run(doc_links.main, "check", "docs")
        self.assertEqual((code, section(out, "Broken links")), (0, []))
        _, out, _ = self.repo.run(doc_links.main, "refs", "docs/a b.md", "--to", "docs/sub/a b.md")
        self.assertEqual(section(out, "References to docs/a b.md"), [
            "docs/n.md:1: md-link: a b.md  =>  sub/a b.md",
            "docs/n.md:1: md-link: a%20b.md#a  =>  sub/a%20b.md#a",
            "docs/n.md:3: md-refdef: a b.md  =>  sub/a b.md"])
        # The note that holds the links moves within its folder: nothing changes.
        _, out, _ = self.repo.run(doc_links.main, "refs", "docs/n.md", "--to", "docs/m.md")
        self.assertEqual(
            section(out, "Relative links inside docs/n.md that change when it moves to docs/m.md"), [])

    def test_a_space_in_the_new_path_is_escaped_in_a_bare_link(self):
        self.repo.write("docs/a.md", "# A\n")
        self.repo.write("docs/b.md", "[a](a.md) e [c](my%20notes/c.md)\n")
        self.repo.write("docs/my notes/c.md", "# C\n")
        _, out, _ = self.repo.run(doc_links.main, "refs", "docs/a.md", "--to", "docs/my notes/a.md")
        self.assertEqual(section(out, "References to docs/a.md"),
                         ["docs/b.md:1: md-link: a.md  =>  my%20notes/a.md"])
        _, out, _ = self.repo.run(doc_links.main, "refs", "docs/b.md", "--to", "docs/sub/b.md")
        self.assertEqual(
            section(out, "Relative links inside docs/b.md that change when it moves to docs/sub/b.md"),
            ["docs/b.md:1: a.md  =>  ../a.md", "docs/b.md:1: my%20notes/c.md  =>  ../my%20notes/c.md"])

    def test_query_string_survives_the_rewrite(self):
        self.repo.write("site/estilo.css", "")
        self.repo.write("site/guia.html", '<link href="estilo.css?v=3">\n')
        _, out, _ = self.repo.run(doc_links.main, "refs", "site/estilo.css", "--to", "site/css/estilo.css")
        self.assertEqual(section(out, "References to site/estilo.css"),
                         ["site/guia.html:1: html-link: estilo.css?v=3  =>  css/estilo.css?v=3"])


if __name__ == "__main__":
    unittest.main()
