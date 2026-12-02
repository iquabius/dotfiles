# Reorganização — executar a mudança que o autor aprovou

O `caso-tcc.md` documenta defeitos de uma reorganização real que deram
origem a regras daqui. Nos defeitos dos scripts que moviam o texto (o
título escrito duas vezes, os fragmentos repetidos, a linha de glossário
juntada à de cima), a conferência que os próprios scripts faziam passou
com os erros, e quem os achou foi a leitura do diff e da abertura das
notas; a comparação feita à parte provou depois que a nova quebra de
linhas conservou as palavras. Os links relativos que a troca de caminho
quebrou, só uma revisão posterior os achou.

Rode os scripts a partir da raiz do repositório. Os dois usam só a
biblioteca padrão do Python; `SKILL`, abaixo, é o diretório desta skill.

## Antes do primeiro commit

1. **Ramo**, como a casa faz; sem convenção declarada, crie um ramo de
   tarefa. O ciclo de revisão da casa, se houver, vale para a reorganização
   como para qualquer mudança.
2. **Linha de base.** Registre de onde você parte e o que já estava
   quebrado, para que a conferência final conte só o que você quebrou:

   ```sh
   base=$(git rev-parse HEAD)
   python3 SKILL/scripts/doc_links.py check docs > /tmp/links-before.txt
   ```

3. **O plano como tabela**, combinado com o autor: caminho velho, caminho
   novo, que seções se dividem ou se juntam onde, e que commit faz o quê.
   O sim do pedido cobre as mudanças que ele já decidiu. Confirme com o
   autor só o que ficou em aberto, como o que fica numa fusão e nomes
   novos.
   Toda linha que vai ser nova (uma abertura, uma frase de link, uma data
   tirada de um título) se declara aqui, para que a conservação possa
   permitir exatamente essas.
4. **Referências que chegam, nas duas formas**, para todo arquivo que muda
   de lugar:

   ```sh
   python3 SKILL/scripts/doc_links.py refs docs/old.md --to docs/sub/new.md
   ```

   Ele busca referências reconhecidas em `.md`, `.markdown`, `.org`,
   `.html`, `.htm`, `.txt`, `.rst`, `.tex`, `.bib` e `.adoc`, fora de blocos
   de código, e lista menções soltas a conferir à mão e os links relativos
   de dentro do arquivo movido, que mudam porque ele muda de lugar. Use
   busca textual complementar nos demais formatos. Caminhos em arquivos
   que o ramo não pode tocar vão para a lista dos que estão fora do alcance
   (abaixo).

## A série de commits

Um tipo de mudança por commit, para que cada um se confira contra o próprio
invariante. A ordem de costume:

| Commit | O que faz | Invariante, e a conferência |
|---|---|---|
| 1. Mover | `git mv`, mais só a troca mecânica de caminhos nas duas formas de link, mais a nova quebra de linhas que os caminhos mais longos forçaram | texto conservado a menos dos links: `doc_conserve.py --unit para --ignore-links`; depois `doc_links.py check` sem links quebrados novos |
| 2. Retitular no lugar | tirar números e datas dos títulos (a data vai para a primeira frase da seção); retitular | toda referência por título ainda se resolve: `doc_links.py check`; conservação com cada título velho em `--allow-missing` e cada título novo e frase datada em `--allow` (declare o texto e o sublinhado do título setext; no modo `para`, ambos formam uma unidade e todas as linhas precisam ser permitidas) |
| 3. Dividir ou juntar | dividir uma nota, juntar duas | `doc_conserve.py` sobre todas as entradas e todas as saídas juntas |
| 4. Escrever | aberturas, linhas de tipo, a página de entrada, frases de link | nenhuma mecânica: é o commit que um revisor lê como prosa |
| 5. Registrar | a linha das regras da casa, o registro de decisão | nenhuma mecânica |

