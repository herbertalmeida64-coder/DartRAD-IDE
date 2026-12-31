# DartRAD IDE 1.4.1

Português: [README.pt.md](README.pt.md)

A Delphi-style visual IDE for Windows, written in Flutter/Dart. You design forms with the
palette, the Object Inspector and the designer. Event code is written
in Dart, and the result is Flutter apps for Windows, Android and Web.

## Project status

The source is open under the [MIT License](LICENSE) and the project is frozen: active development
has stopped; contributions and forks are welcome.

- Installers: <https://github.com/herbertalmeida64-coder/DartRAD-Studio>
- Website: <https://dartrad.vbcsoftsuite.com>

## Building

You need Flutter for Windows (with the Visual Studio C++ tools):

```powershell
flutter pub get
flutter run -d windows
```

The installer is built with Inno Setup 6 from the `installer/` folder (see the section on the IDE code layout).
The full setup also bundles LaLa and its libraries, which are not part of this repository.

### Portable version

A single `.exe` that opens the IDE without installing it (run `flutter pub get` once first: the build is offline):

```powershell
powershell -ExecutionPolicy Bypass -File installer\compilar_pasta_neutra.ps1 -Portatil -Destino C:\build\dartrad-portatil
powershell -ExecutionPolicy Bypass -File installer\compilar_portatil.ps1
```

- Its settings go in the `DartRAD-Portatil-Dados` folder next to the `.exe`. It does not update itself.
- Running apps (F9) still needs Flutter and the C++ tools on that computer.
- Keep the `.exe` in a folder of its own, and do not use a portable copy (or its settings folder) that came from
  someone you do not trust.

## Opening

After `flutter build windows`:

```powershell
& ".\build\windows\x64\runner\Release\dartrad_studio.exe"
```

On the start screen: **Sample project** creates a "Hello DartRAD" form that already
has events. You can also open a project directly: `dartrad_studio.exe caminho\Projeto.radproj`.

## How to use it (same as Delphi)

| Delphi | DartRAD |
|---|---|
| Click the palette and then the form | same (Shift keeps the component selected in the palette; double-clicking the palette places it right away) |
| Object Inspector (Properties / Events) | same, with expandable Anchors and Font and the list editor (Items, Lines) |
| Double-click a button → `Button1Click` | creates `void button1Click(TComponent sender)` and opens the code |
| F12 form/unit | same |
| F9 run | `flutter run -d windows`. With the app running, F9 applies the changes hot |
| Ctrl+F9 build | `flutter build windows` (the Run menu also has APK and Web) |
| Ctrl+F2 stop | same |
| Align (alTop, alClient…) and Anchors | same, also on the phone |

In code, components behave as in the VCL:

```dart
void btnOkClick(TComponent sender) {
  label1.caption = 'Olá, ${edit1.text}!';   // redraws by itself
  listBox1.items.add(timeToStr(now()));
  if (checkBox1.checked) showMessage('Feito');
}
```

## Project files

```
Projeto1/
  Projeto1.radproj          project (forms, title, main form)
  lib/main.dart             generated
  lib/rad/dartrad.dart      runtime (TButton, TLabel… components on top of Flutter)
  lib/forms/form1.rform     form design (like the .dfm), JSON
  lib/forms/form1.g.dart    generated TForm1Base class (do not edit)
  lib/forms/form1.dart      your code: class TForm1 extends TForm1Base
  windows/ android/ web/    created by flutter create
```

A DartRAD project is a normal Flutter project: it opens in VS Code and builds
without DartRAD.

## Components

Standard: TMainMenu, TPopupMenu, TLabel, TButton, TIcon, TIconButton, TEdit, TMemo, TCheckBox, TComboBox, TListBox, TRadioGroup,
TPanel, TGroupBox.

- **Material icons** (Icon on TButton, TIcon, TIconButton): by their Flutter name (church, menu_book,
  play_arrow, with _outlined/_rounded/_sharp variants); in the inspector, … opens the searchable list. The generated
  code writes Icons.name. On TIconButton, the Hint is the tooltip and the name read by screen readers.
  `tool/gerar_icones.dart` rebuilds the IDE's list after updating Flutter.
Additional: TSwitch, TProgressBar, TTrackBar, TImage, TPageControl (with TTabSheet), TStringGrid, TListView,
TBlocksView.

