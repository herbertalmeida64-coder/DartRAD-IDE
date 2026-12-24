# Code and events

Keywords: code, event, event handler, OnClick, procedure, sender, Dart, async, await, Code Insight, autocomplete, code completion, Ctrl+Space, unit, import, uses, formCreate, properties in code, flowchart, visual logic, actions, no code, Action Flow.

## Where the code lives

Each form has three files in `lib/forms/`:

- `form1.rform`: the design (JSON). You change it in the designer.
- `form1.g.dart`: the `TForm1Base` class, **generated** (creates the components, wires up the events). Do not
  edit it: it is rebuilt every time you save. You can see it in View ▸ Generated code.
- `form1.dart`: **your code**, `class TForm1 extends TForm1Base { ... }`. This is where you write the event
  handlers and your own fields and methods.

## Creating an event handler

- Double-clicking a component in the designer creates its main event (OnClick on a button, OnChange on a text
  box…).
- In the inspector, **Events** tab: double-click (or Enter) on an event creates it; you can also type the name
  of a handler that already exists to share it between components.
- The name is the component's name plus the event's name without the `On`: `button1Click`, `edit1Change`,
  `formCreate`.

```dart
class TForm1 extends TForm1Base {
  void button1Click(TComponent sender) {
    label1.caption = 'Hello, ${edit1.text}!';   // changes and repaints by itself
    listBox1.items.add(timeToStr(now()));
    if (checkBox1.checked) showMessage('Done');
  }
}
```

`sender` is the component that triggered the event (useful when several share the same handler:
`(sender as TButton).caption`).

## Logic as a flowchart (without writing code)

An event can be drawn as a **flowchart** instead of code. In the inspector, Events tab,
press the flowchart icon next to the event (or, on an event that is already a flowchart, double-click).

- **On the left**, the action palette. Click an action to put it at the end, after the selected one or, after
  you click the **+** of a branch, inside that branch (the palette always says where it will go).
- **In the center**, the flowchart, from top to bottom. Actions with branches (**Condition (If…)**, **Ask
  (Yes/No)**, **REST request** with OK/Error) show the two paths side by side.
- **On the right**, the properties of the selected action, plus the move up, move down, duplicate and delete
  buttons.
- **Below**, the Dart code that will be generated, which updates on every change (and says whether there is a
  syntax error). The divider above it can be dragged to give it more or less height.

With the focus on the flowchart (a click on an action or on the background): **↑/↓** select the previous or
the next action, **Alt+↑/↓** move it, **Ctrl+D** duplicates, **Del** deletes and **Esc** clears the selection.

An action that is missing something (the component, the form, the procedure name…) gets a
warning triangle on its card, and the footer says how many are left to complete. It is worth a look: the
generator leaves a `// TO BE COMPLETED` comment in its place (in the IDE's language) and, if it has branches, the
actions in the branches are also written as comments (they do not run, but they are not lost) until the
action is complete.

Leaving with changes (Cancel, Esc or a click outside) asks for confirmation before throwing them away.

| Action | What it does |
|---|---|
| Show message, Bottom notice | `showMessage`, `showSnackBar` |
| Ask (Yes/No) | `confirmDlg`, with a branch for each answer |
| Change property | e.g. LabelEstado.Caption = "Saving…", Visible = False |
| Validate field | required, email or number: sets the ErrorText and stops; if it is right, clears it |
| Condition (If…) | compares a value (`editIdade.text`, `checkAceito.checked`) or a condition in Dart |
| Wait, Stop here | a pause in milliseconds; `return` |
| Open form | show, modal (waits until it closes) or replace this one; the import is added automatically |
| Close this form | `close()` |
| Data | first, next, insert, post, delete, refresh… on a TMemTable or TSupabaseTable |
| REST request | `execute()` of a TRESTRequest, with the OK and Error branches (`lastError`) |
| Call procedure | calls a procedure of yours in the unit (the skeleton appears automatically) |
| Dart code | a few lines of Dart, for whatever has no action |

Texts accept `{expression}`: "Hello, {editNome.text}". With **Expression**, the value is Dart (e.g.
`!checkAceito.checked`). The `{}` button on the fields inserts `component.property`.

The flowchart is stored in the design (`.rform`) and the procedure is **generated** in the `.g.dart`, like the
rest of the design: it does not appear in your unit. If you rename a component, the flowchart follows (inside
expressions too); if you delete it, the action is marked as a comment in the generated code.
**Turn into code** converts the flowchart into a normal procedure in the unit, so you can carry on by hand.
If the unit already has a procedure with the same name, the flowchart's one gets "Fluxo" at the end.

## Properties in code

The name in code is the one in the inspector with a lowercase first letter: `Caption` → `caption`,
`Font.Size` → `fontSize`, `Font.Color` → `fontColor`, `TextHint` → `textHint`. Components are named like
their `Name` with a lowercase first letter: `Button1` → `button1`, `EditEmail` → `editEmail`. Changing a
property repaints the component on the spot (there is no `Invalidate` or `setState`).

Enumerated values are written with their type: `label1.align = TAlign.alClient;`, `edit1.keyboardType =
TKeyboardType.ktEmail;`. Colors: `clRed`, `clPrimary` or `Color(0xFF6C217E)` (see [Colors](referencia/cores.md)).

## Asynchronous events (async/await)

When the event waits for something (the internet, a database, a dialog), declare it `Future<void> ... async`:

```dart
Future<void> btnCarregarClick(TComponent sender) async {
  progressBar1.style = TProgressStyle.pbMarquee;
  progressBar1.visible = true;
  try {
    final avisos = await servico.buscarAvisos();
    listView1.items = [for (final a in avisos) TListItem(title: a.titulo, subtitle: a.data)];
  } catch (e) {
    await showMessage('Could not load: $e');
  } finally {
    progressBar1.visible = false;
  }
}
```

After an `await`, if the form may have closed in the meantime, check `if (!mounted) return;`.

## The form: OnCreate, OnShow, OnClose, OnCloseQuery

- **OnCreate** (`formCreate`): once, when the form is created. Good for initial values and for loading
  data.
- **OnShow** (`formShow`): every time it appears (also when you come back to it in a TFormHost).
- **OnCloseQuery** (`formCloseQuery`): before closing; `canClose = false` prevents it (the phone's Back too).
- **OnClose** (`formClose`): when it closes. Good for releasing resources.
- **OnLocaleChange**: when the application's language changes.

## Ready-made routines

`showMessage`, `showSnackBar`, `confirmDlg`, `messageDlg`, `inputBox`, `intToStr`, `strToIntDef`,
`floatToStr`, `strToFloatDef`, `now`, `dateToStr`, `timeToStr`. See [Global routines](referencia/rotinas.md).

## Code Insight

In the editor, typing `button1.` brings up the list of properties, methods and events; keep typing to
filter, arrow keys to choose, Enter or Tab to insert, Esc to close. It works in chains
(`listBox1.items.`), with `sender.` and `Application.`. **Ctrl+Space** lists the form's components, the
routines and the colors.

## Using other forms and files (the `uses`)

Like Delphi's `uses`: on save, if a form's code uses `TForm2`, DartRAD adds
`import 'form2.dart';` by itself. For everything else (your services, pub.dev packages), write the `import` at
the top of the unit, as in any Dart file:

```dart
import 'package:http/http.dart' as http;   // and add "http" to pubspec.yaml
import '../app/servicos.dart';
```

After changing `pubspec.yaml`, use Project ▸ **Get packages (pub get)**.

## Shared code

Put the classes that are not screens (models, services, database access) in `lib/app/` or in another folder of
yours inside `lib/`. DartRAD does not touch them.