Misturá-los esconde defeitos: uma mudança de lugar que também reescreve um
parágrafo não se prova pela conservação, e um revisor lendo um diff de 2.000
linhas atrás das três frases novas vai deixá-las passar.

## Conservação

Em cada commit, compare com o estado imediatamente anterior à mudança:
antes de editar, atualize `base=$(git rev-parse HEAD)` e use os caminhos
daquele estado em `--old`. Depois de commitar, use o pai do commit em
`--rev`. A linha de base inicial dos links continua a mesma para a
conferência final.

```sh
python3 SKILL/scripts/doc_conserve.py --rev "$base" \
    --old docs/a.md docs/b.md --new docs/sub/a.md docs/b.md \
    --unit para --ignore-links --allow '^Movido de '
```

- Os `--old` se leem do git em `--rev`, então caminhos movidos e apagados
  ainda funcionam; os `--new`, da árvore de trabalho.
- Modo `line` para uma mudança de lugar sem refazer a quebra de linhas;
  modo `para`, quando a quebra de linhas foi refeita: ele colapsa cada
  sequência de caracteres em branco num espaço só e compara cada parágrafo
  nessa forma, então uma quebra de linhas refeita passa e uma palavra
  perdida ou repetida não passa.
- No modo `para`, um bloco de código mantém a disposição das linhas,
  inclusive uma cerca recuada dentro de um item de lista, mas finais de
  linha são normalizados e espaços finais são removidos. Uma linha que
  abre um item de lista, título, linha de tabela ou rótulo (`_Avoid_:`,
  `**Nota:**`) guarda uma marca, então juntá-la à linha anterior é uma
  diferença. Os espaços se colapsam num, nunca em nenhum, então duas
  palavras juntadas numa só também são uma diferença.
- **Quebra de linhas refeita sem mudança de texto** reprova a conferência:
  uma nova quebra de linhas tocou um parágrafo que não mudou. Use
  `--allow-rewrap` só quando a casa decidiu refazer a quebra de linhas de
  tudo, num commit próprio.
- **Higiene** reprova o aumento do total por categoria: linhas em branco
  duplas, espaços finais (ambos fora de blocos de código) e arquivos sem
  quebra de linha final. Isso não garante ausência de novos defeitos
  individuais.
- `--allow REGEX` declara unidades novas (a data tirada de um título para
  uma frase, "Movido de `docs/x.md` em 2026-10-16."), e
  `--allow-missing REGEX` declara as removidas (o título velho que uma
  retitulação trocou, uma linha de tipo que o plano tira). No modo `para`,
  cada linha não vazia da unidade precisa corresponder a uma regex
  declarada. Qualquer outra coisa é defeito até ser explicada, e é no plano
  que ela se explica: uma regex que casa com mais do que as linhas do plano
  esconde uma perda.
- Numa fusão de duplicatas, declare no plano o arquivo e o trecho de cada
  cópia removida, quantas ocorrências saem e onde fica a cópia mantida.
  Use uma regex por linha removida, gerada com `re.escape` e ancorada em
  `^` e `$`, em `--allow-missing`; no modo `para`, cubra todas as linhas
  da unidade. A regex não limita quantas cópias podem sumir: confira
  também as contagens antes e depois de cada trecho permitido, incluindo
  a presença da cópia mantida. Não use uma regex ampla para a fusão.

O que o caso de origem mostrou: os scripts erraram, e a conferência de cada um
passou com os erros. O que movia as seções escreveu duas vezes o título de cada
nota (acrescentou um, e o preâmbulo já tinha um); o que trocava as referências e
refazia a quebra repetiu fragmentos de uma linha onde duas referências caíram
num parágrafo e juntou numa só a linha do termo de uma entrada de glossário e a
linha "_Avoid_" dela. O agente os achou lendo o diff e a abertura das notas; a
comparação com os brancos colapsados provou depois que a quebra refeita
conservou as palavras.

## Quebra de linhas

Quando os caminhos ficam mais longos e a casa quebra as linhas numa coluna
fixa (72 ou 80), as linhas transbordam. Refaça a quebra de linhas só:

