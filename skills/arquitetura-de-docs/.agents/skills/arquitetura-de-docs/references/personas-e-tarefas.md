# Personas e tarefas — quem lê a documentação, e para quê

Uma documentação nunca é "bem organizada"; é organizada para alguém fazendo
alguma coisa. O contrato da persona (seis campos: identidade, piso de
capacidade, comportamento de leitura, ansiedades, tarefa, cegueira) é o da
revisao-de-usabilidade, no `references/personas.md` dela; este arquivo
acrescenta os leitores que a documentação de fato tem e as tarefas que eles
trazem.

## Personas de documentação

Declare uma ou mais ao fixar o escopo da revisão (`SKILL.md`, passo
"Escopo, destino, persona, tarefas, regras da casa"). Considere as duas
primeiras quando corresponderem às tarefas do projeto.

### O autor que volta

- **Identidade.** A pessoa que escreveu a maior parte destas notas,
  voltando depois de semanas noutra coisa.
- **Piso de capacidade.** Conhece o assunto melhor que ninguém; esqueceu
  onde pôs as coisas e por que uma seção se chama como se chama.
- **Comportamento de leitura.** Abre o arquivo em que acha que o trecho
  está, faz grep de uma palavra que acha que usou, desiste e escreve o
  trecho de novo (que é como nasce o `ITEM-DUPLICADO`).
- **Ansiedades.** Já anotei isto? Qual destas cópias é a atual? Se eu mover
  isto, o que quebra?
- **Cegueira.** Lê com a memória de um arranjo antigo; uma revisão em nome
  dele confere o que a documentação diz, não o que o autor lembra.

### O agente a frio

- **Identidade.** Um agente de código ou de escrita começando uma sessão sem
  histórico, mandado "ler a documentação primeiro".
- **Piso de capacidade.** Lê rápido e ao pé da letra; segue caminhos
  escritos e links exatamente como estão; não pode perguntar ao autor o que
  um nome quer dizer; tem um orçamento de contexto, então lê a página de
  entrada e as aberturas e para.
- **Comportamento de leitura.** Lê o `README`/`AGENTS.md`, escolhe a nota
  mais plausível pelo nome e pelas primeiras linhas, faz grep dos termos. Um
  nome de arquivo enganoso o manda à nota errada com toda a confiança.
- **Ansiedades** (como custos): arquivo errado, cópia velha, duas respostas
  que discordam, uma legenda que ele nunca viu.
- **Cegueira.** Total. Tudo de que ele precisa para colocar uma nota nova
  tem de estar na página, não na conversa que produziu a convenção.

### O colaborador novato

- **Identidade.** Alguém que entra no projeto, competente em geral, novo
  neste código e no vocabulário dele.
- **Comportamento de leitura.** Passa os olhos na página de entrada atrás de
  um "comece aqui", lê um guia do começo ao fim se for curto, passa os olhos
  no resto.
- **Ansiedades.** Estou lendo a versão atual? Que palavras preciso saber? O
  que é seguro mudar?

### O visitante do site (HTML ou PDF)

- **Identidade.** Um usuário de um produto ou de uma biblioteca publicada,
  lendo a documentação renderizada num navegador ou num PDF, muitas vezes
  chegando por um buscador numa página funda.
- **Piso de capacidade.** O piso da persona ingênua da
  revisao-de-usabilidade vale para a página renderizada (tamanho do texto,
  contraste, alvos de toque da navegação).
- **Comportamento de leitura.** Cai no meio da árvore, precisa que os
  elementos de navegação da página (trilha de navegação, barra lateral,
  busca) respondam ao teste do porta-malas, e vai embora no primeiro beco
  sem saída.

## O catálogo de tarefas

Escreva cada tarefa nas palavras da persona. Estas são as formas que elas
tomam, com a atividade que as Dimensões Cognitivas usam (Blackwell e Green
2003, tabela 5.1, p. 113, listam seis atividades; `dimensoes-cognitivas.md`):

| Forma da tarefa | Exemplo nas palavras da persona | Atividade das DCs |
|---|---|---|
| **Achar** um alvo conhecido | "onde estão as fontes sobre gerenciamento de estado?" | busca ("hunting for a known target") |
| **Compreender** um assunto | "o que sustenta este passo do argumento?", "como funciona o deploy?" | compreensão |
| **Colocar** algo novo | "onde vai este trecho ou esta nota nova?" | colocação |
| **Mudar** um fato em todo lugar em que ele mora | "esta ferramenta mudou de versão; atualize a documentação" | modificação |
| **Citar** de outro lugar | "aponte a tese para a seção que guarda isto" | modificação (do texto que cita), busca |
| **Copiar** para fora | "cole os passos de instalação no ticket" | transcrição |
| **Voltar ao mapa** | "estou numa nota; o que mais existe?" | busca |

Inclua a colocação entre as tarefas da revisão quando a coleção receber
material novo. A falta de um critério de colocação pode favorecer
classificações concorrentes.

## Achar as tarefas reais

Da fonte mais forte à mais fraca:

1. As palavras do próprio usuário no pedido ou na conversa ("nunca acho o
   X", "pus isso em três lugares").
2. O arquivo de regras da casa: o que ele manda o leitor fazer primeiro, que
   notas ele nomeia, quais não nomeia (uma tabela que cita 4 de 15 notas diz
   quais 4 ela orienta o leitor a consultar).
3. O git log: `git log --stat -- docs/` mostra o que se edita junto (um fato
   mudado em quatro arquivos de uma vez é uma tarefa de modificação, e
   evidência de `ITEM-DUPLICADO`); `git log -M --name-status --diff-filter=R`
   identifica renomeações detectadas. Examine os patches para avaliar o
   trabalho associado.
4. Perguntas feitas em issues ou em rastreadores de tarefas.

Quando você mesmo propuser as tarefas, marque-as como supostas no topo do
relatório, para que o autor possa recusar a tarefa em vez dos achados.
