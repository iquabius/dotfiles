# Checklist da auditoria

Leia o arquivo raiz uma vez, com o que ele importa. Confira cada item.
Relate só os itens que falham, nesta ordem. Cite o arquivo (o raiz ou
o importado), o título da seção e o intervalo de linhas. Não proponha
a reescrita junto com o achado: nomeie o destino e a frase que fica, e
pare.

## 1. Tamanho

Conte as linhas e confira a meta como diz *A meta de linhas*, no
SKILL.md, que também diz o que nomear quando o arquivo passa dela e
quando parar.

## 2. Tutoriais inteiros

A seção falha quando tem um terceiro parágrafo, uma segunda subseção, uma
tabela de instalação, uma tabela de substituições ou marcas d'água em
comentário HTML. O mesmo vale para o conteúdo importado sem tradução:
banners "CRITICAL:" de um pacote de prompts, matrizes de instalação,
tutoriais com um título por parágrafo, ainda que úteis. Destino:
`docs/<assunto>.md`, mais uma frase plana no arquivo raiz. O tamanho só
aponta a seção: o achado propõe extrair o detalhe que a rotina dispensa,
e o que vale em todo turno fica (*A meta de linhas*, no SKILL.md).

## 3. Limites

Falha o limite que linka para `docs/`, para outro arquivo ou para a web.
Falha o limite que junta várias regras numa frase de prosa. Falha a
orientação de operação (número de tentativas, opção de comando, "não
rode de novo") que está nos limites em vez de estar na seção dona do
fluxo. Os limites são sempre, nunca e pergunte antes, uma regra por
linha da lista, com referências `§` e nada mais.

## 4. Regras duplicadas

A mesma obrigação aparece nos limites, numa seção de fluxo e de novo num
documento de planejamento. Fica o limite duro nos limites, como ponteiro
`§`; fica o mínimo de como numa seção de fluxo; apague o resto.

## 5. Arquivamento errado

Uma subseção cujo assunto não é o da seção-mãe. Casos típicos: as regras
de documentos de planejamento dentro da seção de git, a regra do idioma
da resposta dentro da revisão de código, uma nota sobre a qualidade das
skills dentro dos exemplos de mensagem de commit. Mova para o lado. Não
apague.

## 6. Disciplina da dica de carregamento

Todo link para um documento de fora precisa de uma dica de carregamento
que nomeie um gatilho (escrever um commit, rodar um fluxo, escrever
código que chama muitas ferramentas de linha de comando). Falha a dica
que controla uma regra que vale sempre: essa regra é uma frase plana, e
a dica fica no link para o documento de detalhe. Falha também o
`@caminho` que importa um documento que só serve fora da rotina: a
importação o põe no contexto em toda sessão, e ele deveria ser um link
com dica (*Importação para link*, no [procedimento de
extração](extracao.md)).

## 7. O porquê no arquivo raiz

Parágrafos que explicam por que uma regra existe, listas de benefícios e
"recusamos X porque". Vão para o documento de convenções. Se a regra não
se entende sem o porquê, afie a regra antes.

## Forma do relatório

Para cada falha:

- **Onde:** o arquivo, o título, o intervalo de linhas e o que está
  errado, numa frase.
- **Item:** qual dos itens acima (1 a 7).
- **Vai para:** o caminho proposto em `docs/`, "divida a linha da lista",
  "mova para § X", "troque o `@caminho` por link", "escreva a dica no
  link" ou "apague a cópia".
- **Fica no arquivo raiz:** a frase que sobraria nele.

Termine com a contagem de linhas e se o arquivo ficaria dentro da meta
depois das mudanças propostas; se não ficaria só por causa do que vale
em todo turno, diga isso. Não edite antes de o usuário aceitar uma
parte dos achados.
