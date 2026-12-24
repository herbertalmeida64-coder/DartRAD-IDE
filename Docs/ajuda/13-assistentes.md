# Assistentes: LaLa e Claude

Palavras-chave: assistente, IA, inteligência artificial, Jarvis, LaLa, OpenJarvis, Claude, chave de API, biblioteca, RAG, perguntar, gerar código, MCP, agentes, API local, Ollama, modelo local, formulário a partir de descrição, gerar formulário, desenhar com IA.

O painel do assistente fica à direita (Ver ▸ Mostrar o assistente, ou **Ctrl+Shift+A**), com dois motores em
separadores. Opções em Ferramentas ▸ **Assistente…**

## LaLa (o padrão: local e grátis)

O LaLa (OpenJarvis modificado) corre **no teu PC**, com um modelo local (Ollama). Nada sai do computador.

- **Instalar**: no setup do DartRAD, escolhe "Tudo" (componente LaLa). Fica em `C:\VBC SoftSuite\LaLa`, ao lado
  do DartRAD, com as bibliotecas e os índices já feitos. No fim, o **Configurar o LaLa** cria o ambiente Python e
  descarrega os modelos, perguntando antes de cada passo. Para os modelos, o Ollama tem de estar instalado e aberto;
  se não estiver, abre-o e corre outra vez o "Configurar o LaLa" do menu Iniciar.
- **Ollama**: o painel e o Novo formulário a partir de descrição falam direto com o Ollama deste PC
  (`127.0.0.1:11434`), sem nenhuma janela para manter aberta. O painel mostra o estado e os modelos do Ollama; se
  o Ollama não responder, diz-o: abre o Ollama e carrega em "Tentar de novo".
- **Como responde**: antes de cada pergunta pesquisa na **biblioteca** (manual do DartRAD, referência dos
  componentes, documentação do Flutter e do Dart) e manda ao modelo local as instruções do DartRAD, o resumo do
  projeto, o código do formulário aberto, o componente selecionado e os trechos encontrados. A resposta traz
  código com os botões "copiar" e "inserir no código".
- O LaLa **não altera o projeto sozinho**: sugere, e tu inseres. (Para alterações automáticas, usa o Claude.)
- **Formulários**: no painel, o LaLa só conversa. Se lhe pedires um formulário, aparece "Criar formulário a partir
  desta descrição", que abre Ficheiro ▸ Novo formulário a partir de descrição com o teu texto já escrito.