- **TListView**: data-bound list (`Reorderable` + `OnReorder` to change the order by dragging). In code: `listView1.items = [TListItem(title:, subtitle:, icon:, imageUrl:,
  trailing:, badge:, section:, data:)]`; `OnItemClick` with `itemIndex` and `selectedItem.data`. Fixed items in the inspector
  (`Lines`: `Título;Subtítulo`). In a flowing container it is a column; with a fixed height, it scrolls.
- **TBlocksView**: rich content in blocks (`paragraph`, `heading`, `quote`, `list`, `image`), with the theme's colors and
  font. In code: `blocksView1.blocks = <JSON list from the API>`; in the inspector, `Lines` with `#`, `>` and `-`.
- **TDateEdit** / **TTimeEdit**: date (`DateText` YYYY-MM-DD, `FirstDate`/`LastDate`; in code `date`) and time
  (`TimeText` HH:MM; in code `time`), in the language's format, with a calendar/clock and × to clear.
- Fields with **ErrorText** and **HelperText** (TEdit, TMemo, TDateEdit, TTimeEdit); `MaxLength` also on TMemo.
  `confirmDlg(titulo, mensagem, confirm: 'Apagar', destructive: true)` for dangerous actions.
- **Opacity** on all components; **TImage.bytes** (in-memory image, code only) takes precedence over `Picture`.
- **TChip** (label `ckLabel`, action `ckAction`, filter `ckFilter`) and **TSegmentedButton** (`Items`, `ItemIndex`,
  `OnChange`; icons in code with `icons`). `showSnackBar('Guardado', action: 'Desfazer', onAction: ...)` for
  short confirmations.
- In rows (TFlowPanel `fdRow`), texts, buttons with `AutoSize` and pills use the width of their content, at most the
  width that is left; the icon is centered on the text.
- **TWidgetHost** (exception): shows a Flutter widget built in code (`host.builder = (context) => ...`) for what
  does not exist as a component (Bible reader, PDF, video). In the designer it is a box with the name.
- **TImage**: `Fit` (`ifCover`, `ifContain`…), `BorderRadius`; internet images with drawn loading and error states.
  For protected images: `Application.resolveImageUrl = (url) async => urlAssinado` and
  `Application.imageHeaders = (url) => {...}` (at startup; keys never in the `.rform`), or `image1.headers`.
Layout: TFlowPanel, TGridPanel, TScrollBox, TNavigationBar, TFormHost. System: TTimer, TColorDialog (and those from the
optional units: TOpenDialog, TAudioRecorder, TWindowTitle).

- **TColorDialog** (non-visual): `if (await colorDialog1.execute()) panel1.color = colorDialog1.color;`. Swatches,
  R/G/B sliders and hexadecimal; opens on the color in `Color`. No packages.
- **TSegmentedButton** that does not fit the width: each segment gets the width of its text and only the
  longest ones shrink, with the text on two lines.

