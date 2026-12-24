# The IDE

Keywords: window, interface, palette, component palette, Object Inspector, structure, tree, messages, menus, dark theme, panels, settings, options, Code Insight, LSP, language server, diagnostics, updates, check for updates.

## The windows

The title of the IDE window says which project is open, with a `*` after the name while there are unsaved
changes (`Shop* - DartRAD IDE`); it also shows in the Windows taskbar.

- **Component palette** (on the left): the components in pages, as in Delphi: **Standard** (text, buttons,
  text boxes, lists, panels), **Additional** (images, data lists, grids, tabs, dates), **Layout** (flowing
  containers and navigation) and **System** (non-visual: timer, sound, files, storage).
  To the right of the tabs there is a search box (**Ctrl+Alt+P**, as in Delphi): type part of the name
  ("but"), or of what the component is ("button", "grid", "tabs"), and the palette shows the matching
  components from every page. **Enter** puts the first one on the form, a click chooses another and
  **Esc** clears the search.
- **Structure** (tree): the components on the form and which one is inside which. In flowing containers, the
  order in the tree is the order on the screen.
- **Object Inspector**: **Properties** and **Events** tabs for whatever is selected. The footer explains the
  active property (type, default value and what it is for).
- **Designer** (in the center): the form as it will appear in the app. **Design** and **Code** tabs and, under
  View, **Generated code** (read-only).
- **Messages** (at the bottom): what Flutter writes when running and building, the errors, the result of imports.
- **Assistant** (on the right, Ctrl+Shift+A): LaLa (local) and Claude. See [Assistants](13-assistentes.md).

## Project files

Besides the forms, the IDE opens any text file in the project: `pubspec.yaml`, the classes in `lib/app/`,
the Android manifest, the `.arb` translation files. In the Classic style the tree is on the **Files** tab,
next to **Structure**; in Modern, click **Files** in the side bar.

- Double-click opens the file in a tab, after the form tabs; the × closes it (it asks if there are unsaved
  changes). **Ctrl+S** and **Save all** also save the open files.
- With many tabs, the mouse wheel scrolls the strip; when you switch tabs, the active one comes into view. The ⌄
  button at the end of the strip lists the open forms and files: pick one with the mouse, or with the arrow keys and Enter.
- Right-click in the tree for **New Dart file**, **New folder**, **Rename**, **Delete** (it goes to the
  Windows Recycle Bin) and **Show in Explorer**.
- What the IDE generates (`*.g.dart` and `lib/rad/`) opens read-only, with a band saying why. A form's
  unit (`lib/forms/form1.dart`) opens the form, on the Code tab; the `.rform` opens it on Design.
- If an open file changes outside the IDE, it reloads by itself; if you have unsaved changes, a band asks
  whether to keep yours or the disk's.
- After you save `pubspec.yaml`, Messages offer **Get packages**.
- **Search in project** (Ctrl+Shift+F, Project menu) searches every file for a text and puts the results
  in Messages: a click opens the file at that line.

## Code Insight

With **Code Insight** on, the IDE runs the Dart language server (`dart language-server`, from the SDK that
comes with Flutter) while the project is open:

- Dart errors and warnings are underlined with a wavy line in the editor (errors in red, warnings in amber);
- above **Messages**, the **Problems** line counts them and shows how much memory the server is using; a
  click opens the list, and a click on a problem opens the file at that line;
- **Rename** on a Dart file or a folder in the **Files** tree fixes the `import`s in the other files. In open
  tabs the fix is left unsaved, so you can see it; in other files it is saved straight away. The server only
  changes files inside the project folder.
- as you type, DartRAD's suggestions (components, events, colors) come first; the server's are added after
  them, with names from any package. Picking one that needs an `import` adds it to the unit's `import`
  section (never to generated code). If the server is slow, only DartRAD's remain;
- when you type `(` or `,` in a call, the signature shows below the cursor (Esc or `)` close it);
- **Ctrl+F12** (or **Ctrl+click** on a word) goes to the definition (**F12** on its own still toggles
  form and code): it opens the file with the cursor on the
  name. Code from the SDK or a package opens read-only, in a tab that is not part of the project and is never
  saved;
- **Shift+F12** finds the references: one line per place in Messages, and a click opens it;
- when the mouse rests half a second on a name, a box shows what it is (its signature and documentation).
  Moving the mouse or typing closes it.

Turn it on and off in **Tools ▸ Options ▸ Code Insight**. It comes on, except on computers with less than
8 GB of RAM, because the server takes **about 1 GB of memory** with a project open. When off, the IDE works
as it does without it: no process and no underlines. When you switch projects, the previous project's server
stops before the new one starts, and it also stops when you close the IDE. If the server crashes, the IDE
warns you and starts it again; if it crashes a second time, Code Insight stays off until you turn it back on
in the options.

### Projects from elsewhere: trust