O LaLa do IDE é só a conversa no painel, as bibliotecas e os formulários. O LaLa completo, com voz, instala-se à parte. Ver a
[página do LaLa](https://lala.vbcsoftsuite.com/pt/). A mesma ligação está em Ferramentas ▸ Assistente… ▸ LaLa.

### A biblioteca

Bibliotecas ativas por omissão:

- **DartRAD IDE**: este manual, a referência de todos os componentes e o runtime comentado.
- **Flutter e Dart**: a documentação oficial do Flutter e do Dart, os exemplos oficiais (`flutter/samples`) e os
  READMEs dos pacotes oficiais.

**Atualizar os índices…** reindexa só o que mudou. A pesquisa por palavras funciona logo; a pesquisa por
significado (vetores) usa o modelo de embeddings do Ollama.

### Perguntas que funcionam bem

- "Como faço um ecrã de login com validação do email?"
- "Escreve o OnClick do btnGuardar para gravar o edit1 numa lista."
- "Porque é que este erro aparece? (cola a mensagem)"
- "Qual é a diferença entre TFlowPanel e TGridPanel?"
- "Como passo dados para outro formulário?"

Dica: seleciona o componente de que falas antes de perguntar; o LaLa usa-o para procurar melhor.

## Claude (API da Anthropic, com os teus créditos)

O Claude vê o projeto aberto e **pode alterá-lo**: desenhar formulários, escrever procedimentos de evento,
corrigir erros de compilação (corre o `flutter analyze` sozinho) e explicar código.

- **Chave**: Ferramentas ▸ Assistente… ▸ Claude ▸ cola a chave de console.anthropic.com. Fica encriptada com a
  proteção de dados do Windows em `%APPDATA%\DartRAD\assistente.json`. Se existir a variável
  `ANTHROPIC_API_KEY`, usa essa.
- **Modelo**: Claude Opus 5.5 por omissão; Sonnet 5.5 e Haiku 5.5 são mais baratos. O painel mostra o custo
  estimado da última resposta e da sessão.
- **Desfazer**: cada alteração do Claude desfaz-se com Ctrl+Z, ou de uma vez com "Reverter as alterações desta
  resposta". Nas opções podes deixá-lo só a ler e sugerir.
- O Claude também pode pesquisar a biblioteca do LaLa (`pesquisar_biblioteca`) para confirmar uma API.

## Outros fornecedores (ChatGPT, DeepSeek, Gemini, Mistral, Groq, OpenRouter, Ollama…)

Em **Ferramentas ▸ Assistente… ▸ Fornecedor** escolhes quem responde: a LaLa, o Claude ou um serviço
compatível com a API da OpenAI. Só um está ativo de cada vez.

- **Acrescentar fornecedor**: escolhe o serviço (o Gemini está marcado «(beta)»), o modelo e a chave. O URL base
  vem da documentação do serviço; só no «Outro» o escreves tu (por exemplo `http://localhost:11434/v1` para o
  Ollama ou o LM Studio neste PC). Só se aceita https, ou http no próprio PC.
- **A chave** só se escreve: fica encriptada nesta conta do Windows e nunca volta a aparecer. Para a trocar,
  escreve outra; vazia, fica a que está.
- **Testar a ligação** diz se o serviço respondeu e se as ferramentas funcionam, e traz a lista de modelos,
  de onde podes escolher o modelo. No editor, o teste usa a chave que escreveste sem a gravar: só o
  **Guardar** a grava. Se o serviço for de fora, o DartRAD pergunta antes de testar, e o «Sim» vale também
  para o Guardar, desde que o URL base não mude.
- **Usar ferramentas**: desligado, o assistente só responde em texto (como a LaLa) e não altera o projeto. O
  ecrã e o painel avisam quando o fornecedor ativo está sem ferramentas.
- **O código sai do PC**: com qualquer fornecedor que não seja a LaLa (ou um servidor neste PC), o código e as
  descrições que envias vão para esse serviço. O aviso fica sempre à vista, e a primeira vez que ativas um
  fornecedor (e de novo se mudares o URL base) o DartRAD pergunta antes.
- No painel do assistente, o separador do fornecedor ativo mostra o nome dele.

## Novo formulário a partir de descrição

**Ficheiro ▸ Novo formulário a partir de descrição…** desenha um formulário inteiro a partir do que
escreveres, por exemplo: *ecrã de inscrição num evento com nome, email, telefone, número de pessoas, um
interruptor "preciso de transporte" e um botão Inscrever que valida o email*.

1. Escolhe o nome do formulário e escreve a descrição. Usa o fornecedor escolhido no assistente: o
   LaLa (no teu computador, grátis) ou o Claude.
2. **Gerar**: o modelo responde com o desenho em JSON (vês o texto a chegar). O DartRAD lê-o com as
   mesmas regras do inspetor: tipos, propriedades e valores que não existem ficam de fora, nomes
   repetidos ou inválidos são trocados, e o código de um evento que não compila fica vazio (com o código
   sugerido nas Mensagens, para o corrigires).
3. Vês o resumo (os componentes, os eventos e os avisos). **Gerar de novo** se não gostares; **Criar
   formulário** junta-o ao projeto, aberto no designer, por gravar.

Sem um contentor que encha o ecrã, os componentes vão para um TScrollBox (em coluna), que se adapta ao
telemóvel e ao computador. Descrições curtas e concretas dão melhores resultados com o LaLa: diz os
campos, os botões e o que cada botão faz.

Com um modelo local (o Ollama), o pedido do formulário desliga o «pensamento» do modelo e, antes de gerar, o DartRAD
pergunta ao servidor que contexto usa. Se o pedido mais a resposta não cabem (por exemplo, com 4096 tokens), aparece um
aviso a amarelo e gera-se na mesma: o servidor pode descartar o início do pedido e a resposta sair sem o catálogo.
Para resolver, aumenta o `num_ctx` no Ollama (por exemplo, 32768) ou usa um modelo com mais contexto.

## Ligar outros agentes

- **Para fora**: Ferramentas ▸ Assistente… ▸ Agentes externos (outro Claude, ou um webhook JSON que recebe
  `{"pergunta": "..."}` e responde `{"resposta": "..."}`).
- **Para dentro**: separador **API local**: um servidor só em `127.0.0.1`, protegido por token, com **MCP** em
  `/mcp` (Claude Code, Claude Desktop…) e **REST** (`GET /api/estado`, `POST /api/assistente`,
  `POST /api/ferramentas/<nome>`). Para o Claude Code:
  `claude mcp add --transport http dartrad http://127.0.0.1:47800/mcp --header "Authorization: Bearer <token>"`
  (o diálogo copia o comando com o token).

## O assistente na versão da Store

A versão da Microsoft Store não inclui o LaLa nem os scripts dele (voz, e-mail, controlo do PC, navegador, pesquisa na
web… são funções do LaLa completo, instalado à parte). O painel do assistente funciona com os fornecedores que
escolheres e com as ferramentas do próprio IDE (formulários, código, executar). Com um fornecedor de fora, o código
sai do PC, como descrito em «Outros fornecedores».