- **Application shell**: a form with a **TNavigationBar** (`alBottom`; TNavItem destinations with `Caption`,
  `CaptionKey`, `Icon`, `SelectedIcon` and `Badge`; right-click ▸ New destination) and a **TFormHost** (`alClient`). In the
  bar's `OnChange`: `hostMain.form = <the destination's form>`. Forms already shown stay alive (OnCreate
  runs once; when you come back, OnShow runs). On wide screens (`WideBreakpoint`) the bar moves to the top with
  text.
- **SemanticLabel** (all components): what screen readers say (images, icons, cards).

- **TPageControl**: starts with two pages; right-click ▸ New page. In the designer, clicking a
  tab switches page. In code: `pageControl1.activePageIndex = 1` or `tabSheet2.activate()`.
  `TabsFill` spreads the bar's width across the tabs and `TabBarMaxWidth` limits it and centers it.
- **TStringGrid**: `stringGrid1.cell(c, r)` / `setCell(c, r, 'x')` (like `Cells[c, r]`). In the inspector,
  `Rows` has one line per row with the cells separated by `;`. `Editing = True` allows typing.
- **TRadioGroup**: `Items`, `ItemIndex`, `Columns`; `radioGroup1.text` gives the chosen option.

## Flowing layout (Layout page)

For screens that adapt to phone, tablet, desktop and large text. In these containers the
components are placed one after another in the order of the Structure tree, with `Gap` between them and
`Padding` around them; `Left`/`Top` do not count. In the designer, **dragging changes the order** (and the arrows
move one place up/down); dropping a component from outside inserts it at the mouse position.

- **TScrollBox**: area that scrolls vertically, children in a column. `MaxContentWidth` centers the
  content on wide screens; `OnRefresh` is "pull to refresh" (if the procedure is `async`,
  the spinner stays until it finishes).
- **TFlowPanel**: column (`fdColumn`) or row (`fdRow`), with `Wrap` to continue on the next
  line. In a row, a child with `Align = alClient` takes the remaining space.
- **TGridPanel**: grid with `ColumnsPhone/Tablet/Desktop` (less than 600 px, less than 1000 px,
  1000 px and up, of the grid's own width) or `MinItemWidth`; `ItemHeight` and `CenterItems`.
- Height of children: a `TLabel` (with `AutoSize`, the default) and a flowing container measure their
  content; the others use `Height`. In a column, the width is the container's (`AlignItems`).
- Box appearance (TPanel and these three): `BorderRadius`, `BorderColor`/`BorderWidth`, `Elevation`
  (shadow) and `Color2`/`GradientAngle` (gradient). A TPanel with `OnClick` reacts like a card.

## Theme, languages and application startup

In Project ▸ Project options (saved in the `.radproj`, applied in the generated `main.dart`):
- **Primary / secondary color**, **font** (the families in `assets/fonts`, registered automatically in
  `pubspec.yaml` in a marked section; if the pubspec already has a hand-written `fonts:`, DartRAD leaves it alone) and
  system / light / dark **mode**. The designer draws with the primary color and the font.
- **Theme colors** in the inspector: `clPrimary`, `clOnPrimary`, `clPrimaryContainer`, `clSurface`,
  `clSurfaceContainer`, `clOnSurface`, `clOutline`… They follow the primary color and dark mode; fixed
  colors (`#RRGGBB`) do not change.
- **Startup**: `app/arranque.dart#arrancar` = function `Future<void> arrancar()` in
  `lib/app/arranque.dart`, run (with `await`) before the first form. That is where you open the
  database, set up services and define the languages.

In code (`Application`, usually at startup or on the settings screen; changing it redraws
the application):
- `Application.themeMode = TThemeMode.tmDark`, `Application.textScale = 1.3` (multiplies the system
  scale), `Application.seedColor`, `Application.fontFamily`, or `Application.lightTheme` /
  `darkTheme` with a hand-made `ThemeData`.
- `Application.localizationsDelegates`, `supportedLocales`, `locale`; and `Application.translate =
  (chave) => ...` for the components' **CaptionKey** (the written Caption stays as a fallback and is what
  the designer shows).
- `Application.builder` (to wrap the app, e.g. with providers) and `Application.onRoute` /
  `openRoute('/avisos/3')` for deep links (on the web, the initial address goes to `onRoute`).

## Flutter projects made outside DartRAD

- **File ▸ Open existing Flutter project…** (choose the folder with the `pubspec.yaml`): DartRAD creates its
  `.radproj` in **adopted mode** and a `Form1`. It does not touch `lib/main.dart`, the Windows runner or the fonts
  in the `pubspec`; it only manages `lib/forms/` and `lib/rad/` (and adds the packages of the optional units you use).
- **DartRAD forms in your app**: `Navigator.push(context, MaterialPageRoute(builder: (_) => TForm1().widget()))`;
  in the app's `MaterialApp` set `navigatorKey: radNavigatorKey` (from `rad/dartrad.dart`) so that `showMessage`,
  `show()` and `close()` work.
- **Your app's widgets in a DartRAD form**: a **TWidgetHost** with `WidgetCode` (e.g. `HomeScreen()`) and the
  `Imports` it needs (one per line: `package:minha_app/screens/home.dart`). DartRAD generates the `builder`.
### Converting Flutter screens to DartRAD forms

**File ▸ Import Flutter screens…** (or `dart run tool/importar_flutter.dart <pasta do projeto> <ecra.dart> ...`)
reads the `.dart` files (with `package:analyzer`, without compiling them) and creates one form per public screen
(`StatelessWidget` or `State<...>`):

