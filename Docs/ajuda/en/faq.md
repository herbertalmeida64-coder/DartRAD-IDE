# Frequently asked questions

Keywords: FAQ, questions, doubts, problems, troubleshooting, error, help, why, how, not working, doesn't work, computer, requirements, RAM.

## General

**What computer do I need?**
At least 64-bit Windows 10 (version 1809 or later), a 2-core x64 processor, 8 GB of RAM and a 1366 x 768 screen. To run the local assistant with the models on your own PC, 16 GB of RAM and a graphics card with 8 GB of video memory. To build Windows apps you also need Visual Studio (or the Visual Studio Build Tools) with "Desktop development with C++". For the Web you only need Chrome or, if Chrome is not installed, Edge. For Android, Android Studio.

**Is DartRAD free? Does it need the internet?**
The IDE and LaLa work without the internet (LaLa runs on your PC). The internet is only needed to
download packages from pub.dev, for the Claude assistant (it uses your API credits) and for your apps that
fetch data.

**Does a DartRAD project lock me into DartRAD?**
No. It is a normal Flutter project: it builds and opens in VS Code or Android Studio without DartRAD. The
generated code (`*.g.dart`, `main.dart`) and the runtime (`lib/rad/`) stay in the project.

**Which platforms does it build for?**
Windows (.exe), Android (.apk and App Bundle) and the Web, from Windows. iOS and macOS need a Mac (the Flutter
project is the same).

**Which Flutter version does it use?**
The one from the setup's Flutter SDK component (or the one it finds in the PATH, or the one in Tools ▸ Options).
Tools ▸ Flutter doctor shows it.

**I uninstalled it and my settings stayed. Is that normal?**
Yes, on purpose: settings.json stays in `%APPDATA%\DartRAD`, so a reinstall comes back as it was. If you do not
want it, delete that folder by hand.

**Does uninstalling DartRAD IDE delete my LaLa?**
The folder in question is `LaLa`, next to the IDE's folder, by default `C:\VBC SoftSuite\LaLa`.

- **Up to and including 1.3.0, yes:** uninstalling deletes the whole folder, even if you did not select LaLa in setup, and even
  if it has files of yours or a LaLa that was already there. Before you uninstall one of these versions, copy it
  somewhere else. The Microsoft Store version does not do this.
- **In 1.4, only what is ours:** the LaLa files that DartRAD IDE installs are removed, and the others stay. If the folder
  already had a LaLa that was not installed by DartRAD IDE, setup does not copy, change or delete files in there: it only
  limits access to the folder to your account, SYSTEM and Administrators, even if you do not select LaLa. Other accounts on
  this Windows PC may no longer be able to open it. Setup only warns you first if you select the LaLa component; without it,
  or in a silent installation, no warning appears. The LaLa that came with 1.0.0 or 1.0.1 counts as not ours: to get the new
  one, rename that folder and run setup again.
- **The libraries that DartRAD IDE installs** (`acervo\dartrad` and `acervo\flutter-dart`) are replaced and removed as a
  whole, when updating and when uninstalling. Do not keep files of yours in there: put them in another folder, next to them.
- **One case that 1.4 cannot tell apart:** if a version from 1.0.2 to 1.3.0 installed LaLa on top of one that was already
  there, it replaced the files with the same names as ours right then, and 1.4 takes the folder as ours. When uninstalling,
  it removes them by name, including those of the full LaLa's window and bridge; the others stay. If this is your case,
  copy the folder before you update or uninstall.

## Designing

**I put a component inside a TScrollBox and it ignores Left/Top. Why?**
In flowing containers, the position is the order in the Structure tree (so that screens adapt). Dragging changes
the order. See [Flowing layout](05-layout-que-flui.md).

**How do I make the screen adapt to the phone and to the computer?**
A TScrollBox with Align = alClient and MaxContentWidth, the fields inside it, rows with a TFlowPanel fdRow and
cards in a TGridPanel with MinItemWidth.

**The TLabel text is cut off.**
Turn on `WordWrap` (it wraps to the next line) and leave `AutoSize` on inside a flowing container.

