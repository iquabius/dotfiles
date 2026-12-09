# Checklist da auditoria

Leia o arquivo raiz uma vez. Confira cada item. Relate só os itens que
falham, nesta ordem. Cite o título da seção e o intervalo de linhas. Não
proponha a reescrita junto com o achado: nomeie o destino e pare.

## 1. Tamanho

Conte as linhas. A meta é ficar abaixo de 150. Se passa, nomeie a maior
seção que não é limite duro.

## 2. Tutoriais inteiros

A seção falha quando tem um terceiro parágrafo, uma segunda subseção, uma
tabela de instalação, uma tabela de substituições ou marcas d'água em
comentário HTML. Destino: `docs/<assunto>.md`, mais uma frase plana no
arquivo raiz.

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

## 5. Disciplina da dica de carregamento

Todo link para um documento de fora precisa de uma dica de carregamento
que nomeie um gatilho (escrever um commit, rodar um fluxo, escrever
código que chama muitas ferramentas de linha de comando). Falha a dica
que controla uma regra que vale sempre: essa regra é uma frase plana, e
a dica fica no link para o documento de detalhe.

## 6. Arquivamento errado

Uma subseção cujo assunto não é o da seção-mãe. Casos típicos: as regras
de documentos de planejamento dentro da seção de git, a regra do idioma
da resposta dentro da revisão de código, uma nota sobre a qualidade das
skills dentro dos exemplos de mensagem de commit. Mova para o lado. Não
apague.

## 7. O porquê no arquivo raiz

Parágrafos que explicam por que uma regra existe, listas de benefícios e
"recusamos X porque". Vão para o documento de convenções. Se a regra não
se entende sem o porquê, afie a regra antes.

## 8. Importações sem tradução

Marcas d'água em HTML, banners "CRITICAL:" copiados de um pacote de
prompts, matrizes de instalação, tutoriais com um título por parágrafo.
Trate como o item 2, ainda que o conteúdo seja útil.

## Forma do relatório

Para cada falha:

- **Onde:** o título e o que está errado, numa frase.
- **Item:** qual dos itens acima (1 a 8).
- **Vai para:** o caminho proposto em `docs/`, "divida a linha da lista"
  ou "mova para § X".
- **Fica no arquivo raiz:** a frase que sobraria nele.

Termine com a contagem de linhas e se o arquivo ficaria abaixo de 150
depois das mudanças propostas. Não edite antes de o usuário aceitar uma
parte dos achados.