- **Widgets → components**: Scaffold/AppBar (Caption, TitleBar), Column/Row/Wrap (TFlowPanel), ListView and
  SingleChildScrollView (TScrollBox), Padding/Center/SizedBox/Container/Card (panels with Padding, color, corners,
  shadow), Expanded (alClient), Text (TLabel, with the style), buttons (TButton, with icon), IconButton, Icon,
  TextField (TEdit/TMemo), Checkbox/Switch/…ListTile, Slider, Image.asset/network, ListTile, Divider, progress
  indicators. Equal `SizedBox` spacers become `Gap`.
- **Wrappers** passed through and translated: SafeArea, Material, Tooltip (Hint), Opacity, Visibility (visible),
  InkWell/GestureDetector (OnClick), ClipRRect (corners), RefreshIndicator (OnRefresh); a widget of the app's own
  with `children: [...]` becomes a container; a stateless widget from the same file called without arguments is put in
  its place. State providers (Provider, Consumer…) are never passed through.
- **Code**: the State's fields and methods go to the unit; `initState` → `formCreate`, `dispose` → `formClose`;
  the `build()` code before the `return` goes to `_prepareBuild()` (local variables become fields); the
  texts that depend on state go to `_updateTexts()`, called on open and wherever there was a `setState`; the
  widget's parameters become `late` fields; the TextField controllers become `editX.text`.
- **What does not convert** (LayoutBuilder, builders, slivers, generated lists) stays in a **TWidgetHost** with the
  original code; the file's private declarations are copied to the unit and the relative imports
  rewritten, so it compiles.
- **Report** `importacao_AAAAMMDD_HHMM.md` with the converted percentage and the list of what to review. Files from
  outside `lib/` are copied to `lib/importado/`.

Measured on screens of a real app: Configurações 85 %, A nossa igreja 63 %, Privacidade and Sobre 100 %, and the
generated code compiles without errors inside the project.
## Optional units (components with their own packages)

Some components need a package from pub.dev. So that they do not weigh on every project, they live in an
**optional unit** (`lib/runtime/dartrad_<unidade>.dart`): on save, DartRAD copies it to `lib/rad/` and
adds the package to the `dependencies` in `pubspec.yaml` **only** in the projects that use the component; the generated
code imports it only in the forms that use it. Table in `radUnits` (`lib/core/meta.dart`).

- `audio`: **TAudioPlayer** (`just_audio`): play/pause, ↺/↻ `SkipSeconds`, position bar, speed;
  `Url`, `Title`, `AutoPlay`; in code `play()`, `pause()`, `seek()`, `resolveUrl` (signed URLs),
  `headers`; `OnStateChange` event (`state`, `position`, `duration`).

- `files`: **TOpenDialog** (`file_picker`, non-visual): `Filter` (`jpg;png;pdf`), `Title`, `Multiple`;
  `if (await openDialog1.execute()) { final bytes = await openDialog1.files.first.readBytes(); }`.
- `recorder`: **TAudioRecorder** (`record`, non-visual): records AAC/.m4a; `start()` (false without a microphone),
  `pause()`, `resume()`, `stop()` → path, `cancel()`; `elapsed`, `level`; `MaxSeconds`, `BitRate`, `Mono`;
  `OnTick` and `OnStateChange` events.
- `window`: **TWindowTitle** (`ffi`, pure Dart, no native plugin; non-visual): on the main form, keeps the
  Windows window title equal to the `Caption` (it changes with the code and with the language); `Title` sets a different fixed text.
  On the web it changes the tab title. It is the first unit with two files (`RadUnit.extra`): the
  `dartrad_window_win.dart` has the `dart:ffi` and is only imported where it exists, so the web keeps compiling.

Command-line tools that save projects: `ProjectIO(tool, runtime, unitSources:
ProjectIO.unitSourcesFrom(<pasta do DartRAD>))`.

## Menus

Put a **TMainMenu** on the form and double-click it (or right-click ▸ Menu editor…):
new item, subitem, separator, move up/down, change level. Each item has Caption (`&` marks the
Alt letter, `-` is a separator), Name, ShortCut (`Ctrl+S`, `Ctrl+Shift+N`, `F5`…), Checked and
Enabled. As in Delphi, **clicking a menu item in the designer creates its OnClick** and opens the code.
In the app, the menu bar appears below the title and the shortcuts work. To close the app:
`Application.terminate()`.

