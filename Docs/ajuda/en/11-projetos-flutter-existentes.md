# Flutter projects made outside DartRAD

Keywords: import, convert, existing project, adopt, adopted mode, Flutter, widgets, StatelessWidget, StatefulWidget, migrate, TWidgetHost, import report, converter, importar_flutter, re-import, import again, replace, reimportacao, FutureBuilder, Provider, dead code, component names.

There are three ways to work with Flutter code that already exists, from the lightest to the most complete.

## 1. Adopt the project (without converting anything)

**File ▸ Open existing Flutter project…** (choose the folder with the `pubspec.yaml`): DartRAD creates its
`.radproj` in **adopted mode** and a `Form1`. It does not touch `lib/main.dart`, the Windows runner or the fonts in
the `pubspec`; it only manages `lib/forms/` and `lib/rad/` (and adds the packages of the optional units you use).

- **DartRAD forms in your app**:
  `Navigator.push(context, MaterialPageRoute(builder: (_) => TForm1().widget()))`. In the app's `MaterialApp`
  set `navigatorKey: radNavigatorKey` (from `rad/dartrad.dart`) so that `showMessage`, `show()` and `close()`
  work.
- **Testing with a script** (`--dartrad-drive`, see [Run, build and publish](12-executar-e-compilar.md)):
  since `main.dart` is yours, hand it the arguments: `void main(List<String> args) { radDrive(args); runApp(…); }`.
  Without DartRAD's `RadApp`, screenshots only work in a debug build.
- **Your app's widgets in a DartRAD form**: a **TWidgetHost** with `WidgetCode` (e.g.
  `HomeScreen()`) and the `Imports` it needs (one per line: `package:minha_app/screens/home.dart`).
- **DartRAD components inside a widget of yours**: drop them inside the TWidgetHost and use `child` (all of
  them, in a column) or `children` (the list) in `WidgetCode`, e.g. `MyCard(child: child)`. The designer
  shows the children below a strip with the name and the code; your widget around them only shows with the
  app running. If the code uses neither `child` nor `children`, the children do not appear (the strip says
  so). In code, it is `host.buildChild(context)` and `host.buildChildren(context)`.
- **The host's code in the inspector**: on a TWidgetHost placed in the designer, Enter on the `WidgetCode`
  row opens the code on several lines, with colours, and only saves it if the analyzer accepts it. Below it,
  the inspector lists the code's arguments: texts, numbers, `true`/`false`, Flutter enums
  (`MainAxisAlignment.center`) and colours (`Color(0xFF…)`, `Colors.red`) are changed there, and only that
  piece of the code changes (with Ctrl+Z). The rest (expressions, functions, variable names) is shown
  read-only. In hosts created by the importer, the code is in the unit (`host1.builder = (context) => …` in
  formCreate): the literals are edited in the inspector all the same, only that piece of the unit changes,
  and Enter opens the code at the builder. A builder assigned in more than one place, inside an `if` or with
  a `{ … }` body is read-only.

## 2. Import screens (convert to forms)

**File ▸ Import Flutter screens…** reads the `.dart` files you choose (with `package:analyzer`, without
compiling them) and creates **one form per public screen** (`StatelessWidget` or `State<...>`). Also from the
command line:

```
dart run tool/importar_flutter.dart [--substituir] <project folder> lib/screens/home.dart lib/screens/settings.dart
```

What is converted:

- **Widgets → components**: Scaffold/AppBar (Caption, TitleBar), Column/Row/Wrap (TFlowPanel), ListView and
  SingleChildScrollView (TScrollBox), Padding/Center/SizedBox/Container/Card (panels with Padding, color, corners,
  shadow), Expanded (alClient), Text (TLabel, with its style), buttons (TButton, with icon), IconButton, Icon,
  TextField/TextFormField (TEdit with KeyboardType, Password, ErrorText and OnSubmit; with several lines, a TMemo
  that grows), Checkbox/Switch/…ListTile, Slider, Image.asset/network, ListTile, Divider, ExpansionTile
  (TExpander), SelectableText (selectable TLabel), progress indicators (without a value: a running bar). Equal
  spacer `SizedBox`es become `Gap`.
- **Wrappers** that are passed through and translated: SafeArea, Material, Tooltip (Hint), Opacity, Visibility
  (visible), InkWell/GestureDetector (OnClick), ClipRRect (corners), RefreshIndicator (OnRefresh). One of the app's
  own widgets with `children: [...]` becomes a container; a stateless widget from the same file called without
  arguments is put in place. State providers (Provider, Consumer…) are never passed through.
