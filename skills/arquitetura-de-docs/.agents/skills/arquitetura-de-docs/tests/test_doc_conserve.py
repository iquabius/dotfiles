"""Tests of scripts/doc_conserve.py. Standard library only, no network:

    python3 -m unittest discover -s tests -v      # from the skill's root

Point DOC_CONSERVE_SCRIPT at a copy of the script to check that a test fails
on a sabotaged version; DOCPARSE_SCRIPT does the same for the parser. Three
of the cases are the defects a mover script made in a real reorganization:
a title written twice, a fragment of a line repeated by the reflow, and a
structural line joined to the one before.
"""
import unittest

from helpers import Repo, load, section

doc_conserve = load("doc_conserve", "DOC_CONSERVE_SCRIPT")

NOTE = """\
# Fontes

Abre pela conclusão: o estado é a maior causa da complexidade
acidental (Moseley e Marks 2006, p. 1).

- Moseley e Marks: estado.
- Brooks: essência e acidente.

```sh
grep -B1 'peso = {central}' texto/refs.bib
```
"""


class Conserve(unittest.TestCase):

    def setUp(self):
        self.repo = Repo()
        self.repo.write("docs/a.md", NOTE, dedent=False)
        self.repo.commit()

    def tearDown(self):
        self.repo.close()

    def move(self, text):
        """docs/a.md moved to docs/fontes-a.md with TEXT as its content."""
        self.repo.git("mv", "docs/a.md", "docs/fontes-a.md")
        self.repo.write("docs/fontes-a.md", text, dedent=False)

    def conserve(self, *extra):
        return self.repo.run(doc_conserve.main, "--old", "docs/a.md",
                             "--new", "docs/fontes-a.md", *extra)

    def test_a_plain_move_is_conserved(self):
        self.move(NOTE)
        code, out, _ = self.conserve()
        self.assertEqual(code, 0, out)

    def test_title_written_twice_is_added(self):
        self.move("# Fontes\n\n" + NOTE)
        code, out, _ = self.conserve()
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Added"), ["docs/fontes-a.md:3: # Fontes"])

    def test_fragment_repeated_by_a_reflow_is_caught_in_para_mode(self):
        self.move(NOTE.replace("acidental (Moseley", "acidental acidental (Moseley"))
        code, out, _ = self.conserve("--unit", "para")
        self.assertEqual(code, 1)
        self.assertEqual(len(section(out, "Missing")), 1)
        self.assertEqual(len(section(out, "Added")), 1)

    def test_structural_line_joined_to_the_one_before_is_caught_in_para_mode(self):
        before = "**Estado**:\nO que o programa lembra.\n_Avoid_: memória\n"
        self.repo.write("docs/a.md", before, dedent=False)
        self.repo.commit()
        self.move("**Estado**:\nO que o programa lembra. _Avoid_: memória\n")
        # --allow-rewrap, so only the structural mark can catch the join.
        code, out, _ = self.conserve("--unit", "para", "--allow-rewrap")
        self.assertEqual(code, 1, out)

    def test_reflow_of_a_changed_paragraph_passes_in_para_mode(self):
        self.move(NOTE.replace("Abre pela conclusão: o estado é a maior causa da complexidade\nacidental",
                               "Abre pela conclusão: o estado é a maior\ncausa da complexidade acidental"))
        code, out, _ = self.conserve("--unit", "para", "--allow-rewrap")
        self.assertEqual(code, 0, out)

    def test_reflow_of_an_unchanged_paragraph_is_reported(self):
        self.move(NOTE.replace("complexidade\nacidental", "complexidade acidental"))
        code, out, _ = self.conserve("--unit", "para")
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Rewrapped without a change of text"),
                         ["docs/fontes-a.md:3: Abre pela conclusão: o estado é a maior causa da "
                          "complexidade acidental (Moseley e Marks 2006, p. 1)."])

    def test_code_block_is_compared_byte_for_byte(self):
        self.move(NOTE.replace("grep -B1 'peso", "grep -B1  'peso"))
        code, out, _ = self.conserve("--unit", "para")
        self.assertEqual(code, 1)
        self.assertEqual(len(section(out, "Missing")), 1)

    def test_path_swap_passes_with_ignore_links_and_a_text_change_does_not(self):
        self.repo.write("docs/a.md", NOTE + "\nVer [b](b.md) e `docs/b.md`.\n", dedent=False)
        self.repo.commit()
        self.move(NOTE + "\nVer [b](../outro/b.md) e `docs/outro/b.md`.\n")
        self.assertEqual(self.conserve()[0], 1)
        code, out, _ = self.conserve("--ignore-links")
        self.assertEqual(code, 0, out)
        self.repo.write("docs/fontes-a.md", NOTE + "\nVeja [b](../outro/b.md) e `docs/outro/b.md`.\n",
                        dedent=False)
        self.assertEqual(self.conserve("--ignore-links")[0], 1)

    def test_declared_new_line_is_allowed(self):
        self.move(NOTE + "\nVeio de `docs/a.md` em 2026-10-16.\n")
        self.assertEqual(self.conserve()[0], 1)
        code, out, _ = self.conserve("--allow", r"^Veio de ")
        self.assertEqual(code, 0, out)

    def test_hygiene_counts_only_what_got_worse(self):
        self.move(NOTE.replace("\n\n- Moseley", "\n\n\n- Moseley").rstrip("\n"))
        code, out, _ = self.conserve()
        self.assertEqual(code, 1)
        self.assertEqual(section(out, "Hygiene, worse than before"),
                         ["docs/fontes-a.md:6: double blank line", "docs/fontes-a.md: no final newline"])

    def test_words_joined_by_a_reflow_are_caught_in_para_mode(self):
        self.move(NOTE.replace("complexidade\nacidental", "complexidadeacidental"))
        code, out, _ = self.conserve("--unit", "para", "--allow-rewrap")
        self.assertEqual(code, 1, out)

    def test_bold_label_with_the_colon_inside_keeps_its_line(self):
        self.repo.write("docs/a.md", "Texto do aviso.\n**Nota:** fica no cofre.\n", dedent=False)
        self.repo.commit()
        self.move("Texto do aviso. **Nota:** fica no cofre.\n")
        code, out, _ = self.conserve("--unit", "para", "--allow-rewrap")
        self.assertEqual(code, 1, out)

    def test_fence_indented_in_a_list_item_is_code(self):
        item = "- Rode:\n\n    ```sh\n    npm  install\n    ```\n"
        self.repo.write("docs/a.md", item, dedent=False)
        self.repo.commit()
        self.move(item.replace("npm  install", "npm install"))
        # --allow-rewrap, so only the code comparison can catch the change.
        code, out, _ = self.conserve("--unit", "para", "--allow-rewrap")
        self.assertEqual(code, 1, out)

    def test_angle_link_swapped_with_ignore_links(self):
        self.repo.write("docs/a.md", "Ver [b](<b c.md>) e [d][r].\n\n[r]: <d e.md>\n", dedent=False)
        self.repo.commit()
        self.move("Ver [b](<../b c.md>) e [d][r].\n\n[r]: <../d e.md>\n")
        self.assertEqual(self.conserve()[0], 1)
        code, out, _ = self.conserve("--ignore-links")
        self.assertEqual(code, 0, out)

    def test_table_row_split_by_a_reflow_is_caught_in_para_mode(self):
        before = "# A\n\n| b | `docs/b.md` com uma descrição longa |\n| c | d |\n"
        self.repo.write("docs/a.md", before, dedent=False)
        self.repo.commit()
        self.move("# A\n\n| b | `docs/outra/b.md`\ncom uma descrição longa |\n| c | d |\n")
        code, out, _ = self.conserve("--unit", "para", "--ignore-links", "--allow-rewrap")
        self.assertEqual(code, 1, out)
        self.repo.write("docs/fontes-a.md", before.replace("docs/b.md", "docs/outra/b.md"),
                        dedent=False)
        code, out, _ = self.conserve("--unit", "para", "--ignore-links")
        self.assertEqual(code, 0, out)

    def test_external_url_swapped_is_not_a_path_swap(self):
        before = "Ver [m](https://a.example/m) e [n][r].\n\n[r]: //a.example/n\n"
        self.repo.write("docs/a.md", before, dedent=False)
        self.repo.commit()
        self.move(before)
        self.assertEqual(self.conserve("--ignore-links")[0], 0)
        self.repo.write("docs/fontes-a.md", before.replace("a.example/m", "b.example/m"),
                        dedent=False)
        self.assertEqual(self.conserve("--ignore-links")[0], 1)
        self.repo.write("docs/fontes-a.md", before.replace("a.example/n", "b.example/n"),
                        dedent=False)
        self.assertEqual(self.conserve("--ignore-links")[0], 1)

    def test_link_whose_text_is_its_target(self):
        self.repo.write("docs/a.md", "Ver [b.md](b.md).\n", dedent=False)
        self.repo.commit()
        self.move("Ver [b.md](../b.md).\n")
        code, out, _ = self.conserve("--ignore-links")
        self.assertEqual(code, 0, out)

    def test_bare_name_swapped_in_a_list_only_for_the_notes_moved(self):
        self.repo.write("docs/README.md", "- notas1.md\n- emacs.org\n", dedent=False)
        self.repo.write("docs/notas1.md", "# Notas\n", dedent=False)
        self.repo.commit()
        self.repo.git("mv", "docs/notas1.md", "docs/rodar-localmente.md")
        self.repo.write("docs/README.md", "- rodar-localmente.md\n- emacs.org\n", dedent=False)
        args = ("--ignore-links", "--old", "docs/README.md", "docs/notas1.md",
                "--new", "docs/README.md", "docs/rodar-localmente.md")
        code, out, _ = self.repo.run(doc_conserve.main, *args)
        self.assertEqual(code, 0, out)
        # A word that merely ends in .org is text, not a link to a moved note.
        self.repo.write("docs/README.md", "- rodar-localmente.md\n- orgmode.org\n", dedent=False)
        self.assertEqual(self.repo.run(doc_conserve.main, *args)[0], 1)

    def test_retitle_declares_the_old_heading_and_the_new(self):
        self.move(NOTE.replace("# Fontes", "# Fontes do estado"))
        self.assertEqual(self.conserve()[0], 1)
        code, out, _ = self.conserve("--allow-missing", "^# Fontes$", "--allow", "^# Fontes do estado$")
        self.assertEqual(code, 0, out)

    def test_retitle_of_a_heading_glued_to_its_paragraph(self):
        self.repo.write("docs/a.md", "# Fontes\nAbre pela conclusão.\n", dedent=False)
        self.repo.commit()
        self.move("# Fontes do estado\nAbre pela conclusão.\n")
        code, out, _ = self.conserve("--unit", "para", "--allow-missing", "^# Fontes$",
                                     "--allow", "^# Fontes do estado$")
        self.assertEqual(code, 0, out)

    def test_allow_missing_cannot_hide_a_lost_paragraph(self):
        self.move(NOTE.replace("- Brooks: essência e acidente.\n", ""))
        # The new list matches --allow; the old one has a line no pattern declares.
        code, out, _ = self.conserve("--unit", "para", "--allow-missing", "^- Moseley",
                                     "--allow", "^- Moseley")
        self.assertEqual(code, 1, out)

    def test_setext_heading_is_a_unit_of_two_lines(self):
        for title in ("Fontes", "**Fontes**"):
            self.repo.write("docs/a.md", f"{title}\n------\nAbre pela conclusão.\n", dedent=False)
            self.repo.commit()
            self.move(f"{title} do estado\n----------------\nAbre pela conclusão.\n")
            code, out, _ = self.conserve("--unit", "para", "--allow-missing", r"^(\*\*)?Fontes(\*\*)?$|^-+$",
                                         "--allow", r"^(\*\*)?Fontes(\*\*)? do estado$|^-+$")
            self.assertEqual(code, 0, out)
            self.repo.git("mv", "docs/fontes-a.md", "docs/a.md")

    def test_org_heading_retitle_is_a_unit_of_one_line(self):
        self.repo.write("docs/a.org", "* Fontes\nAbre pela conclusão.\n", dedent=False)
        self.repo.commit()
        self.repo.git("mv", "docs/a.org", "docs/b.org")
        self.repo.write("docs/b.org", "* Fontes do estado\nAbre pela conclusão.\n", dedent=False)
        code, out, _ = self.repo.run(doc_conserve.main, "--old", "docs/a.org", "--new", "docs/b.org",
                                     "--unit", "para", "--allow-missing", r"^\* Fontes$",
                                     "--allow", r"^\* Fontes do estado$")
        self.assertEqual(code, 0, out)

    def test_setext_underline_joined_to_its_title_is_caught(self):
        self.repo.write("docs/a.md", "Título\n------\n", dedent=False)
        self.repo.commit()
        self.move("Título ------\n")
        code, out, _ = self.conserve("--unit", "para", "--allow-rewrap")
        self.assertEqual(code, 1, out)

    def test_old_files_by_absolute_path(self):
        self.move(NOTE)
        code, out, _ = self.repo.run(doc_conserve.main, "--old", str(self.repo.root / "docs/a.md"),
                                     "--new", "docs/fontes-a.md")
        self.assertEqual(code, 0, out)

    def test_old_files_by_a_path_through_a_symlink(self):
        # The macOS $TMPDIR is one: /var is a link to /private/var.
        self.move(NOTE)
        link = self.repo.root.parent / "elo"
        link.symlink_to(self.repo.root)
        code, out, _ = self.repo.run(doc_conserve.main, "--old", str(link / "docs/a.md"),
                                     "--new", "docs/fontes-a.md")
        self.assertEqual(code, 0, out)

    def test_old_files_by_a_folder_now_a_link_to_where_it_moved(self):
        # The old file is the one git knows by that path at REV, not the
        # one the link leads to now.
        (self.repo.root / "docs").rename(self.repo.root / "notas")
        (self.repo.root / "docs").symlink_to("notas")
        code, out, _ = self.repo.run(doc_conserve.main, "--old", "docs/a.md",
                                     "--new", "notas/a.md")
        self.assertEqual(code, 0, out)

    def test_old_files_through_a_symlink_and_by_a_folder_now_a_link(self):
        (self.repo.root / "docs").rename(self.repo.root / "notas")
        (self.repo.root / "docs").symlink_to("notas")
        link = self.repo.root.parent / "elo"
        link.symlink_to(self.repo.root)
        code, out, _ = self.repo.run(doc_conserve.main, "--old", str(link / "docs/a.md"),
                                     "--new", "notas/a.md")
        self.assertEqual(code, 0, out)

    def test_old_files_by_a_folder_now_a_link_to_the_root(self):
        # The walk stops at the first folder from the top that resolves to
        # the root, and not at docs, which resolves to it too.
        (self.repo.root / "docs/a.md").rename(self.repo.root / "a.md")
        (self.repo.root / "docs").rmdir()
        (self.repo.root / "docs").symlink_to(".")
        code, out, _ = self.repo.run(doc_conserve.main, "--old", "docs/a.md", "--new", "a.md")
        self.assertEqual(code, 0, out)

    def test_old_files_in_a_repository_whose_name_ends_in_a_space(self):
        spaced = self.repo.root.with_name("repo ")
        self.repo.root.rename(spaced)
        self.repo.root = spaced
        self.move(NOTE)
        code, out, _ = self.repo.run(doc_conserve.main, "--old", str(spaced / "docs/a.md"),
                                     "--new", "docs/fontes-a.md")
        self.assertEqual(code, 0, out)

    def test_old_file_missing_at_rev_is_named_once(self):
        with self.assertRaises(SystemExit) as e:
            self.repo.run(doc_conserve.main, "--old", "docs/nao.md", "--new", "docs/a.md")
        self.assertEqual(str(e.exception).count("HEAD:docs/nao.md"), 1, e.exception)

    def test_old_files_from_the_working_tree(self):
        self.repo.write("docs/copia.md", NOTE, dedent=False)
        code, out, _ = self.repo.run(doc_conserve.main, "--rev", "-", "--old", "docs/a.md",
                                     "--new", "docs/copia.md")
        self.assertEqual(code, 0, out)


if __name__ == "__main__":
    unittest.main()
