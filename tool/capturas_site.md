# Capturas do site (11/12/2026)

Cada captura é uma corrida do IDE compilado em release com `--screenshot` (o modo de captura: sem caminhos do
disco, a pasta do perfil aparece como `C:\Users\utilizador`) e `--dialog <nome>`, que abre a janela com
dados de demonstração e grava o PNG. O IDE sai sozinho depois de gravar.

## 1. Antes

1. APPDATA e LOCALAPPDATA numa pasta temporária (nunca os verdadeiros).
2. Um projeto de demonstração numa pasta neutra, por exemplo `C:\DartRAD\Projetos\Ola\Ola.radproj`
   (Ficheiro ▸ Projeto de exemplo, guardado nessa pasta). O Code Insight, o editor de menus e o LaLa
   precisam de um projeto aberto; o das atualizações também corre sem ele.

## 2. As capturas

`E` é `build\windows\x64\runner\Release\dartrad_studio.exe` e `P` é `C:\DartRAD\Projetos\Ola\Ola.radproj`.
Para inglês, `--lang en`; para o tema escuro, `--theme dark`.

| Captura | Comando |
|---|---|
| Code Insight (lista flutuante) | `E --open P --lang pt --theme light --dialog code-insight --screenshot code-insight-pt.png` |
| Opções ▸ Atualizações | `E --open P --lang pt --theme light --dialog atualizacoes --screenshot atualizacoes-pt.png` |
| Editor de menus | `E --open P --lang pt --theme light --dialog editor-menus --screenshot editor-menus-pt.png` |
| Painel do LaLa (conversa) | `E --open P --lang pt --theme light --ask "<pergunta>" --dialog lala --screenshot lala-pt.png` |
| LaLa desenha o formulário (Descrever o formulário) | `E --open P --lang pt --theme light --dialog descricao --screenshot 06-descricao-pt.png` |
| Pré-visualização Web | já feita: `Docs/capturas/site/pre-visualizacao-web.png` (o exemplo compilado para a Web) |

## 3. O que cada uma mostra

- **code-insight**: a vista de código do formulário, com a lista de sugestões aberta dentro da classe (a do
  Ctrl+Espaço; as sugestões do DartRAD, sem depender do servidor do Dart).
- **atualizacoes**: Ferramentas ▸ Opções, deslizado até à secção Atualizações (a caixa marcada e o botão
  Procurar agora, que na captura não faz nada).
- **editor-menus**: o editor de menus com um menu de demonstração (Ficheiro, Editar, Ajuda); o menu não
  entra no projeto.
- **lala**: o painel do LaLa à vista com a conversa do `--ask`: a pergunta e a resposta que o modelo deu. O
  IDE só tira a captura depois de a resposta acabar. Precisa do LaLa a correr (o modelo 9b).
- **descricao**: o diálogo Descrever o formulário, com a descrição de demonstração enviada ao modelo e a
  pré-visualização do que ele devolveu. Precisa do LaLa a correr (o modelo 9b).

## 4. Depois

Conferir cada PNG: não pode aparecer o nome da conta nem nenhuma pasta pessoal. Além de olhar, procurar
nos bytes (`grep -aic <nome-da-conta> *.png` tem de dar 0 em todos).

## 5. Respostas do LaLa

Nenhuma captura que mostre resposta do LaLa vai para um site se a resposta não saiu do modelo.

- A resposta fica como o modelo a deu: não se edita o texto nem se recorta a imagem para a esconder.
- Se a resposta sair errada, troca-se a pergunta (ou a descrição) e corre-se outra vez; nunca a resposta.
- O LaLa corre com um perfil VAZIO, nunca o do utilizador (o perfil traz a memória dele, e uma resposta
  pode trazer dados pessoais: em 11/12 uma trouxe o nome do utilizador). Antes de arrancar a ponte e o IDE,
  nas duas consolas: `OPENJARVIS_HOME` numa pasta nova, sem o nome do utilizador no caminho (por exemplo
  `C:\Projetos\DartRAD Studio\LaLa\Demo-interface`), só com uma cópia do `config.toml` (o modelo e a telemetria desligada), sem
  MEMORY, USER nem SOUL. O APPDATA e o LOCALAPPDATA do IDE também temporários (fornecedor LaLa local).
  No fim, para-se a ponte e o modelo (`ollama stop`) e apaga-se a pasta do perfil.
- A ponte arranca-se SÓ com `dart run tool/ponte_captura.dart` (com o OPENJARVIS_HOME já definido): recusa
  e não arranca se a pasta não for uma `Demo-…` nova, fora do perfil, sem o nome do utilizador no caminho e só
  com o `config.toml` (mais o que a ponte cria), ou se a porta 8765 já estiver ocupada (outra ponte, talvez com
  o perfil verdadeiro). Escreve o PID da ponte, para a parar no fim pelo PID.
- O IDE da captura aplica a mesma guarda: sem esse OPENJARVIS_HOME na consola dele, recusa o `--ask`, o
  `--dialog lala` e o `--dialog descricao` (escreve o motivo no stderr e não fala com o LaLa).
- O modo de captura não tem respostas gravadas: sem o LaLa a correr, o `lala` abre o painel vazio e o
  `descricao` não abre.
