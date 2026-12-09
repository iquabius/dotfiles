# Procedimento de extração

Aplique um achado aceito por vez. Não junte mudanças sem relação numa
reescrita só.

## Uma linha mais um documento

1. Escreva `docs/<assunto>.md` com o procedimento extraído: comandos,
   tabelas, instalação, casos de borda. A justificativa da estrutura do
   arquivo raiz não vai aí; vai para o documento de convenções.
2. Troque o bloco extraído por uma ou duas frases:
   - a regra que vale sempre, plana, com o "nunca" quando um agente
     erraria isso numa execução avulsa;
   - o link para o documento novo;
   - a dica de carregamento, que diz quando vale trazer o documento para
     o contexto (opções, instalação, revisão de código que chama muitas
     ferramentas de linha de comando). A dica nunca é o único lugar onde
     a regra existe.
3. Tire as marcas d'água em HTML e os comentários "não altere". O texto
   passa a ser do projeto de destino.
4. Conserte as referências `§` se um título mudou de lugar ou de nome.
   Cada referência `§` dos limites ainda tem de apontar para um título
   do mesmo arquivo. Conserte também os links relativos do trecho que
   mudou de pasta, para apontarem aos mesmos arquivos de antes.
5. Conte as linhas de novo e confira a meta (*A meta de linhas*, no
   SKILL.md).

## Movimento lateral

Quando o achado é de arquivamento errado, não crie documento. Mova o
parágrafo para a seção do assunto dele; se ela não existe, crie um título
curto. Atualize o ponteiro `§` nos limites.

## Importação para link

Quando o achado é um `@caminho` que não precisa valer em todo turno, o
documento já existe: não crie outro. Troque o `@caminho` por um link
com dica de carregamento e escreva no arquivo raiz, em frase plana, a
regra do documento que vale sempre, se houver.

## Conserto no lugar

Estes achados se consertam no arquivo em que estão, o raiz ou o
importado, sem documento novo. O importado de fora do repositório pode
servir a outros projetos: não o edite; conserte a referência local e
proponha o conserto a quem cuida dele.

- O link sem dica (item 6): escreva no link a dica que nomeia o
  gatilho. Se o link está num limite, ele sai dali: a regra fica no
  limite por inteiro, em frase plana, e o link, com a dica, vai para a
  seção do fluxo.
- A dica que controla uma regra que vale sempre (item 6): escreva a
  regra em frase plana no arquivo raiz e deixe a dica só no link para o
  detalhe.
- O limite que junta várias regras (item 3): divida-o em uma regra por
  linha. O limite que linka para fora segue o primeiro caso desta
  lista, e a orientação de operação que está nos limites, o movimento
  lateral.
- A regra duplicada (item 4): o limite duro fica nos limites, por
  inteiro, com um ponteiro `§` para a seção do fluxo, que guarda o
  mínimo de como; apague as outras cópias.

## O porquê

Quando o achado é um porquê no arquivo raiz (item 7), mova-o para o
documento de convenções: para a seção que explica o assunto ou, se a
regra é nova e controversa, para a justificativa por sessão. No arquivo
raiz fica a regra, afiada para se entender sem ele.

## Documento de convenções

Se o repositório não tem um documento de convenções do arquivo raiz
(`docs/agents-md-conventions.md` ou o equivalente), crie-o na primeira
extração que precisa dele (a primeira de *Uma linha mais um documento*,
ou a primeira que leva um porquê para ele, item 7 do checklist), a
partir do
[modelo-de-convencoes.md](modelo-de-convencoes.md), no idioma do
projeto, e escreva na última seção dele, a da justificativa por sessão,
um parágrafo sobre por que esta extração aconteceu.

Na mesma edição, acrescente ao fim do arquivo raiz uma seção como esta,
no idioma do projeto e com o caminho real do documento. Se o arquivo raiz
já aponta o documento, não acrescente outra seção: ponha a auditoria
entre os gatilhos de onde ele o aponta.

```markdown
## Quando carregar documentos de fora

Não carregue o [docs/convencoes-do-agents-md.md](docs/convencoes-do-agents-md.md)
sem necessidade. **Carregue quando:** for auditar ou enxugar este
arquivo, ou o usuário perguntar pela estrutura dele, por que os limites
ou as seções estão organizados assim ou pelas convenções dele.
```

Não linke esse documento a partir dos limites.

## Depois da edição

Mostre ao usuário a contagem de linhas antes e depois, o caminho do
documento novo, quando houver, e o que ficou no arquivo raiz. Se ele
aceitou um segundo achado, comece-o só depois de este estar no lugar.
