# Getting started

Keywords: getting started, start, first project, new project, install, setup, hello world, run, F9, tutorial, first steps, template, project templates, from a template, list with details, login, shop, cart, admin dashboard, dashboard.

DartRAD IDE is a Delphi-style visual development environment for building **Flutter** applications:
you design the screens (forms) with the component palette, the Object Inspector and the designer, and you write
the event code in **Dart**. The result is a normal Flutter app for Windows, Android and the Web.

## Installation

The setup installs into the **VBC SoftSuite** ecosystem:

- `C:\VBC SoftSuite\DartRAD IDE`: the IDE and, by default, the Flutter SDK (in the `flutter` subfolder). If you already
  had the IDE in `C:\VBC SoftSuite\DartRAD Studio`, it stays in that folder;
- `C:\VBC SoftSuite\LaLa`: the local assistant ("Everything" option), with the knowledge libraries already indexed.

It installs for your user only, without asking for administrator rights. An update stays in the folder where the
IDE already was. Setup does not uninstall version 0.4: at the end it tells you which folder it is in, and you can delete it by hand. The indexes of the libraries of the IDE's LaLa are kept in `%LOCALAPPDATA%\DartRAD\lala`.

## What you need

- **Flutter SDK**: the DartRAD installer includes one ("Flutter SDK" component, selected by default). If you
  already have Flutter, DartRAD also finds it on the PATH. Tools ▸ **Set up the environment…** shows what the computer already has (Flutter, Git, Visual Studio with C++, Android SDK, JDK and a browser) and what is missing; it only looks, it installs nothing. Tools ▸ **Flutter doctor** tells you what Flutter is missing.
  With a project open, the summary appears in **Messages** after the command output. Without a project,
  the dialog shows the summary in the IDE language and the full output. **Copy** copies both.
  If Android SDK licenses are pending, run `flutter doctor --android-licenses` in a terminal and read the terms
  before responding. DartRAD does not accept licenses for you.
- **Git**: Flutter needs it on the PATH.
- To build for **Windows**: Visual Studio or the Visual Studio Build Tools with "Desktop development with C++".
- For **Android**: Android Studio (the Android SDK) and a phone with USB debugging turned on, or an emulator.
- Optional: the **LaLa** assistant (local, free) and a Claude API key.

## Your first project in 5 minutes

New to it? Pick the **Web** target before you press F9: the app opens in Chrome (or in Edge if Chrome is not installed) and you do not need to install Visual Studio or Android Studio.

1. File ▸ **New project…** (Ctrl+Shift+N). Choose the folder and the name (e.g. `Ola`). DartRAD creates a
   Flutter project with an empty `Form1`.
2. In the **palette** (on the left), Standard page, click **TButton** and then click the form: the button is
   placed there. Do the same with a **TEdit** and a **TLabel**.
3. Select the button and, in the **Object Inspector**, change `Caption` to `Greet`.
4. **Double-click the button**: DartRAD creates the OnClick event handler and opens the code.
5. Type:

   ```dart
   void button1Click(TComponent sender) {
     label1.caption = 'Hello, ${edit1.text}!';
   }
   ```

6. Press **F9**. DartRAD saves everything and opens the app on the selected target. Type your name and
   tap the button.
7. With the app open, change the text in the code and press **F9** again (or Ctrl+R): the change shows up right
   away, without closing the app (hot reload).

There is also the **Sample project…** (a "Hello DartRAD" form with events already written) and the
**Component gallery…** (a form with every component, so you can see what they look like).

## Starting from a template

File ▸ **New project from template…** (or **From a template** on the welcome screen) creates a small but
complete app, ready to run with **F9**. Choose the template, the project name and the folder, as with a new
project. The sample data is written in code, in `lib/app/`: the app runs without internet or API keys.

| Template | What it has |
|---|---|
| **List with details** | Contacts with search and sections by letter (`FormLista`), and a form to create, edit and delete them, with validation (`FormContacto`). |
| **Login and members area** | Sign-in with email and password validated and checked in code (`FormLogin`); home page with shortcuts, messages and a "Sign out" that asks before leaving (`FormInicio`, OnCloseQuery). |
| **Shop** | Catalogue grid with category filters and search, with the cards built in code (`FormCatalogo`); product page with quantity (`FormProduto`); cart with the total and a simulated order (`FormCarrinho`). |
| **Admin dashboard** | Shell with TNavigationBar and TFormHost (`FormPainel`); summary cards and a bar chart (`FormResumo`); orders table with filters (`FormEncomendas`); customers (`FormClientes`); settings with dark mode and font size (`FormDefinicoes`). |

The project created is a normal DartRAD project: change the forms in the designer and the code in the units, and
swap the data in `lib/app/` for your own database or API (see [Lists and data](08-listas-e-dados.md)). The
templates use only palette components and show the techniques from the other chapters:
[flowing layout](05-layout-que-flui.md), [navigation](06-formularios-e-navegacao.md) and
[validation](07-campos-e-validacao.md).

## How a project is organized

```
Ola/
  Ola.radproj            the project: forms, title, main form, theme, startup
  lib/main.dart          generated by DartRAD (do not edit)
  lib/rad/dartrad.dart   the runtime: TButton, TLabel… built on Flutter (copied on save)
  lib/forms/form1.rform  the form design, in JSON (like Delphi's .dfm)
  lib/forms/form1.g.dart the TForm1Base class, generated (do not edit)
  lib/forms/form1.dart   YOUR code: class TForm1 extends TForm1Base
  windows/ android/ web/ created by flutter create
```

A DartRAD project is a normal Flutter project: it opens in VS Code or Android Studio and builds without DartRAD.

## Next

- [The IDE](02-o-ide.md): the windows and the menus.
- [Designing forms](03-designer.md).
- [Code and events](04-codigo-e-eventos.md).
- [Flowing layout](05-layout-que-flui.md): screens that adapt to phone, tablet and computer.
- Coming from Delphi? Read [From Delphi to DartRAD](14-do-delphi-para-o-dartrad.md).
