# Código e eventos

Palavras-chave: código, evento, OnClick, procedimento, sender, Dart, async, await, Code Insight, autocompletar, Ctrl+Espaço, unidade, import, uses, formCreate, propriedades em código, fluxograma, lógica visual, ações, sem código, Action Flow.

## Onde fica o código

Cada formulário tem três ficheiros em `lib/forms/`:

- `form1.rform`: o desenho (JSON). Muda-se no designer.
- `form1.g.dart`: a classe `TForm1Base`, **gerada** (cria os componentes, liga os eventos). Não a edites: é
  refeita sempre que gravas. Vês-la em Ver ▸ Código gerado.
- `form1.dart`: o **teu código**, `class TForm1 extends TForm1Base { ... }`. É aqui que escreves os
  procedimentos de evento, os teus campos e métodos.

## Criar um procedimento de evento

- Duplo clique num componente no designer cria o evento principal (OnClick num botão, OnChange numa caixa de
  texto…).
- No inspetor, separador **Eventos**: duplo clique (ou Enter) num evento cria-o; também podes escrever o nome de
  um procedimento que já exista para o partilhar entre componentes.
- O nome é o do componente com o do evento sem o `On`: `button1Click`, `edit1Change`, `formCreate`.

```dart
class TForm1 extends TForm1Base {
  void button1Click(TComponent sender) {
    label1.caption = 'Olá, ${edit1.text}!';   // muda e redesenha sozinho
    listBox1.items.add(timeToStr(now()));
    if (checkBox1.checked) showMessage('Feito');
  }
}
```

`sender` é o componente que provocou o evento (útil quando vários partilham o mesmo procedimento:
`(sender as TButton).caption`).

## Lógica em fluxograma (sem escrever código)

Um evento pode ser desenhado como um **fluxograma** em vez de código. No inspetor, separador Eventos,
carrega no ícone de fluxograma ao lado do evento (ou, num evento que já é fluxograma, duplo clique).

- **À esquerda**, a paleta de ações. Clica numa ação para a pôr no fim, a seguir à escolhida ou, depois
  de clicares no **+** de um ramo, dentro desse ramo (a paleta diz sempre onde vai entrar).
- **Ao centro**, o fluxograma, de cima para baixo. As ações com ramos (**Condição (Se…)**, **Perguntar
  (Sim/Não)**, **Pedido REST** com OK/Erro) mostram os dois caminhos lado a lado.
- **À direita**, as propriedades da ação escolhida, mais os botões subir, descer, duplicar e apagar.
- **Por baixo**, o código Dart que vai ser gerado, que se atualiza a cada mudança (e diz se há um erro de
  sintaxe). A divisória por cima dele arrasta-se para lhe dar mais ou menos altura.

Com o foco no fluxograma (um clique numa ação ou no fundo): **↑/↓** escolhem a ação anterior ou a
seguinte, **Alt+↑/↓** movem-na, **Ctrl+D** duplica, **Del** apaga e **Esc** tira a escolha.

Uma ação a que falta alguma coisa (o componente, o formulário, o nome do procedimento…) fica com um
triângulo de aviso no cartão, e o rodapé diz quantas há por completar. Vale a pena olhar: o gerador
deixa no lugar dela um comentário `// POR COMPLETAR` (na língua do IDE) e, se tiver ramos, as ações dos ramos ficam
também em comentário (não correm, mas não se perdem) até a ação estar completa.

Sair com alterações (Cancelar, Esc ou um clique fora) pede confirmação antes de as deitar fora.

| Ação | O que faz |
|---|---|
| Mostrar mensagem, Aviso em baixo | `showMessage`, `showSnackBar` |
| Perguntar (Sim/Não) | `confirmDlg`, com um ramo para cada resposta |
| Mudar propriedade | por ex. LabelEstado.Caption = "A gravar…", Visible = False |
| Validar campo | obrigatório, email ou número: põe o ErrorText e pára; se estiver certo, limpa-o |
| Condição (Se…) | compara um valor (`editIdade.text`, `checkAceito.checked`) ou uma condição em Dart |
| Esperar, Parar aqui | uma pausa em milissegundos; `return` |
| Abrir formulário | mostrar, modal (espera que feche) ou substituir este; o import entra sozinho |
| Fechar este formulário | `close()` |
| Dados | first, next, insert, post, delete, refresh… num TMemTable ou TSupabaseTable |
| Pedido REST | `execute()` de um TRESTRequest, com os ramos OK e Erro (`lastError`) |
| Chamar procedimento | chama um procedimento teu da unidade (o esqueleto aparece sozinho) |
| Código Dart | algumas linhas de Dart, para o que não houver ação |