**TPopupMenu** (context menu): the items are made in the same editor. Then you choose the menu in the
`PopupMenu` property of each control that should open it (right mouse click, long press on the phone). `OnPopup` runs
before it opens (`popupMenu1.popupComponent` tells which control it was on); in code, `popupMenu1.popup(x, y)`.

## Code Insight

In the code editor, when you type `button1.` the list of properties, methods and events appears;
keep typing to filter, arrows to choose, Enter or Tab to insert, Esc to close.
It works in chains (`listBox1.items.`), with `sender.` and `Application.`. **Ctrl+Space** lists the
form's components, the routines (`showMessage`, `intToStr`…) and the colors.

## Changing container and automatic `uses`

- Dragging a component and dropping it inside a panel, GroupBox or page changes its container
  (Ctrl+Z undoes it). Dropping it on the form's background takes it out of the panel.
- Like Delphi's `uses`: on save, if a form's code uses `TForm2`, DartRAD
  adds `import 'form2.dart';` by itself.

## Assistant

Panel on the right (View ▸ Show the assistant, or **Ctrl+Shift+A**), with two engines in
tabs: **LaLa** (the default, local and free) and **Claude** (API, with your credits).
Options in Tools ▸ Assistant…

### LaLa (default)

LaLa in the IDE (a modified OpenJarvis) talks directly to Ollama on this PC (`127.0.0.1:11434`). Nothing leaves the PC.
In the IDE it is only the chat in the panel, the libraries and the forms; the full LaLa, with voice, installs separately:
[LaLa page](https://lala.vbcsoftsuite.com/).

- **Ollama**: the panel shows its status and models. If Ollama does not answer, open it and press
  "Try again".
- **How it answers**: before each question it searches the library (with the type of the selected
  component) and sends the local model the DartRAD instructions, the project summary, the code of the
  open form and the excerpts it found. The answer comes with code to "Copy" or "Insert into the
  code"; LaLa **does not change the project by itself** (that is Claude's job).
- **Model**: `qwen3:4b` by default; the list in the panel comes from Ollama.
- **Library (RAG)**: LaLa's indexes (`gui\rag.py`: SQLite, BM25 words + vectors from
  `qwen3-embedding:0.6b`) are in the IDE's profile, `%LOCALAPPDATA%\DartRAD\lala`. Enabled by default:
  - *Flutter and Dart*, in `C:\VBC SoftSuite\LaLa\acervo`: the official Flutter documentation
    (`flutter/website`, with the cookbook examples), the Dart one (`dart-lang/site-www`), the official
    samples (`flutter/samples`) and the READMEs of the official packages (`flutter/packages`);
  - *DartRAD IDE*: the manual, the component reference and the commented runtime.
  **Update the indexes…** reindexes only what changed, with the progress in Messages.
  Word search works right away; the vectors (search by meaning) take time, especially
  if the graphics card is busy with another model.
- Claude also gets the `pesquisar_biblioteca` tool, to check an API before using it.

### Claude

Claude sees the open project and can design forms, write event procedures,
fix build errors (it runs `flutter analyze` by itself) and explain code. It uses **your
API credits**.

- **Key**: Tools ▸ Assistant… ▸ Claude ▸ paste the key from console.anthropic.com. It is stored
  encrypted with Windows data protection (only your account can read it) in
  `%APPDATA%\DartRAD\assistente.json`. If the `ANTHROPIC_API_KEY` variable exists, it uses that one.
- **Model**: Claude Opus 5.5 by default (US$ 4 / 20 per million input/output tokens);
  Sonnet 5.5 and Haiku 5.5 are cheaper, Fable 5.2 is the most capable. The panel shows the estimated
  cost of the last answer and of the session. The instructions and the history are cached, which makes
  long conversations much cheaper.
- **Effort**: `high` by default (good for designing and coding); `low` for simple questions.
- **Undo**: each change by the assistant is undone with Ctrl+Z, or all at once with
  "Revert the changes of this answer". In the options you can set it to only read and suggest.
- **Refusals**: on the models that support it, automatic fallback is enabled (`fallbacks: "default"`):
  if the model refuses a request by mistake, the API tries another model in the same call.
