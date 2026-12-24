# Forms and navigation

Keywords: open form, another screen, navigate, navigation, show, showModal, close, replaceWith, back, phone Back button, OnCloseQuery, leave without saving, main form, TNavigationBar, TFormHost, shell, routes, deep links, login.

## Forms

Each screen is a form (File ▸ **New form**). The form that opens first is the main one:
Project ▸ **Make main form**.

## Opening and closing

```dart
// Open on top of the current one (the phone's Back closes it):
void btnDetalhesClick(TComponent sender) {
  TFormDetalhes().show();
}

// Open and wait for the answer:
Future<void> btnEscolherCorClick(TComponent sender) async {
  final cor = await TFormCores().showModal();   // in TFormCores: close('blue');
  if (cor != null) label1.caption = 'You chose $cor';
}

// Close the current form (with an optional value for whoever opened it):
void btnOkClick(TComponent sender) => close('blue');

// Swap the current one for another (Back does not return to this one): good after login.
Future<void> btnEntrarClick(TComponent sender) async {
  if (await auth.entrar(editEmail.text, editSenha.text)) await replaceWith(TFormInicio());
}
```

**A form as a dialog.** `showModal` shows the form in a window with the design `Width` and `Height`. For a
small dialog ("Delete the study?", a form with two boxes), turn on `DialogAutoHeight` on the form: the dialog
is **as tall as its content**, like a Flutter AlertDialog, and the `Caption` is shown as a dialog title, in
large type and without a bar. Build it like this:

- the content in a **TFlowPanel** (or a TScrollBox) with `Align = alClient`: it goes in the middle, as tall as
  what is inside it, and scrolls if the dialog does not fit on the screen (small screen, large text, a lot of
  text);
- the buttons in a **TFlowPanel** with `Align = alBottom`, `Direction = fdRow` and `Justify = fjEnd`: they stay
  at the bottom, against the right edge, always visible;
- whatever you place with `Align = alTop` goes above the content, below the title.

The designer still shows the form with the design `Height`: the real height depends on the content and is
only seen when running. With children at absolute positions (no `Align`), the height is the bottom of the
lowest child. The main menu (TMainMenu) is not shown in such a dialog. `TitleBar = False` removes the title.

The `import 'form_detalhes.dart';` is added automatically on save. To pass data, create fields or a
constructor in the target form:

```dart
class TFormDetalhes extends TFormDetalhesBase {
  TFormDetalhes(this.aviso);
  final Aviso aviso;

  void formCreate(TComponent sender) {
    labelTitulo.caption = aviso.titulo;
  }
}
// in another form: TFormDetalhes(avisoEscolhido).show();
```

## Asking before closing (OnCloseQuery)

As in Delphi: in the **OnCloseQuery** event, set `canClose = false` to prevent closing. It applies to `close()`
and to the **phone's Back**. The event can be `async`:

```dart
Future<void> formCloseQuery(TComponent sender) async {
  if (!alterado) return;
  canClose = await confirmDlg('Leave without saving?', 'Your changes will be lost.', confirm: 'Leave', destructive: true);
}
```

## Application shell: TNavigationBar + TFormHost

The pattern for apps with destinations at the bottom (Home, Calendar, Settings):

1. A "shell" form (e.g. `FormShell`) with a **TNavigationBar** (`Align = alBottom`) and a
   **TFormHost** (`Align = alClient`).
2. On the bar, right-click ▸ **New destination** for each destination (TNavItem with `Caption`, `Icon`,
   `SelectedIcon`, `Badge`).
3. In the bar's OnChange, swap the host's form:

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

Forms that have already been shown stay alive: OnCreate runs once and, when you return to a destination,
OnShow runs. In a TFormHost, the embedded form's `close()` does nothing (it does not close the shell). On wide
screens (`WideBreakpoint`) the bar moves to the top, with text.

## Deep links (routes)

`Application.onRoute = (caminho) { ... }` receives internal links (`/avisos/3`); `Application.openRoute
('/avisos/3')` opens one. On the Web, the initial address goes to `onRoute`.

## Using Flutter's Navigator

Each form has `context` (the BuildContext) and `mounted`. You can use any Flutter API:
`Navigator.of(context).push(...)`, `showModalBottomSheet(context: context, ...)`. To show a form
inside a normal Flutter app: `TForm1().widget()`.

## Tabs with icon and text

On a tab with both an icon and text, the 24 px icon sits above the text, as in Material 3
(`TabIconPosition = tipTop`); with `tipLeft` it stays on the left, as before. Text-only and icon-only tabs do not
change. See [TPageControl](referencia/TPageControl.md).

## Your app's licenses page

`await showLicenses()` opens Flutter's licenses page with your app's name; the DartRAD runtime license appears there
once. Use it for the About screen (name, version and legal text are optional). See
[Routines](referencia/rotinas.md).