A project that was not created in this IDE (opened from a folder, a zip, someone else's repository) opens
with **Git**, **Code Insight** and the **debugger** off. A project's settings can ask to run programs: those
of the git repository and the Dart analyzer plugins. The status bar says "project from elsewhere" and
**Git ▸ I trust this project…** turns everything on at once. The choice is kept in your settings, never in
the project. Projects you create here are trusted from the start.

**Run (F9), Build and Get packages (pub get) run the project's code without asking for trust, on purpose**:
you press the button, and running the app is what you ask for. Only run a project from elsewhere if you
trust whoever gave it to you.

## Menus

| Menu | What it has |
|---|---|
| File | New project, **New project from template**, Sample project, Component gallery, Open project, **Open existing Flutter project**, **Import Flutter screens**, Reopen, New form, **New form from description**, Save all, Close project |
| Edit | Undo, Redo, Cut, Copy, Paste, Delete, Select all, Align, Bring to front, Send to back |
| View | Toggle form/code, Generated code, Clear messages, Show the assistant, Theme (Light, Dark, Follow Windows) |
| Project | Project options (title, theme, font, startup, style), Make main form, Get packages (pub get), Open project folder |
| Run | Run (F9), Hot reload (Ctrl+R), Stop (Ctrl+F2), Build for Windows (Ctrl+F9), Android (.apk) and the Web |
| Tools | Set up the environment, Options, Assistant (LaLa, Claude, libraries, agents, local API), Flutter doctor |
| Help | Manual (F1), Component reference, Frequently asked questions, Keyboard shortcuts, What's new, Ask the assistant, Licenses, About |

## The Object Inspector from the keyboard

As in Delphi: **F11** moves the focus to the inspector. **↑ ↓** change property (also in the middle of an edit,
saving it), PgUp/PgDn/Home/End jump, **→ ←** open and close groups (Font, Anchors). **Enter** toggles
True/False, cycles through the values of Align/Style…, opens the list or color editor and, on events, creates
the handler. **Starting to type** replaces the value; **Esc** restores it. The active row is remembered when
you switch component.

Special editors: lists (`Items`, `Lines`) open a text editor with one line per item; colors open the palette
with the theme colors and `#RRGGBB`; icons (`Icon`) open the list of Material icons with search; icon lists
(`Icons`) open an editor with one icon per item, chosen from that same list; properties that point to another
component (`DataSource`, `DataSet`, `Client`…) show only the ones that fit, with their type; images
(`Picture`) copy the file into the project's `assets/`.

## Theme and layout

View ▸ Theme ▸ Light, Dark or **Follow Windows** (the moon/sun button in the top right corner toggles it). The
theme, the panel sizes and whether the assistant is showing are saved in `%APPDATA%\DartRAD\settings.json`.

## Updates

Tools ▸ **Options** ▸ **Updates**: the **Check for updates automatically when the IDE opens** box comes ticked, and
it also appears on first use, below the style choice. Ticked, the IDE asks the VBC SoftSuite site, when it opens
(at most once a day), whether there is a new version. **Check now** asks the same question right away (the same as Help ▸ Check for
updates…). Checking only says whether there is a new version: nothing is downloaded or installed unless you accept
the notice, and the setup is checked against the signed manifest before it runs.

## IDE language

Tools ▸ **Options** ▸ **IDE language**: Same as Windows (the default), Português or English. The IDE rebuilds
itself right away in the chosen language: menus, panels, dialogs, messages, the inspector footer and the palette
hints. Help (the manual and the component reference) opens in the same language.

For contributors: the IDE text is written in Portuguese inside `tr('...')` (with values,
`trf('{0} componentes', [n])`), and each language is a Portuguese → translation map in `lib/l10n/`
(`ide_en.dart`). The `test/l10n_test.dart` test fails if any translation is missing.

## Projects that were not created on this PC

Run, Build, Run the tests, Debug and Preview with design data run code that came inside the project. In a
project created by the IDE, the IDE trusts it at once. In a project from outside (a zip, a clone, an imported
project you declined), the IDE first shows a notice with the free Dart of the forms («Dart code» actions,
expressions, hand-written widgets) and only runs after you press «Run anyway». The trust is kept outside the
project and holds while none of the files it covers changes: the forms, the `.radproj`, `dartrad_design`, the
`pubspec` files, the `hook` folder and everything that runs in windows and android (except the generated and
the data, like images and fonts), and the same in the folders of the `path:` dependencies. If any changes
outside the IDE (a `git pull`, another editor), the notice comes back. What the IDE saves, the pub get it runs
and what you edit in the tabs do not ask again.

**Known limits.** Even with the trust given, on every Run, Build and Test the IDE checks that `.dart_tool/package_config.json` only points to the pub cache, the Flutter SDK, the project and the `path:` dependencies, and that `build` is what the IDE left at the end of the last build; if not, it asks again. When importing, the code of the original app stays in the `.dart` files of the units, which the trust does not check (the notice says so). The trust does not cover the `.dart` files in `lib` and `test` (the notice says how many
there are) nor the content of a pub.dev dependency (`hosted:`). A `git:` dependency with no pinned commit in
`pubspec.lock` is not saved: you are asked every time. The notice lists the outside dependencies. If the
project brings a `.dart_tool`, a `build` or the build folders of windows and android from outside, the button becomes «Delete .dart_tool and build and
run» (when importing, «Yes, delete .dart_tool and build»): the IDE deletes them and runs a pub get first. If the notice cannot show everything (over 500 things, a
cut text, a form that cannot be read), it does not ask for trust. The «I trust this project» of the Git menu is
a different thing (it turns on Git, Code Insight and the debugger; the analyzer can load the plugins of
`analysis_options.yaml`).

## Command line


`dartrad_studio.exe path\Project.radproj` opens a project. Useful options: `--open X.radproj`,
`--select Button1`, `--view code`, `--theme dark|light|system`, `--lang pt|en`, `--help [page]`, `--screenshot f.png` (saves a screenshot and exits,
useful for documentation; no disk paths on screen), `--message "text"` (with `--screenshot`, the only line in
Messages), `--style classic|modern`, `--first-run` (shows the style choice) and `--ask "text"` (sends a question to the assistant at startup).
