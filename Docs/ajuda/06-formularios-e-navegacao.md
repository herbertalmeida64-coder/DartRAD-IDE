# Formulários e navegação

Palavras-chave: abrir formulário, outro ecrã, navegar, show, showModal, close, replaceWith, voltar, Voltar do telemóvel, OnCloseQuery, sair sem guardar, formulário principal, TNavigationBar, TFormHost, concha, rotas, ligações diretas, login.

## Formulários

Cada ecrã é um formulário (Ficheiro ▸ **Novo formulário**). O formulário que abre primeiro é o principal:
Projeto ▸ **Tornar formulário principal**.

## Abrir e fechar

```dart
// Abrir por cima do atual (o Voltar do telemóvel fecha-o):
void btnDetalhesClick(TComponent sender) {
  TFormDetalhes().show();
}

// Abrir e esperar pela resposta:
Future<void> btnEscolherCorClick(TComponent sender) async {
  final cor = await TFormCores().showModal();   // no TFormCores: close('azul');
  if (cor != null) label1.caption = 'Escolheste $cor';
}

// Fechar o formulário atual (com um valor opcional para quem o abriu):
void btnOkClick(TComponent sender) => close('azul');

// Trocar o atual por outro (o Voltar não regressa a este): bom depois do login.
Future<void> btnEntrarClick(TComponent sender) async {
  if (await auth.entrar(editEmail.text, editSenha.text)) await replaceWith(TFormInicio());
}
```

**Um formulário como diálogo.** O `showModal` mostra o formulário numa janela com o `Width` e o `Height` do
desenho. Para um diálogo pequeno ("Apagar o estudo?", um formulário de duas caixas), liga
`DialogAutoHeight` no formulário: o diálogo fica com a **altura do conteúdo**, como um AlertDialog do Flutter,
e o `Caption` aparece como título de diálogo, em letra grande e sem barra. Monta-o assim:

- o conteúdo num **TFlowPanel** (ou num TScrollBox) com `Align = alClient`: fica ao meio, com a altura do que
  tem dentro, e desliza se o diálogo não couber no ecrã (ecrã pequeno, letra grande, muito texto);
- os botões num **TFlowPanel** com `Align = alBottom`, `Direction = fdRow` e `Justify = fjEnd`: ficam em baixo,
  encostados à direita, sempre à vista;
- o que puseres com `Align = alTop` fica por cima do conteúdo, por baixo do título.

O designer continua a mostrar o formulário com o `Height` do desenho: a altura verdadeira depende do conteúdo
e só se vê a correr. Com filhos em posições absolutas (sem `Align`), a altura é o fundo do filho mais baixo. O
menu principal (TMainMenu) não aparece num diálogo destes. `TitleBar = False` tira o título.

O `import 'form_detalhes.dart';` é acrescentado sozinho ao gravar. Para passar dados, cria campos ou um
construtor no formulário de destino:

```dart
class TFormDetalhes extends TFormDetalhesBase {
  TFormDetalhes(this.aviso);
  final Aviso aviso;

  void formCreate(TComponent sender) {
    labelTitulo.caption = aviso.titulo;
  }
}
// noutro formulário: TFormDetalhes(avisoEscolhido).show();
```

## Perguntar antes de fechar (OnCloseQuery)

Como no Delphi: no evento **OnCloseQuery**, põe `canClose = false` para impedir o fecho. Vale para o `close()` e
para o **Voltar do telemóvel**. O evento pode ser `async`:

```dart
Future<void> formCloseQuery(TComponent sender) async {
  if (!alterado) return;
  canClose = await confirmDlg('Sair sem guardar?', 'As alterações perdem-se.', confirm: 'Sair', destructive: true);
}
```

## Concha da aplicação: TNavigationBar + TFormHost

O padrão das apps com destinos em baixo (Início, Agenda, Definições):

1. Um formulário "concha" (por ex. `FormShell`) com um **TNavigationBar** (`Align = alBottom`) e um
   **TFormHost** (`Align = alClient`).
2. Na barra, botão direito ▸ **Novo destino** para cada destino (TNavItem com `Caption`, `Icon`,
   `SelectedIcon`, `Badge`).
3. No OnChange da barra, troca o formulário do host:

```dart
void formCreate(TComponent sender) => hostMain.form = TFormInicio();

void navBar1Change(TComponent sender) {
  hostMain.form = switch (navBar1.itemIndex) {
    0 => TFormInicio(),
    1 => TFormAgenda(),
    _ => TFormDefinicoes(),
  };
}
```

Os formulários já mostrados ficam vivos: o OnCreate corre uma vez e, ao voltar a um destino, corre o OnShow. Num
TFormHost, o `close()` do formulário embutido não faz nada (não fecha a concha). Em ecrãs largos
(`WideBreakpoint`) a barra passa para cima, com texto.

## Ligações diretas (rotas)

`Application.onRoute = (caminho) { ... }` recebe ligações internas (`/avisos/3`); `Application.openRoute
('/avisos/3')` abre uma. Na Web, o endereço inicial vai para o `onRoute`.

## Usar o Navigator do Flutter

Cada formulário tem `context` (o BuildContext) e `mounted`. Podes usar qualquer API do Flutter:
`Navigator.of(context).push(...)`, `showModalBottomSheet(context: context, ...)`. Para mostrar um formulário
dentro de uma app Flutter normal: `TForm1().widget()`.

## Abas com ícone e texto

Numa aba com ícone e texto, o ícone de 24 px fica por cima do texto, como no Material 3 (`TabIconPosition = tipTop`);
com `tipLeft` fica à esquerda, como antes. As abas só com texto ou só com ícone não mudam. Ver
[TPageControl](referencia/TPageControl.md).

## Página de licenças da tua app

`await showLicenses()` abre a página de licenças do Flutter com o nome da tua app; a licença do runtime do DartRAD
aparece lá uma vez só. Serve para o ecrã «Sobre» (nome, versão e texto legal são opcionais). Ver
[Rotinas](referencia/rotinas.md).