**How do I put an icon on a button?**
The TButton's `Icon` property (Material icon name, e.g. `save`); `IconPosition` chooses the side. There are also
TIcon and TIconButton.

**How do I change the color of everything at once?**
Project ▸ Project options ▸ primary color; and use theme colors (`clPrimary`, `clSurface`…) in the components.

## Code

**Where do I write the code?**
In `lib/forms/<form>.dart` (Code tab, F12). Never in the `.g.dart`, which is rebuilt on save.

**I changed a component's Name and the code stopped compiling.**
The name in code changes with the Name (`Button1` → `button1`). Update the references to that component in your
code; Messages shows the lines with errors.

**How do I pass data between forms?**
With a constructor or fields in the destination form: `TFormDetalhes(produto).show();` See
[Forms and navigation](06-formularios-e-navegacao.md).

**How do I wait for a form to close and get a value back?**
`final r = await TForm2().showModal();` and, in TForm2, `close(valor);`.

**How do I ask "Leave without saving?" on close, also with the phone's Back button?**
OnCloseQuery event: `canClose = await confirmDlg(...)`.

**Can I use packages from pub.dev?**
Yes, any of them: add it to the `pubspec.yaml`, Project ▸ Get packages, and import it in the unit. Widgets from
packages are shown with a TWidgetHost.

**How do I access a database / the internet?**
With packages (http, sqflite, drift, supabase_flutter…) in a service in `lib/app/`, called in the events with
`await`. See [Lists, data and images](08-listas-e-dados.md).

**After an `await` I get the error "the form is no longer mounted".**
The user closed the screen in the meantime. Check `if (!mounted) return;` after each `await` before touching
the components.

## Running and building

**The antivirus blocked or deleted dart.exe.**
Some company antivirus products (Kaspersky, for example) flag Flutter's `dart.exe` as suspicious when it
downloads packages, and block or delete it. Without it nothing builds: the IDE warns you on startup that
`dart.exe` is missing, and `flutter` says "is not recognized". Ask whoever manages the antivirus for an
exception for the folder `C:\VBC SoftSuite` (where DartRAD IDE, Flutter and Git are). Then delete the folder
`C:\VBC SoftSuite\DartRAD Studio\flutter\bin\cache` and run Tools ▸ Flutter doctor: Flutter downloads what
was there again, `dart.exe` included (it is Google's, the one that comes with Flutter).

**I press F9 and nothing happens.**
Look at Messages. Usual causes: Flutter not found (Tools ▸ Options), Visual Studio with C++ is missing
(Tools ▸ Flutter doctor), a build error in the code (the file and the line appear in Messages).

**The change does not appear in the open app.**
F9 or Ctrl+R hot reload. Changes to the startup, to the packages or to `main.dart` need a stop
(Ctrl+F2) and a new run.

**Where is the .exe / the .apk?**
`build\windows\x64\runner\Release\` (distribute the whole folder) and `build\app\outputs\flutter-apk\app-release.apk`.

## Importing Flutter projects

**I imported a screen and part of it ended up in a gray box in the designer.**
It is a TWidgetHost: what the converter does not translate into components (builders, slivers, animations) keeps
the original code and works in the app. See the `importacao_*.md` report.

**Does the importer change my original project?**
In adopted mode it does not touch `main.dart`, the runner or the fonts; it creates `lib/forms/` and `lib/rad/`.
Even so, try it on a copy first.

## Assistants

**The LaLa panel says "Ollama is not answering".**
LaLa in the IDE talks directly to Ollama on this PC. Open Ollama and press "Try again". If Ollama is open but
has no models, run "Configurar o LaLa" (set up LaLa) from the Start menu. If LaLa is not installed, run the DartRAD
setup with the LaLa component and then "Configurar o LaLa".

**LaLa answers slowly.**
The local model runs on the graphics card (or on the processor, if there is no card). Close other heavy programs,
or choose a smaller model in the panel.

**LaLa makes up properties that do not exist.**
Select the component before asking and check in the [Reference](referencia/indice.md) (F1). Update the
library indexes after updating DartRAD.

**Does Claude cost money?**
Yes, it uses your Anthropic API credits; the panel shows the estimated cost. LaLa is free.