- Code blocks in the answer have "Copy" and "Insert into the code" (at the editor's cursor).

### Connecting other agents

**Outward (the assistant consults other agents):** Tools ▸ Assistant… ▸ External
agents. Two types: *Claude API* (another Claude with another key, model or instructions) and
*JSON webhook* (any service that accepts `POST {"pergunta": "..."}` and answers
`{"resposta": "..."}`). Claude then has the `consultar_agente` tool.

**Inward (other agents use DartRAD):** *Local API* tab. It starts a server only on
`127.0.0.1`, protected by a token, with:
- **MCP** at `/mcp` (Claude Code, Claude Desktop and other MCP clients). For Claude Code:
  `claude mcp add --transport http dartrad http://127.0.0.1:47800/mcp --header "Authorization: Bearer <token>"`
  (the dialog copies the command with the token).
- **REST**: `GET /api`, `GET /api/estado`, `POST /api/assistente {"mensagem": "..."}`,
  `POST /api/ferramentas/<nome>`.
The connected agent has the same tools as the assistant (see the project, place components, write
events, check) and `perguntar_assistente` to talk to the IDE's Claude.

### Testing without spending credits

`dart run tool/api_falsa.dart 47911` starts a fake API with a fixed conversation; then
`$env:DARTRAD_API_URL="http://127.0.0.1:47911"; $env:ANTHROPIC_API_KEY="falsa"` and open the IDE.
`--ask "texto"` sends a message at startup (useful with `--screenshot`).

## Multiple selection and alignment

- Shift+click (or Ctrl+click) adds components to the selection (only from the same container, as in Delphi).
- Dragging on the form's background selects by rectangle. Inside a container (panel, group box, TScrollBox…):
  Ctrl+drag, or just drag if the container does not move (Align other than alNone, a TTabSheet). Ctrl+A
  selects all siblings.
- With several selected: dragging moves them all, Del deletes them all, Ctrl+C/Ctrl+V copies them all, and the
  inspector shows the common properties (changing one changes it in all).
- Alignment bar (above the designer) and Edit ▸ Align: left, right, centers, top,
  bottom, space equally, same width/height, center in the container. The first selected is the reference.

## Visual style

Project ▸ Project options ▸ **Material** (modern) or **Classic Windows** (3D bevels like
Delphi 7: buttons, sunken boxes, grids, tabs, block progress bar). It applies
to the designer and to the compiled application (`Application.run(style: TRadStyle.rsClassic)`).

## IDE code structure

- `lib/runtime/dartrad.dart`: components, Align/Anchors layout, `Application`, `showMessage`.
  The same file draws the designer and runs in the apps, so what you see in the designer is what you get in the app.
- `lib/core/`: pure Dart. Metadata, model, code generator, create/open/save, calls to `flutter`.
- `lib/ide/`: IDE state (`StudioController`), link to the components.
- `lib/ui/`: designer, inspector, palette, code editor, main window.
- `tool/criar_exemplo.dart`: creates the sample project from the command line (`--galeria`, `--classico`).
- `tool/teste_execucao.dart`: tests run → hot restart → stop.
- `lib/assistant/`: the assistant (Claude over HTTP, LaLa in `jarvis.dart`, tools, local API).
- `tool/jarvis_biblioteca.py` and `tool/jarvis_indexar.py`: search and index the libraries with
  LaLa's `rag.py` (they run with the Python of LaLa's environment; they ship inside the executable).

Installer: `powershell -ExecutionPolicy Bypass -File installer\compilar_setup.ps1` (needs Flutter and Inno
Setup 6). A single command builds the IDE, prepares the LaLa libraries, runs `ISCC` and checks the result. The
output is `installer\Output\DartRAD_IDE_<version>_setup.exe`: it installs per user, without asking for
administrator rights, in `C:\VBC SoftSuite\DartRAD IDE` (an update stays in the folder where the IDE already
was), with an optional shortcut and `.radproj` file association.

