# Modelo do cartucho do laço de operação

O cartucho mora no repositório, num arquivo de Markdown que o
`AGENTS.md` (ou o `CLAUDE.md`) da raiz aponta numa linha como esta:

```markdown
O cartucho do laço de operação (skill `laco-de-operacao`) está em
[<caminho>](<caminho>).
```

Copie as seções abaixo na ordem, uma por item do contrato da skill, e
troque cada `<…>` pelo que vale no repositório. Um item que não se
aplica fica com "nenhum" e o motivo, e não sai do arquivo: o agente que
não o acha declara um mínimo e avisa. O que o `AGENTS.md` já descreve
(o rito do merge, a lista de caminhos revisados) se aponta, e não se
copia.

---

```markdown
# Cartucho do laço de operação: <repositório>

Lido pela skill `laco-de-operacao`. Revisto em <data>.

## 1. Comandos de teste

- Suíte inteira: `<comando>`, rodado em <host, contêiner, pasta>.
- Um arquivo: `<comando> <arquivo>`.
- Um caso: `<comando com o filtro>`.

## 2. Comandos de verificação

- `<lint>`, `<tipos>`, `<montagem>`.
- O teste do portão de revisão: `<comando>`, que escolhe as suítes pelo
  diff do ramo (ou "nenhum portão").

## 3. Formato dos cenários

<Onde a especificação mora e como se escreve um cenário: a
especificação do OpenSpec com `describe` e `it`; o `.feature` em
Gherkin ligado ao Vitest pelo `@amiceli/vitest-cucumber`; o `@test` do
bats com o nome do caso; ou "nenhum", com o critério de aceite em prosa
na tarefa.> A costura por onde o cenário testa: <a interface pública,
o comando, a função exportada>.

## 4. TDD

- Estado: ligado (o padrão) | desligado, porque <motivo>.
- Mudança de comportamento, aqui: <o que conta>.
- Fora do TDD: <a parte>, porque <motivo>, até <a tarefa ou o ADR que a
  revê>.

## 5. A prova do vermelho

- Conta: <a marca da falha de asserção na saída do executor, por
  exemplo `AssertionError` com `expected … to …`, ou o `not ok` com a
  linha do `[ … ]`>.
- Não conta: <as marcas da falha de montagem: import que não resolve,
  erro de sintaxe, comando que não existe, passo sem definição>.

## 6. A força

- Nível: só a regra | portão de revisão | hook que barra a edição.
- Fase: avisa | bloqueia, desde <data>.
- No portão de revisão: <o script que roda o teste novo no commit pai
  do código e espera a falha, e o que ele faz com o commit que muda
  comportamento sem um commit de teste antes>.

## 7. A sabotagem

- Como: <a variável de ambiente que troca o arquivo testado por uma
  cópia, ou o passo à mão>.
- Quando é exigida: <todo teste novo, só o teste escrito depois do
  código, ou nunca>.

## 8. Revisão e merge

<O ponteiro para a seção do `AGENTS.md` que diz o que dispara a
revisão, o comando que marca a ponta e o rito do merge.>
```