- parágrafos cujo texto mudou neste commit;
- fora de blocos de código (cercados ou `#+begin_`), tabelas, front matter
  e títulos;
- nunca através de uma linha estrutural: cada item de lista, linha de
  rótulo ou linha de glossário continua sendo uma linha própria, e a
  continuação de um item de lista mantém o recuo.

Depois prove com o modo `para`. Uma ferramenta de refazer a quebra de linhas
que ignora estas regras (como o `fmt`) pode passar numa leitura. A
conferência reprova a linha com estrutura que ela juntou à de cima e a
linha de tabela começada por `|` que ela partiu; a linha de tabela sem
`|` no começo e a continuação de lista que perdeu o recuo, só a leitura
do diff pega.

## A troca de caminho, nas duas formas

Uma troca de caminho que trata caminhos como texto
(`sed 's|docs/x\.md|docs/sub/x.md|g'`) conserta os caminhos escritos e deixa
sem conserto os links relativos, cujo texto depende de onde fica o arquivo
que cita (`](x.md#web)` em `docs/a.md`). No caso de origem, oito links
relativos de uma nota ficaram quebrados desse jeito, e só uma revisão os
pegou. Então:

1. rode o `doc_links.py refs <old> --to <new>`: ele só lista o que cada
   referência vira; faça as trocas à mão ou com outra ferramenta e
   confira-as com o `check`;
2. lembre dos links relativos do próprio arquivo que muda de lugar
   (listados no fim da saída do `refs`);
3. rode o `doc_links.py check` depois do commit e compare com a linha de
   base: nenhum link quebrado novo, nenhum título novo não achado.

## Conteúdo desatualizado não é arranjo

Movendo notas, você vai achar tabelas desatualizadas, afirmações que já não
valem, uma lista que promete o que a tabela não tem. Movê-las como estão
mantém a mudança de lugar comprovável. Anote cada uma (arquivo, o que está
desatualizado, desde quando) numa tarefa do rastreador da casa; sem
rastreador, numa seção "Pendências" do resumo da execução, para uma mudança
própria. O texto que a própria mudança de lugar tornou falso (uma frase que
diz "esta nota cobre web, Android e desktop" depois que a parte de desktop
saiu) também se corrige, mas no commit de escrita, nunca no de mudança de
lugar, e declarado ali.

## Fora do alcance: referências que o ramo não pode tocar

Alguns arquivos que citam moram onde este ramo não pode escrever: outro
checkout, um diretório reservado a outra tarefa, outro repositório. Mande
ao dono deles uma lista exata:

```
file                      old text                    new text
texto/intro.org:42        docs/plataformas.md         docs/plataformas/README.md
texto/fontes/x.org:15     (docs/plataformas.md, …)    (docs/plataformas/README.md, …)
```

e, depois dos dois merges, faça grep dos caminhos velhos: o resultado tem de
sair vazio fora das seções de histórico.

## Depois do último commit

- O `doc_links.py check` não mostra nenhum link quebrado ou título que a
  linha de base não tinha. Confira também se a mudança tornou alguma nota
  inalcançável a partir da entrada; a ausência de órfãs novas é uma
  verificação diferente e insuficiente.
- A página de entrada, a convenção de colocação nas regras da casa e o
  registro de decisão são ofertas, não itens obrigatórios da execução.
  Faça-os só se o autor disser sim; o registro segue o Passo 6.
- Revise a série inteira com o processo de revisão da casa; sem ele,
  confira o diff de cada commit pelo invariante da tabela e seus links
  contra a linha de base. Um commit que conserta um defeito de outro
  anterior do mesmo ramo se dobra nele antes do merge, se a casa condensa
  os ramos.
- Entregue um resumo da execução: mudanças e commits, conferências rodadas
  e resultados, pendências e referências fora do alcance. A execução não
  pede o relatório de revisão com faixa.