- **Code**: fields and methods of the State go to the unit; `initState` → `formCreate`, `dispose` →
  `formClose`; the code in `build()` before the `return` goes to `_prepareBuild()` (local variables become
  fields); texts that depend on the state go to `_updateTexts()`, called on open and wherever there was a
  `setState`; the widget's parameters become `late` fields; the TextField controllers become
  `editX.text`; `ScaffoldMessenger…showSnackBar(SnackBar(content: Text(x)))` becomes `showSnackBar(x)` and
  `Navigator.pop(context, v)` becomes `close(v)`. The `validator`s are gathered into a `_validate()` that fills
  in the `errorText` of each field.
- **States**: ternaries, `if`/`else` in the children, `Widget body; if (…) body = …` and early `return`s become
  a states panel; the visible branch is computed once (`final estadoDados = … ? 0 : … ? 1 : 2;`) and each
  branch has `Visible` in code. FutureBuilders and the app's "loaders" (`load:` + `builder:`) become
  `_fbLoad()` with `_fbData`, `_fbError` and `_fbLoading`; loading only starts when its branch becomes
  visible.
- **Lists and cards**: `for (final x in itens) Cartao(x)` and `...itens.map(...)` become a "Lista" panel
  filled in code; the file's private widgets and the methods that return a Widget become `_cardX(...)`
  functions that create the components. Lists are only rebuilt when the data changes.
- **Provider**: `context.watch<T>()` becomes a listened field (`addListener`); the app's `context` extensions
  (e.g. `context.contentLang`) are rewritten. The report says which services the app has to provide.
- **Types**: list items, loader data and the `build` variables keep the type of the original
  (also those that come from classes of the package, such as `c.sections` → `List<LeaderSection>`), and those
  types are imported. A variable that can be `null` becomes `dynamic` (in a field, `if (x == null)` no longer
  promotes it).
- **Names**: components are named after what they show: the text (`BtnGuardar`), the translation key
  (`l10n.studiesTitle` → `LabelStudiesTitle`), the controller (`EditEmail`), the icon (`IconLockOutline`);
  lists after the data (`ListaSections`), cards after the widget (`CartaoSeriesHeader`), the page after its role
  (`ScrollPagina`). They only get a number when there are two alike, so adding a component does not change the
  name of the others.
- **What does not convert** (LayoutBuilder, slivers, widgets with their own state) stays in a **TWidgetHost** with
  the original code. Of the file's private declarations, only the ones the form uses go to the unit; the
  report lists what was left out (it stays in the original file).

At the end you get the **report** `importacao_AAAAMMDD_HHMM.md` in the project folder, with the percentage
converted and the list of what to review. Files from outside `lib/` are copied to `lib/importado/`; a file from a
package the project depends on (e.g. the original app via `path:`) is imported as `package:`, without copies.

### Importing the same screen again

If the screen had already been imported (the unit says "convertido de *Classe*"), DartRAD asks:

- **Keep and compare** (the default on the command line): the form stays as it is, with the code you
  wrote for it; the new version goes to `reimportacao/` (`.dart.txt` and `.rform`) and the report says which
  components are new, which were removed, which were renamed and whether the unit changed.
- **Replace** (`--substituir`): the form becomes the new one; the previous one is kept in `importacao_anterior/`.
  Components that already existed keep the name they had.

## 3. After importing

1. Open the report and review the marked points.
2. Run (F9) and compare with the original app, screen by screen.
3. Replace the TWidgetHosts with components little by little, when it is worth it.
4. Run `flutter analyze` (Messages) and the tests you already had.

Tip: import into a **copy** of the project first and compare; only then into the real project.

## Route map

A Flutter project with **go_router** has a route table (`GoRoute`, `ShellRoute`): which screen each path
opens. DartRAD does not convert the router, which keeps running the app; it keeps the table in a **route
map**, `rotas.json`, next to the `.radproj`, with the path, the form and the parameters of each route. The
importer writes it from the GoRoutes; it can also be written by hand.

- An existing `rotas.json` is **not overwritten**: when you import again, the new map goes to
  `reimportacao/rotas.json`, to compare.
- In **adopted mode** `lib/main.dart` is not touched, so the map is not wired to main (`lib/rad/rotas.g.dart`
  is not generated); the window still shows it.

**Project ▸ Route map…** shows it: each path (`/books/:id`), the form it opens, the parameters and the name.
Clicking a route opens its form in the designer. Problems in the map (a form that no longer exists, a repeated
path) show above the list. In the app, the map is in `Application.routes` (see the Application reference).

## Limits

- Very dynamic screens (lists built with builders, animations, slivers) stay in a TWidgetHost: they work,
  but cannot be edited in the designer.
- State management (Provider, Riverpod, Bloc) stays in your code; the form calls it in the events.
