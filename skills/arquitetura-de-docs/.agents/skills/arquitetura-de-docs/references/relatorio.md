# Relatório — o cartão, o modelo, as opções, o registro

A forma segue o `relatorio.md` da revisao-de-usabilidade, para que uma
revisão de uma tela e uma revisão da documentação dela se leiam e se
busquem do mesmo jeito. A prosa vai na língua do usuário; os IDs e os graus
ficam como estão escritos aqui; as citações, na língua da própria
documentação.

## O cartão de achado

```
### <n>. <ID-DA-CHECAGEM> — <título de uma linha nas palavras da persona>
Onde:       <caminho:linha | caminho, título "…" | "texto citado, literal" | o comando que contou>
Errado:     <o que está errado, especificamente>
Custa:      <o que isso faz à tarefa da persona, nas palavras dela>
Persona:    <autor que volta | agente a frio | novato | visitante do site>
Atividade:  <busca | compreensão | colocação | modificação | transcrição | design exploratório>   (obrigatória nos cartões de DC)
Cita:       <teste do porta-malas de Krug | Nielsen nº n | DC e fonte, página | regra da casa, caminho | palpite>
Severidade: <0–4> — frequência <…>, impacto <…>, persistência <…> (em portões: portão, sem número)
Grau:       [Medido] | [Observado] | [Julgamento] | [Afirmado]
Conserto:   Antes   — <atual>
            Depois  — <proposto>
            Por quê — <uma linha, com o custo se o conserto troca uma dimensão>
            (operação: renomear | mover | juntar | dividir | retitular | religar | desduplicar | reordenar | acrescentar entrada | acrescentar linha de tipo | remover)
```

Regras: uma citação tem de se achar de novo byte a byte; uma contagem tem de
vir com o comando, ou o grau cai para `[Julgamento]`; um fato ganha um cartão,
com todas as citações dele; um cartão que só repete o que a documentação já diz
é descartado. Sem citação, não há cartão; o `palpite` em Cita conta como
citação de um juízo que se pode apontar, com grau `[Julgamento]` (seção
"Nunca" do SKILL.md).

## O modelo de relatório

```
# Revisão de arquitetura de docs — <o que foi revisado>

**Escopo:** <página | notas sobre um assunto | árvore | reorganização (ramo, plano)>; <N arquivos, M linhas>
**Destino:** <.md/.org cru | renderizado por forja | site HTML | PDF>
**Persona(s):** <nome>, tarefas: "<nas palavras dela>", … <(supostas pelo revisor) quando o usuário não deu nenhuma>
**Regras da casa:** <arquivos lidos, ou "nenhuma declarada; conferência de registro inerte">
**Lentes rodadas:** <lista>; puladas: <lista, com o porquê>
**Inventário:** <comando do doc_links.py e as contagens dele, ou o que se fez no lugar>

## Veredito: <Alto risco | Precisa de trabalho | Sólido>
<uma frase: a falha de portão, ou o pior cartão>

## Corrija isto primeiro
<uma mudança e os cartões que ela fecha>

## Achados (em ordem)
<no máximo seis cartões, severidade decrescente>

## Opções (só quando o conserto é estrutural)
<o bloco de opções abaixo>

## Manter
<MANTER:<id> — o que funciona e tem de sobreviver aos consertos>

## Não avaliado
<renderizadores não conferidos, PDFs não abertos, personas puladas, DCs sem nada achado e o que foi olhado>

## Encaminhamentos
- revisao-rigorosa: <scripts ou código de build, ou "nenhum">
- matriz-de-decisao: <uma bifurcação que o autor quer arbitrada, ou "nenhuma">
- banca / skill de prosa: <um texto que precisa de oficina ou de trabalho de frase, ou "nenhum">

## Registro de decisão (oferecido)
<o registro abaixo, ou "nenhuma decisão mudou">

## Apêndice (só além de seis achados)
<uma linha por cartão: ID · onde · severidade · grau>
```

## Faixas do veredito

| Faixa | Regra |
|---|---|
| **Alto risco** | qualquer falha de portão, ou qualquer cartão de severidade 4 |
| **Precisa de trabalho** | qualquer cartão de severidade 3, ou três ou mais em severidade 2 |
| **Sólido** | nada acima de severidade 2, e menos de três em 2 |

A faixa segue os cartões. "Nenhum achado" é um resultado válido, relatado
com o que foi conferido.

## O bloco de opções

Quando o conserto é uma taxonomia, um arranjo de pastas ou um esquema de
nomes, a decisão é do autor. Apresente:

```
| Opção | Critério de colocação | A favor | Custo |
|---|---|---|---|
| A — <nome> | <a regra que uma nota nova segue> | <o argumento mais forte, fatos primeiro> | <o que ela quebra ou dificulta> |
| B — …
Recomendação: <opção>, porque <o argumento que decide, com os fatos por trás>.
```

Os fatos que se podem conferir (uma contagem, uma ferramenta que recusa uma
forma, um diretório que a mudança não pode tocar, os arquivos que um commit
passado teve de editar) são rotulados como fatos; as preferências, como
preferências. Quando o autor está dividido, mostre uma tarefa real sob cada
opção: o mesmo link na página de entrada, e o que o leitor acha atrás dele
em A e em B. O ponto mais forte de uma opção recusada muitas vezes sobrevive
como convenção dentro da escolhida; diga isso.

## Registro de decisão (oferecido, nunca escrito sem pedido)

Ofereça depois que o autor escolher a opção; escreva só com o sim para o
registro. Havendo formato de ADR da casa, ele manda; senão, havendo a skill
`adr` instalada, use a forma dela. Sem ambos:

```
<data> — <decisão>. D: <quem decidiu>.
Critério: <a regra de colocação, como um novato a aplicaria>.
Recusadas: <opção — o argumento a favor — por que não>, …
Custo: <o que a decisão dificulta, e o que tem de mudar junto com o quê>.
Base: <esta revisão>.
```