Setup carries the IDE and, if selected, LaLa. The tools are downloaded during installation, only the missing
ones, and checked by SHA-256 (Microsoft's installer, by its signature):
- **Flutter SDK** (default): in `<app>\flutter`. The IDE first uses the Flutter chosen in Options, then this one,
  the one setup found on the computer and the one on the PATH.
- **Portable Git** (default): in `<app>\git`. Flutter needs it.
- **Visual Studio C++ tools**: to build Windows apps. The installer is Microsoft's and asks for administrator
  rights.
- **LaLa**: in `C:\VBC SoftSuite\LaLa`, next to the IDE, with the libraries and indexes already built, without
  models or personal data, and with Python, uv and Ollama if they are missing. At the end, "Configurar o LaLa"
  (set up LaLa) creates the Python environment and downloads the models, asking first.

At the end, it warns if Flutter, Git or the C++ tools are missing. The LaLa package that goes into the setup is changed
with `-Definir LaLaSrc=<folder>`; the other definitions only work in a test setup (`-Teste`). The setup that is
published is made with `installer\compilar_pasta_neutra.ps1`, which copies the commit to a neutral folder, builds it
there and refuses a build with development paths.

**Uninstalling and the LaLa folder:** up to and including 1.3.0, uninstalling deletes the whole folder of LaLa
(`C:\VBC SoftSuite\LaLa`), even with the person's own files; copy it first. The
Microsoft Store version does not do this. 1.4 only removes the files it installs.
In a LaLa that is not ours, setup does not change or delete files: it only limits access to the folder to the account
that installs, SYSTEM and Administrators, even if you do not select LaLa. Other accounts on this Windows PC may no longer be
able to open it. Setup only warns you first if you select the LaLa component; without it, or in a silent installation, no
warning appears. The libraries that DartRAD IDE installs (`acervo\dartrad` and
`acervo\flutter-dart`) are replaced and removed as a whole, when updating and when uninstalling. Do not keep files of yours
in there: put them in another folder, next to them. Limit: if a version from 1.0.2 to 1.3.0 installed LaLa on top of
one that was already there, 1.4 cannot tell them apart and removes our files by name; the others stay.
In that case, copy the folder before you update or uninstall.

When changing version, update `pubspec.yaml`, `kIdeVersion` (`lib/ui/dialogs.dart`) and `AppVersion` in the `.iss`.

Tests: `flutter test` (core, layout, designer: placing, dragging, double-click, undo, multiple selection, alignment, PageControl, classic style, assistant with a fake API, LaLa with a fake Ollama and, if LaLa
is installed, the real search in `rag.py`).

## Theme and layout

View ▸ Theme ▸ Light, Dark or **Follow Windows** (the moon/sun button in the top right corner
toggles between light and dark). The theme, the panel sizes and whether the assistant is visible are
saved in `%APPDATA%\DartRAD\settings.json`. `--theme dark|light|system` changes it only for that session.

## Object Inspector from the keyboard

As in Delphi: **F11** moves the focus to the inspector. **↑ ↓** change property (also in the middle of
an edit, saving it), PgUp/PgDn/Home/End jump, **→ ←** expand and collapse groups (Font, Anchors).
**Enter** toggles True/False, cycles through the values of Align/Style/..., opens the list or
color editor and, on events, creates the procedure. **Starting to type** replaces the value; **Esc** restores it.
The active row is remembered when you switch component and the footer explains it: type, default value and
what it is for.

## Testing the app with a script (`--dartrad-drive`)

An app made in DartRAD, built in debug (the .exe that F9 leaves in
`build\windows\x64\runner\Debug\`) or in profile, accepts `--dartrad-drive guiao.json`: a JSON script that
clicks components by name with real taps, types into text boxes, waits, checks
properties (`expect`), answers the runtime's dialogs (`dialog`) and takes screenshots. It writes one line per
step to the output and to `guiao.log`, and closes the app with code 0 (passed), 1 (a step failed, with a screenshot) or
2 (invalid script). The release build does not include this code. Steps, names and limits:
`Docs/ajuda/en/12-executar-e-compilar.md`.

## Limitations of 1.1

What 1.1 does not do yet, or does with a difference worth knowing about. The same list is in the IDE's Help
(Help ▸ 1.1 limitations), in `Docs/ajuda/en/limitacoes.md`.

- **Debugging**: Windows only in this version (Android and the Web run with F9, without the debugger); no
  conditional breakpoints, no expression evaluation and no value on hover.
- **Components with plugins on Windows** (TOpenDialog, TAudioPlayer, TAudioRecorder, TMapView): they only
  build with Windows Developer Mode on, which is off by default. The IDE warns you and opens the settings, but
  does not turn it on by itself. See "Run, build and publish".
- **Code Insight** knows the DartRAD components and routines, not the whole Flutter library.
- The **assistant** (LaLa or Claude) only sees the open project: it does not read other files on the disk or
  the internet.
- **Not seen on a phone**: 1.0 was checked on Windows. F9 runs on the devices Flutter can see and the Run
  menu builds APK and Web, but no app has been seen running on a real phone.
- **Field borders**: a TEdit with FlutterMetrics has the underline of Flutter's TextField; the border around
  fields (`OutlineInputBorder`) cannot be chosen yet.
- **Text fields without Material 3 measurements**: TEdit and TMemo do not have the Material 3 sizes and
  spacing of Flutter's text fields yet.
- **Menu button in the bar without a drawer, in app frames**: the Scaffold's drawer (`Drawer`,
  `NavigationDrawer`) is converted to a TDrawer, which the menu button in the bar opens. In an app frame with a
  drawer (an app widget that wraps the Scaffold, such as an AdminScaffold) the importer puts the menu button
  in the bar, but the drawer is not converted: the button opens nothing (the conversion report warns about it).
- **Icon colour in TListTile**: the row's icon has the theme colour; it cannot be changed on the component
  yet.
- **Cards in a centred column**: cards inside a centred column are 8 px narrower than in the original (for
  example 360 instead of 368).
- **Fidelity exceptions**: some screens converted by the importer do not look exactly like the original (for
  example lists with builders, slivers and animations, which stay in a TWidgetHost: they work, but cannot be
  edited in the designer). The conversion report lists, for each screen, what is left to review.
  Fidelity measured on 173 of 219 screens from third-party projects in the test bank (152 of the 173 pass);
  it was not measured on the others.
- **Conversion report**: with the IDE in English, the report the importer writes (and shows in Messages)
  is in English; the names, code and paths it quotes stay as they are in the source. The saved report's file
  name and the folders it mentions (`importacao_anterior/`, `reimportacao/`, `lib/importado/`) keep their
  Portuguese names.
- **TSwitch caption**: only the switch itself toggles it; clicking its Caption text does nothing (and a
  `--dartrad-drive` `click`, which taps the centre of the component, misses the switch). Leave the Caption
  empty and put a TLabel next to it.
- **Theme in the main form's OnCreate**: `Application.themeMode` set in the OnCreate of the main form does
  not apply at start-up: the app opens with the system theme until the theme changes again.
- **SnackBar over the next form**: a `showSnackBar` message stays visible for its 4 seconds on the form that
  opens next (as in Flutter).
- **`--dartrad-drive`**: only on Windows (and Linux and macOS) and only outside release; it does not click
  system dialogs (TOpenDialog) or native menus, and the screenshots do not include the window frame.
- **Rectangle selection inside a container**: use Ctrl+drag. Without Ctrl, dragging a free container moves it
  (in a container that does not move, such as an alClient panel, just drag).
- **TPopupMenu**: text boxes (TEdit, TMemo) keep the system menu (copy, paste); sub-items open in the same
  place as the menu, not beside it; TForm has no `PopupMenu` (put it on an alClient panel).
- **Window title** of a Windows app: it only changes while the app runs if the form has a **TWindowTitle**;
  on macOS and Linux the component does nothing, and in an adopted project with its own runner it may not
  find the window.
- **TColorDialog**: no transparency slider (it accepts a typed `#AARRGGBB`) and no saved custom colours.
- **TSegmentedButton**: without FlutterMetrics, texts that do not fit wrap to two lines and the third is cut
  with an ellipsis (with FlutterMetrics they overflow, as in Flutter).
- **Project files**: the editor only highlights Dart; "Search in project" does not replace; deleting a Dart
  file does not fix the `import`s in other files, and renaming one only fixes them with Code Insight on.
- **Internet images in the designer**: the designer does not fetch `http…` images (TImage, TListTile
  avatar, carousel, thumbnails): a placeholder with the address takes their place. They appear when you
  run the app. That way, opening someone else's project does not tell them you opened it.
- Help and IDE in Portuguese and English; other languages will come later.

Opening another form in code: `import 'form2.dart';` and `TForm2().show();` (or `await TForm2().showModal()`).

## License

[MIT](LICENSE), Copyright (c) 2026 VBC SoftSuite. Flutter, Dart, the packages and the third-party examples have
their own licenses: see [NOTICE](NOTICE). Flutter and the related logo are trademarks of Google LLC. DartRAD IDE
is not endorsed by or affiliated with Google.