Os textos aceitam `{expressão}`: "Olá, {editNome.text}". Com **Expressão**, o valor é Dart (por ex.
`!checkAceito.checked`). O botão `{}` dos campos insere `componente.propriedade`.

O fluxograma fica no desenho (`.rform`) e o procedimento é **gerado** no `.g.dart`, como o resto do
desenho: não aparece na tua unidade. Se mudares o nome de um componente, o fluxograma acompanha (também
dentro das expressões); se o apagares, a ação fica assinalada como comentário no código gerado.
**Passar a código** converte o fluxograma num procedimento normal na unidade, para continuares à mão.
Se a unidade já tiver um procedimento com o mesmo nome, o do fluxograma leva "Fluxo" no fim.

## Propriedades em código

O nome em código é o do inspetor com a primeira letra minúscula: `Caption` → `caption`, `Font.Size` →
`fontSize`, `Font.Color` → `fontColor`, `TextHint` → `textHint`. Os componentes chamam-se como o `Name` com a
primeira letra minúscula: `Button1` → `button1`, `EditEmail` → `editEmail`. Mudar uma propriedade redesenha o
componente na hora (não há `Invalidate` nem `setState`).

Valores enumerados escrevem-se com o tipo: `label1.align = TAlign.alClient;`, `edit1.keyboardType =
TKeyboardType.ktEmail;`. Cores: `clRed`, `clPrimary` ou `Color(0xFF6C217E)` (ver [Cores](referencia/cores.md)).

## Eventos assíncronos (async/await)

Quando o evento espera por algo (internet, base de dados, um diálogo), declara-o `Future<void> ... async`:

```dart
Future<void> btnCarregarClick(TComponent sender) async {
  progressBar1.style = TProgressStyle.pbMarquee;
  progressBar1.visible = true;
  try {
    final avisos = await servico.buscarAvisos();
    listView1.items = [for (final a in avisos) TListItem(title: a.titulo, subtitle: a.data)];
  } catch (e) {
    await showMessage('Não foi possível carregar: $e');
  } finally {
    progressBar1.visible = false;
  }
}
```

Depois de um `await`, se o formulário pode ter fechado entretanto, verifica `if (!mounted) return;`.

## O formulário: OnCreate, OnShow, OnClose, OnCloseQuery

- **OnCreate** (`formCreate`): uma vez, quando o formulário é criado. Bom para valores iniciais e para carregar
  dados.
- **OnShow** (`formShow`): sempre que aparece (também ao voltar a ele num TFormHost).
- **OnCloseQuery** (`formCloseQuery`): antes de fechar; `canClose = false` impede (também o Voltar do telemóvel).
- **OnClose** (`formClose`): quando fecha. Bom para libertar recursos.
- **OnLocaleChange**: quando a língua da aplicação muda.

## Rotinas prontas

`showMessage`, `showSnackBar`, `confirmDlg`, `messageDlg`, `inputBox`, `intToStr`, `strToIntDef`,
`floatToStr`, `strToFloatDef`, `now`, `dateToStr`, `timeToStr`. Ver [Rotinas globais](referencia/rotinas.md).

## Code Insight

No editor, ao escrever `button1.` aparece a lista de propriedades, métodos e eventos; continua a escrever para
filtrar, setas para escolher, Enter ou Tab para inserir, Esc para fechar. Funciona em cadeia
(`listBox1.items.`), com `sender.` e `Application.`. **Ctrl+Espaço** lista os componentes do formulário, as
rotinas e as cores.

## Usar outros formulários e ficheiros (o `uses`)

Como o `uses` do Delphi: ao gravar, se o código de um formulário usa `TForm2`, o DartRAD acrescenta
`import 'form2.dart';` sozinho. Para o resto (os teus serviços, pacotes do pub.dev), escreve o `import` no topo
da unidade, como em qualquer ficheiro Dart:

```dart
import 'package:http/http.dart' as http;   // e acrescenta "http" ao pubspec.yaml
import '../app/servicos.dart';
```

Depois de mudar o `pubspec.yaml`, usa Projeto ▸ **Obter pacotes (pub get)**.

## Código partilhado

Põe as classes que não são ecrãs (modelos, serviços, acesso à base de dados) em `lib/app/` ou noutra pasta tua
dentro de `lib/`. O DartRAD não lhes toca.
