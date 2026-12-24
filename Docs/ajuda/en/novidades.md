# What's new

Keywords: what's new, news, versions, changelog, what changed, history, release notes.

## 1.4.1 (December 2026)

- **Top margin of TItemList:** if you set `PaddingTop` on a TItemList, the list now shows that space above the first item, even with Flutter-faithful sizing turned off.
- **Palette components at Flutter's height:** in a new project, TEdit, TComboBox, TCheckBox, TRadioButton, TSwitch, TTrackBar and TNavigationBar dropped from the palette get Flutter's height. This applies to projects with the Material style and **Flutter-faithful sizing**; new projects already have both. A component with a saved height stays as it was.
- **Title bar at Flutter's height:** with the Material style, Flutter-faithful sizing on and no `TitleBarHeight`, the compact Material bar goes from 44 to 56 px. Without the setting, it stays at 44.
- **Converting Flutter projects: app themes are kept:** when the home screen becomes components, the app theme (light and dark), the title and the MaterialApp actions stay as they were.
- **Converting Flutter projects: Redux screens:** screens with StoreConnector, including those that build their model with `fromStore`, become components in simple cases, and the missing StoreProvider is pointed out per project.
- **Converting Flutter projects: editable gaps:** fixed gaps between items in a Row, a Column and a LayoutBuilder become components you can change in the designer; the body Align and fractional widths are kept.
- **Converting Flutter projects: changing icon in lists:** an icon that depends on a condition in a list becomes an editable component, without losing the tap or the theme.
- **Converting Flutter projects: fix:** an app method called `SizedBox` is no longer mistaken for the widget.
- **Flutter doctor summary:** Tools ▸ Flutter doctor shows a translated summary of what is fine and what is missing, and the full output is still there. It only says everything is fine when doctor finishes without problems.
- **Many forms open:** with many tabs, the tab strip scrolls with the mouse wheel and keeps the active tab in view.
- **Narrow window in modern mode:** with little room in the middle, the view bar shows only the icons and its tooltip gets shorter instead of spilling out of the window.
- **Automatic dialogs that fit:** the dialog the IDE builds to edit a record now accounts for the real height of the fields and for each field's help.
- **Check for updates without an error:** Help ▸ Check for updates says you have the latest version when the site does not have a new one yet, instead of showing an error.
- **Simpler LaLa setup:** when you set up LaLa for DartRAD IDE, the 3D geometry library (manifold3d), which the IDE does not use, is no longer installed.

## 1.4.0 (December 2026)

- **LaLa straight to Ollama:** the assistant panel and New form from description talk directly to Ollama on this PC (`127.0.0.1:11434`), without the LaLa bridge or the "Start LaLa" button. The panel shows the Ollama status and models.
- **The full LaLa is separate:** LaLa in the IDE keeps the chat in the panel, the libraries and the forms, and setup no longer installs the LaLa window or bridge. An update does not delete the ones you already have. The full LaLa, with voice, installs separately: see the [LaLa page](https://lala.vbcsoftsuite.com/), also in Tools ▸ Assistant… ▸ LaLa. A bridge address you had saved no longer counts.
- **Asking LaLa for a form in the panel:** "Create a form from this description" appears, which opens New form from description with the text already filled in. With LaLa, the panel suggestions no longer ask for forms.
- **TSegmentedButton with the iOS style:** `Style` = `ssCupertino` (the iOS segmented control) or `ssCupertinoSliding` (with the sliding thumb).
- **TScrollHeader with a flexible background:** an image (`BackgroundPicture`) or one or two colors (`FlexibleColor`, `FlexibleColor2`), and `CollapseMode` sets how the background moves as it collapses.
- **Flutter project import: more screens open:** tables, trees and grids that fill the page, pages that choose between several screens, and tabs without pages of their own now open after the import.
- **Flutter project import: area below the title bar:** what the app shows below the title, besides tabs, now comes into the form when it has a fixed height. Before, it was lost without a warning.
- **Flutter project import: colors that change:** a text or icon color that depends on a condition (for example, the selected tab) keeps changing in the imported app.
- **Flutter project import: switches and check boxes:** the designer shows them on or off as the app starts, and a simple iOS switch becomes a TSwitch with the iOS style.
- **Flutter project import: collapsing headers:** a background with an image that covers it or a solid color goes to TScrollHeader, along with how it moves when it collapses.
- **Flutter project import: more stateful screens as components:** screens with BlocBuilder, Consumer, Selector or StoreConnector that calculate values after an "if … return" also become components, in simple cases.
- **Flutter project import: lists that load data:** when each row of a list loads its own data, each row shows its own.
- **Flutter project import: BlocConsumer:** screens with BlocConsumer become components, in simple cases, and the action that runs when the state changes comes along. If that action opens pages, dialogs or messages, that part of the screen keeps its original code.
- **Flutter project import: a chip alone on a page:** it stays at the top, at its own size, as in Flutter.
- **Flutter project import: fix:** the code of a switch or check box that stores its value in a field's `.value` now compiles.
- **Copy without names:** when you copy the Messages, the text leaves out the account name and full paths. It is on by default and you turn it off with the button in the panel.
- **More messages in English:** with the IDE in English, errors about projects, Git, the debugger, updates, routes and the app icon now also show in English.
- **"The Flutter SDK is missing" box:** the link to the install page opens with one click and the **Choose flutter.bat…** button saves the path of the Flutter you already have.
- **Web with Chrome or Edge:** the FAQ and Getting started say that for the Web you only need Chrome or, if Chrome is not installed, Edge.
- **C++ tools:** setup no longer waits for Microsoft's installer: it starts it in its own window (where you accept Microsoft's terms) and finishes. To see whether they are installed yet, run Tools ▸ Flutter doctor.
- **Uninstalling and the LaLa folder:** uninstalling DartRAD IDE no longer deletes a LaLa folder that it did not install. Up to and including 1.3.0, it always deleted the whole folder: if you still have one of those versions, copy the folder before you uninstall. The libraries that DartRAD IDE installs (`acervo\dartrad` and `acervo\flutter-dart`) are replaced and removed as a whole, when updating and when uninstalling: do not keep files of yours in there. The details are in the Frequently asked questions.
- **Old copy of version 0.4:** setup no longer uninstalls it; at the end it tells you which folder it is in, so you can delete it by hand.

## 1.3.0 (December 2026)

- **12 new components on the palette:** **TPaintBox** (free drawing area with `OnPaint`), **TRating** (star rating), **TCheckGroup** (group of check boxes), **TStepper** (step-by-step wizard), **TSplitter** (adjustable divider between panels), **TToolBar** (scrolling toolbar), **TStatusBar** (status bar with text or panels), **TActionList** (list of form actions and shortcuts), **TMaskEdit** (text field with an input mask), **TCalendar** (monthly calendar), **THeaderControl** (header with resizable sections) and **TPageScroller** (strip of controls with scroll arrows).
- **TNavigationRail:** side navigation strip with icons, labels and a selection indicator (destinations are `TNavItem`s).
- **TListSection and TListTile with the iOS look:** with `Style` = `lsCupertino`, the section and its rows look like an iOS list (rows with a check box, switch or radio keep the Material look).
- **Flutter-faithful sizing (Material 3 and iOS):** in Project ▸ **Project options**, **Flutter-faithful sizing (Material 3 and iOS)** makes automatic dimensions follow Flutter: in Material, tabs, drop-down lists, floating action buttons, progress indicators and dividers; in iOS, the text style of pages. New and converted projects start with this option selected. Existing projects keep their original layout until you turn it on. Explicit dimensions stay unchanged.
- **Local Ollama (the "Other" provider):** the IDE warns you, before generating, when the request plus the answer do not fit in the server context (the tip is to raise `num_ctx`).
- **Shorter form requests:** the component catalog sent to the local model is smaller, without losing information.
- **The assistant asks for your "yes" before writing code**, with any provider, and shows all of the code.
- **TSwitch with the iOS style** (`Style` = `swCupertino`) and **iOS navigation bar with a large title** (`IosLargeTitle`, 96 px).
- **TButton in the iOS styles** breaks its text over several lines, with Flutter-faithful sizing turned on.
- **LaLa libraries in the IDE profile:** the two libraries (DartRAD and Flutter/Dart) live in `%LOCALAPPDATA%\DartRAD\lala`, apart from the full LaLa's `~\.openjarvis`. Setup registers them and leaves a log in `%LOCALAPPDATA%\DartRAD\setup-biblioteca.log`.
- **Flutter project import: more faithful, with more native components:** text line height, floating action buttons, circular progress indicator, SwitchListTile, popup menus, navigation drawer, NavigationRail, initial tab, centred SegmentedButton, footer buttons, iOS lists, form sections, buttons and page backgrounds; imported projects now come with "Flutter-faithful sizing" turned on. A form with a single top-level container without Align fills the screen.

## 1.2.3 (December 2026)

- **Installation folder:** new installations go to `C:\VBC SoftSuite\DartRAD IDE`. If you already have the IDE, it stays in its usual folder (`C:\VBC SoftSuite\DartRAD Studio`), with the Flutter, Git and LaLa already there.
- **Setup license:** the licensor is shown as VBC SoftSuite (editorial revision, no change in rights or obligations).
- **Setup image:** the side image of the setup wizard says "DartRAD IDE".
- **Start LaLa:** the assistant panel button now opens the LaLa bridge even when the folder name has spaces (such as `C:\VBC SoftSuite\LaLa`).
- **LaLa with reasoning:** when the model writes its reasoning before the answer, the IDE keeps only the answer and uses the last complete form in it.
- **Assistant errors:** the assistant's "Error: …" line no longer shows the API key (it is masked).
- **First use in English:** the sample project, the gallery, the File ▸ New templates and the IDE's messages about LaLa and the providers appear in the IDE's language.
- **Uninstall:** the LaLa shortcut on the desktop is removed together with LaLa when it points to LaLa's folder.

## 1.2.2 (December 2026)

- **Run on the Web:** the IDE asks Flutter which browsers it can use: Chrome, or Microsoft Edge when Chrome is not installed. If none is ready (for example, Edge has never been opened), the IDE serves the app and opens the address in whatever browser is available.
- **When the app ends with an error**, Messages now say why, instead of only the exit code.

## 1.2.1 (December 2026)

- **LaLa with local Ollama:** form requests now turn off "thinking" on models that support it, so the answer arrives faster and without reasoning text mixed in. If the Ollama server does not accept that option, LaLa retries the request without it.

In Tools ▸ **Set up the environment…**, DartRAD IDE shows what the computer already has to build apps (Flutter, Git, Visual Studio with C++, Android SDK, JDK and a browser) and what is missing, in Portuguese or English. It only looks at the system: it installs and changes nothing.

On start-up (and when you return to the window), DartRAD IDE shows a line under the menu when the Visual Studio C++ tools are missing or incomplete, with a link to Tools ▸ **Set up the environment…**, and tells you once when they are ready. It only looks at your computer: it installs nothing.

## 1.2.0 (December 2026)

- **Project ▸ Add file to app**: copies a file (audio, data or document) into the project folder and adds it to the
  app's list; the IDE shows the final name before copying and never overwrites another file. On save, the list goes
  into its own section of `pubspec.yaml`, without touching images or what you wrote by hand. In the app,
  `TAssets.text(...)` and `TAssets.bytes(...)` read those files.
- **TChart: custom tooltips** (`TooltipFormat`): write the tooltip text with `{serie}`, `{x}`, `{valor}` and, on
  stacked bars, `{total}`. The inspector flags a marker that does not exist.
- **TChart: currency and regional numbers**: the tooltip can show the value as currency, in the format of the app's
  language.
- **TChart: fixed Y axis width** (`YAxisWidth`): several charts side by side keep their grids aligned.
- **Badges on icons**: `TIcon` and `TIconButton` get a badge (`Badge`) with a number or a dot, as in Material 3;
  above 999 it shows `999+`.
- **TDrawer on the end side**: the drawer can open on the right, and a form can have both.
- **TScrollHeader: title in the flexible space**: the `Caption` shrinks with the header as you scroll, as in
  `FlexibleSpaceBar`.
- **TFlowPanel: space at the ends** (`fjSpaceAround` and `fjSpaceEvenly`).
- **Theme colors**: every Material 3 color scheme role is available, and a theme color can be translucent.
- **Importer: more charts and icons converted**: tooltips, currency and the Y axis width of `fl_chart` charts carry
  over to `TChart` (CountAndTicket now converts), and a `Badge` around an icon, on an icon button or on a navigation
  bar destination becomes the component's badge.
- **Importer: bars and drawers**: `endDrawer`, the `FlexibleSpaceBar` title, a `SliverAppBar` with actions, the
  drawer button inside a `Builder` and a `BottomAppBar` with the floating button notch open with DartRAD IDE
  components.
- **Importer: no made-up tab names**: the tabs of a `DefaultTabController` keep the original's icon and text and no
  longer show up as "Tab 1", "Tab 2".
- **Importer: Dart 3.10 code**: dot shorthands (`.center`, `.all(8)`, `.only(...)`) read like the long form.
- **Importer: closer to the original layout**: a `Container`'s margin and size, `spaceAround` and `spaceEvenly` in
  rows and columns, fixed colors (`Colors.transparent`, Cupertino colors and the app's color constants), a seed color
  theme and the `CupertinoApp` theme carry over to the form. A text style only known at run time and a button icon
  that changes with state go into the form's code.
- **Importer: a child keeps its state**: when the parent screen passes it new arguments, the child updates without
  losing what it had.
- **Importer: safer copied code**: text from the original that goes into the generated code is checked first; a piece
  that cannot be copied safely is left out, with a note.
- **Official Flutter samples**: the fidelity of screens imported from the `material_ui` sample went from 75% to 81.5%
  (339 of 416 measured screens).
- **LaLa**: in new form from description, a reserved or repeated component name is fixed before the form is created;
  the LaLa library script runs in its own temporary folder.

### Known limits

- In the `cupertino_ui` sample, 22 of 100 screens match the original, the same as in 1.1; the Cupertino page
  background still fails on 70 screens.
- In `material_ui`, 154 screens cannot be measured yet, and the 85% goal is left for later.
- The `vector_graphics` sample uses `package:http` and is not run during measurement.
- The height of a converted `SegmentedButton` has only been checked in the layout, not on screen.

## 1.1.0 (December 2026)

- **Project ▸ Theme: own font for titles and bar colors**: the project theme gets a font family just for titles
  (for example Fraunces for titles and Geist for body text) and the color of the top bar and the navigation bar,
  picked from the scheme roles. A font the project has not registered falls back to the body font, with a warning. A
  project without these fields stays the same. See [Theme, languages and startup](09-tema-linguas-arranque.md).
- **Tabs with icon and text**: on a tab with both, the 24 px icon sits above the text, as in Material 3
  (`TabIconPosition = tipTop`). Text-only and icon-only tabs do not change.
- **Live texts**: when a form changes an object or a list it passes to another one from the inside and calls
  `setState`, the other one updates its texts without being rebuilt; what was typed in a field stays.
- **TChart: stacked bars** (`Stacked`): bar series stack by sign (positive values up, negative values down) and the
  legend shows what each bar is made of.
- **TChart: gaps** (`EmptyAsGap`): with the property on, an empty field in `Values` is a gap, not a zero. Lines and
  areas break there and a missing bar has no segment or tooltip. A written `0` is still a value.
- **Importer: fl_chart charts become TChart**: an `fl_chart` bar or line chart with its data written in the code opens
  as a `TChart`, with its titles and tooltips. The Profit, RevenueByArea and YearComparison charts convert to
  `TChart`.
- **Importer: screens that fit the window**: a `FittedBox` at the root of a screen opens with the original's fit, and
  the color scheme the form receives gives the screen its background. The color scheme preview from `material_3_demo`
  (FormSchemePreview) now imports (58 of 60).
- **Importer: a `MaterialApp` with `home: Scaffold(...)`** opens as a form and keeps its theme.
- **Official Flutter samples**: the tests of four of the seven official samples run safely, in a separate copy with pinned versions and SHA-256
  sums (163 green: cupertino_ui 132, go_router 17, two_dimensional_scrollables 12, google_fonts 2). No other project
  gets on that list.
- **Licenses page**: `showLicenses()` opens Flutter's licenses page with the app's name, and the DartRAD runtime
  license appears there once. Use it for your app's About screen.
- **Android backup is off in new projects**: when you create a project, the IDE writes `android:allowBackup="false"`
  in `AndroidManifest.xml`. A project that already exists does not change, and a value you wrote is never touched. See
  [Run and build](12-executar-e-compilar.md#android).
- **LaLa uses qwen3:4b by default**: in a new IDE, or one where you never picked a model, LaLa uses `qwen3:4b`. A
  model you picked stays. The IDE does not download models; if the model is not installed, it tells you in one
  sentence and suggests installing it or picking another one in Options.
- **New form from description: event skeletons only**: the model says which events the form needs (a button's
  `OnClick`, for example) and the IDE creates empty handlers; you write the body.
- **Flutter missing warning**: when it opens, if the IDE cannot find Flutter, it shows a box with
  **Open flutter.dev** and **Choose flutter.bat…**. Without Flutter, projects still open and can be edited. See
  [Run and build](12-executar-e-compilar.md).
- **The flutter.bat path is checked**: the IDE only saves a `flutter.bat` with a drive letter that exists; a
  relative path, a network path (`\\server\…`) or another file is rejected with a warning in Messages.
- **Fixed: the Structure panel showed each component twice, side by side.**

### Known limits

- The fidelity of the screens imported from the `material_ui_example` sample is not measured yet (importer coverage
  of that sample went from 42.2 % to 50.0 %).
- Two sample screens still do not pass the importer: `FormSegmentedButtons` and `FormButtonAnchorExample` (row height
  and background).
- `CountAndTicket` is imported as an app widget (host), not as DartRAD components; so are the `ServiceMix` and
  `NewVsReturning` charts.

## 1.0.4 (December 2026)

- **The release APK has network access**: when saving, the IDE adds the `INTERNET` permission to the projects'
  `AndroidManifest.xml`; if you had it commented out, it comes back. To remove it, write
  `<uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>`. See
  [Run and build](12-executar-e-compilar.md#android).
- **Assistant keys are encrypted without PowerShell**: the IDE itself encrypts and reads the keys you save for the
  assistant, with no helper process.
- **A reserve key for updates**: the IDE accepts an update notice signed with a second key, so the notices keep
  working if the first key has to be replaced.
- **Safer provider keys**: the IDE refuses a key with line breaks and hides it better in the logs.
- **No paths from the development computer in the program**: it stopped bringing the development work folders and the account name of
  the machine where it was built; only the name of a neutral build folder (`C:\build\dartrad`) remains.
- **The assistant answers in the IDE language**, LaLa and Claude, unless you ask for another one.
- **Project theme**: in **Project ▸ Theme** you choose the colors of each role for Light and for Dark, the corner radii
  and the density, with a preview. The IDE warns when the text and the background do not have enough contrast. The
  designer always draws in light.
- **Lists and grids bound to fields**: with `TItemList` and `TItemGrid` you draw one item and it repeats for each
  record of the table (in memory or from Supabase). Write `{name}` in a text and the field goes there.
- **Files to Supabase**: the new `TSupabaseStorage` component sends files to a Supabase storage bucket.
- **A Markdown editor**: `TRichEdit` edits text in Markdown, with a formatting bar and a preview.
- **A block editor**: `TBlocksEditor` edits content in blocks (paragraph, heading, quote, list, image), each with an
  ID that does not change.
- **Editable rows**: `TEditableRows` shows the rows of a dataset for editing, lets you validate each row before saving
  (in `OnValidateRow`) and saves only the fields that changed.
- **A field for secrets**: `TSecretEdit` takes a secret write-only: it shows whether it is set, never the value.
- **Supabase tables in pages**: `TSupabaseTable` fetches the records page by page (`nextPage`, `prevPage`,
  `firstPage`) instead of the whole table at once.
- **New form from a description**: the request to the model says which properties each kind of component has, and
  the IDE warns about a property the component does not have. If the answer has errors, the IDE asks for a fix, once;
  if it is still wrong, it shows it as a draft for you to review before the form is created.
- **LaLa panel**: the open form and its code only go with the request when the question is about it or a component is
  selected. A general question gets a general answer.
- **About window**: it shows the version and the date of the sources of the LaLa libraries that the setup installed.
  Without those libraries, that line does not appear.
- **Fixed in the importer**: when a screen and an imported widget bring two things with the same name, the generated
  unit no longer fails to compile. Imported labels with no height take the height of their text, and an imported
  ListTile with `dense` gets the smaller text, as in Flutter.

## 1.0.3 (December 2026)

- **Chart tooltips and per-bar colors**: on TChart, `ShowTooltips` shows the label and value on tap,
  `OnPointClick` says which series and point were tapped, and `PointColors` colors each bar or slice. TChart's `OnClick` now
  runs too: it was in the inspector but was never called.
- **An external agent only writes code after your «yes»**: when an agent through the local API or MCP wants to change
  the project's code, the IDE shows all of the code, with the number of lines and who asked, and only changes it if
  you press **Change**.
- **The LaLa library is treated as data**: the documentation excerpts that go to the model are marked as third-party
  text, without the invisible characters that could hide instructions.
- **The project path goes without the account name**: what the IDE sends to Claude and to compatible providers (the
  project summary and the Messages) shows the profile folder as `C:\Users\utilizador`.
- **More text in English**: the kinds in the Code Insight list (class, method, property…) and the warnings of
  «New form from description» follow the IDE language.
- **LaLa no longer suggests editing the generated base class**: the assistant knows that `TForm1Base` (in the
  `.g.dart`) is not edited and that code goes in the form's class, and it knows the real properties of the
  components of the open form.

## 1.0.2 (December 2026)

- **Check for updates when the IDE opens** (at most once a day): on by default, chosen on first use and in Tools ▸ Options ▸ Updates,
  which also has the **Check now** button. Nothing is downloaded or installed unless you accept the notice.

## 1.0.1 (December 2026)

- **New name: DartRAD IDE** (formerly DartRAD Studio), the visual IDE for Flutter apps. The install folder,
  projects, settings and shortcuts of those who update stay where they were.
- **TSwitch with a caption**: tapping the caption also toggles the switch.
- **Theme in OnCreate**: `Application.themeMode` (or `Application.locale`) changed in OnCreate takes effect
  right after the first frame.
- **Safe saving**: the IDE writes each file to a temporary file next to it and only then swaps it for the
  original; a failure midway (full disk, file open in another program) leaves the file as it was and
  says why. A file that is a symbolic link is saved into its target. A file with several **hard links**
  no longer shares its content with the other names once saved.

- **Code Insight through the Dart language server** (Tools ▸ Options ▸ Code Insight; see The IDE):
  - errors and warnings underlined in the editor and the **Problems** line above Messages, with the
    server's memory;
  - renaming a file or a folder in the tree fixes the `import`s in other files;
  - completion with names from any package (DartRAD's suggestions always come first), with the `import`
    added to the import section;
  - the call signature when you type `(` or `,`;
  - **Ctrl+F12** or Ctrl+click goes to the definition; SDK and package code opens read-only;
  - **Shift+F12** finds the references;
  - resting the mouse on a name shows what it is.

  It comes on, except with less than 8 GB of RAM; the server takes about 1 GB with a project open.

- **Layers (TLayerPanel)**, on the Layout page: children on top of one another, like Flutter's Stack, with
  LayerLeft…LayerAlign on each layer; the order is shown and changed in the Structure (see The designer).
- **Background picture for panels**: BackgroundPicture and BackgroundFit on TPanel, TFlowPanel and
  TLayerPanel, under the children and inside the corners.
- **Windows Developer Mode**: a project with plugins (TOpenDialog, TAudioPlayer, TAudioRecorder, TMapView)
  only builds with it on; the IDE warns you before running, debugging or building, and opens the settings
  (see Run, build and publish). Also in 1.0.0+15.

## 1.0.0 (December 2026)

- **TWidgetHost with components inside**: drop components inside a TWidgetHost and your widget receives
  them as `child` (in a column) and `children` (the list), e.g. `MyCard(child: child)`. See
  [Existing Flutter projects](11-projetos-flutter-existentes.md).
- **Form background in the Material theme** (this changes the look of existing projects): a form with the
  default colour (`Color = clDefault`) paints with the theme's background colour, the same as Flutter's
  Scaffold, instead of the Windows grey (`clBtnFace`); so the title bar and the body no longer show a colour
  seam. In the classic theme it stays the usual grey. To keep the grey on a form, set `Color = clBtnFace`.
  Panels with no colour of their own follow the form, as before.
- **Title bar actions**: a TIconButton with `InTitleBar` goes to the title bar, on the right (Flutter's AppBar
  actions), and the designer draws it there.
- **Margin** on the containers with a box (TPanel, TFlowPanel, TGridPanel, TScrollBox, TExpander): space
  around the box, like the 4 px of Flutter's Card.
- **Icons in TEdit**: `PrefixIcon`, `SuffixIcon` (with `OnSuffixClick` it becomes a button) and
  `PasswordToggle`, the eye that shows and hides the password.
- **TListTile.OnTrailingClick**: the icon on the right becomes a button, with its own event.
- **Font weight**: `Font.Weight` (100 to 900; 0 = `Font.Bold` decides) gives the in-between Material 3
  weights, such as the 500 of small titles and buttons and the 600 of semi-bold.
- **TListTile** (Standard page): the Material 3 list row, with title, subtitle and icons, and the variants
  with a check box, switch or radio (`Control`), with the heights of Flutter's `ListTile`.
- **Flutter measurements**: with `FlutterMetrics`, TButton and TEdit take the measurements of Flutter's
  button and field (Material 3), with the platform's density; TEdit gains `LabelText`, the label that
  moves up to the border when you type.
- **Testing the app with a script**: `MyApp.exe --dartrad-drive script.json` clicks components by
  name, types, checks values and takes screenshots, and exits with a code that says whether it passed.
  Only outside release builds. See [Run, build and publish](12-executar-e-compilar.md).
- **TPageControl**: `TabsFill` shares the bar's width equally between the tabs and `TabBarMaxWidth`
  limits the bar and centres it, like Flutter's TabBar on a wide screen.
- **TPageControl**: `TabBarMargin` gives the tab bar a margin on the left and on the right;
  `TabBarMarginTop` and `TabBarMarginBottom` give it above and below, and `TabBarHeight` changes the
  height of the tabs (28 by default).
- **TImage**: with `HideWhenEmpty`, an image with no `Picture` or that failed to load takes no space;
  with `AutoSize`, in a flowing container, the height is the one the image's proportions ask for at
  that width.
- **Flowing columns**: in a column with `AlignItems` at the centre (or start, or end), a child with
  `Align = alTop` fills the width and the others stay centred: a full-width field with a button in
  the middle below it.
- **TForm**: `LargeTitle` gives the Material 3 large title (`ltMedium` or `ltLarge`): the Caption shows
  large at the top of the content and, on scrolling, moves into the 64 px bar.
- **TForm**: `TitleBarHeight` changes the height of the title bar (44 by default; Flutter's AppBar
  is 56).
- **TFlowPanel**: with `ContentWidth`, a column panel inside a row or a Wrap takes the width of its
  widest child instead of `Width` (icon-and-text buttons side by side).
- **Form as a dialog**: with `DialogAutoHeight`, `showModal` shows the form as tall as its content
  with the Caption as a title, like an AlertDialog; the content scrolls if it does not fit on screen.
- **TFlowPanel**: `Justify` says where the children go when there is room to spare along the
  direction they flow in (start, centre, end, space between). A row with `Justify = fjEnd` puts
  the buttons against the right edge.
- **Menu on a button click**: `DropDownMenu` on TButton and TIconButton opens a TPopupMenu below the
  button; `popupAt(control)` does the same in code. Menu items gain `Icon`. In an automation script,
  `click` reaches the items of an open menu.
- **TPopupMenu** (context menu, in the `PopupMenu` property of controls), **TColorDialog** (color
  picker dialog) and **TWindowTitle** (the title of the Windows window follows the Caption and the
  language; optional unit window).
- **Designer**: Ctrl+drag selects with a rectangle inside a panel or another container. The
  TSegmentedButton shrinks its segments and wraps the text onto two lines when it does not fit.
- **IDE window title**: shows the open project and a `*` when there are unsaved changes.
- **Designer**: with `TitleBar = False` the form's title bar is shown faded, with the note
  "(no title bar)", because the app does not show it.
- **Designer with data**: a TDBListView and a TCarousel linked to a DataSource show, in the designer,
  the fields they will display (`{name}`) and the name of the DataSource, instead of the generic text.
- **Searchable palette**: a search box in the palette (Ctrl+Alt+P) finds a component by name or by
  what it is, across all pages; Enter puts it on the form.
- **Recent projects**: a project that was deleted or moved is shown faded, with the note "No longer
  in this folder" and a button to remove it from the list.
- **IDE editors**: in the flowchart editor, ↑/↓ select the action, Alt+↑/↓ move it, Ctrl+D
  duplicates and Del deletes (see [Code and events](04-codigo-e-eventos.md)); icon lists (`Icons`)
  have an editor with one icon per item (see [The IDE](02-o-ide.md)); the new project and
  publish for Android dialogs show each error under the field it belongs to.
- **IDE and Help in English**: under Tools ▸ Options ▸ IDE language; the manual, the component
  reference, the inspector footer and the palette hints follow the chosen language.
- **Data components** (Data page), as in Delphi: TMemTable, TDataSource, TDBText, TDBEdit,
  TDBListView and TDBNavigator; list and detail screens without code. In the Object Inspector, the
  DataSource and DataSet properties choose another component on the form.
- **REST and Supabase**: TRESTClient and TRESTRequest make requests to APIs and fill a TMemTable;
  TSupabaseTable reads, saves and deletes in a Supabase table (optional unit rest, package http).
- **New visual components**: TCarousel (image carousel), TChart (bars, lines, area,
  pie, without packages) and TMapView (map with markers, optional unit map); all three accept data
  from a TDataSource. TComboBox gains a label and search, TSegmentedButton icons and multiple
  choice, and the TPageControl tabs an icon.
- **Importer**: types now come from the Dart analyzer (the `dynamic`s drop from 180 to 54 in the
  17-project benchmark); tabs that fill the page, chips and list keys fixed.
- **Flowchart logic**: any event can be drawn as actions (messages, Yes/No questions,
  conditions, changing properties, validating fields, opening forms, data, REST requests with OK/Error,
  waiting, procedures and Dart code), with the generated code in view. See
  [Code and events](04-codigo-e-eventos.md).
- **New form from description** (File): you write what the screen should have and LaLa (or
  Claude) designs it; DartRAD validates the result, shows it before creating it and connects the events to
  the code. See [Assistants](13-assistentes.md).
- **Project ▸ Publish for Android…**: the signed build for Google Play in a single step. It creates the
  keystore (keytool) or uses one you already have, saves the version in the `pubspec.yaml`, writes
  `android/key.properties` (and puts it in the `.gitignore`), sets up the `release` signing in
  `build.gradle.kts` or `build.gradle` (with a copy of the original) and runs `flutter build appbundle` or
  `flutter build apk`. Nothing is sent to the internet. See
  [Run, build and publish](12-executar-e-compilar.md).
- **Import theme (design tokens)** (Tools): reads the designer's tokens in JSON (W3C Design Tokens,
  Tokens Studio for Figma or Figma Variables), resolves the aliases and the light/dark modes, suggests the
  primary, secondary, tertiary and error colors and the font from the name of each token (each row can be
  changed or ignored; what the theme has no slot for is listed as not used) and shows the samples before
  applying. The Project options gain the tertiary and error colors. See
  [Theme, languages and application startup](09-tema-linguas-arranque.md).
- **New project from template** (File menu and welcome screen): four small, complete apps,
  ready to run and with no need for the internet: **List with details**, **Login and members area**, **Shop** (catalog,
  product and cart) and **Admin dashboard** (navigation bar, cards, table, customers and settings).
  See [Getting started](01-comecar.md), section "Starting from a template".
- `async` event handlers written as `Future<void> btn1Click(TComponent sender) async` are recognized
  by the inspector and by double-clicking in the designer (a second handler with the same name is no longer created).

## 0.5.5 (December 2026)

- **Lightweight setup**: the installer brings DartRAD Studio and, if you want, LaLa with the libraries; the
  Flutter SDK, Git, the Visual Studio C++ tools and the LaLa tools (Python, uv,
  Ollama) are downloaded during installation, only the ones you choose and that are missing, and verified
  by SHA-256. Before installing, the setup shows the minimum requirements (also in
  `REQUISITOS.txt`, in the program folder).
- **TFrame** (frame, as in Delphi): a block of components with its own code and state,
  inside a form.
- **Importer**: private widgets with state (invitation forms, member cards)
  become frames; local functions that return widgets and widgets stored in variables become
  components; lists of slivers chosen by `if`s, the Provider created by the screen itself, tabs
  (`DefaultTabController` → TPageControl) and "are you sure?" confirmations (→ `confirmDlg`)
  are converted too. Measured on 17 projects: 1259 components converted (it was 1074).

## 0.5.4 (December 2026)

- **Importer**, tuned over 9 rounds with the 13 real screens of the Tenda app (from 1018 build errors to
  zero: all 13 compile just as they come out):
  - only the code from the original that the form uses goes to the unit (the rest stays in the original file);
  - lists, cards and methods that return widgets become components created in code, rebuilt only when
    the data changes;
  - types instead of `dynamic` (also those of classes from the package) and the imports of those types;
  - component names after what they show, and stable between imports;
  - the states in a single place (`final estadoDados = …`), without repeated conditions;
  - pull to refresh from the app's containers → `OnRefresh`;
  - **importing again** the same screen: keep (the new version is placed alongside for comparison) or replace
    (the previous one is kept).
- Measured on 16 projects: build errors in the generated code from 314 to 40.

## 0.5.3 (December 2026)

- **Importer** with screens that change state (loading, error, data):
  - ternaries, `if`/`else` and `if (c) ...[ ]` in the children become components with Visible in code;
  - `Widget body; if (…) body = …` and the early `return`s of `build` become a states panel;
  - FutureBuilders become a `_fbLoad()` with `_fbLoading`, `_fbError` and `_fbData`;
  - `Image.memory` becomes a TImage with `bytes`.
- **Provider**: `context.watch<T>()` outside build becomes a listened field with `addListener`; the report says
  which services the app has to provide.
- Measured on 16 projects: the part of the screen that becomes components rose from 29% to 33% (in a Bible
  reading package, from 27% to 47%), with the fewest build errors so far.

## 0.5.2 (December 2026)

- **OnCreate** runs right after the form enters the screen (before the first paint): it can now use
  `Theme.of(context)`, the translations and `context.read/watch`. Before, imported screens that did so opened
  with an error.
- **Importer**, with the Tenda test on 13 real screens:
  - a file from a package the project already depends on is imported as `package:` (no copies with broken
    imports);
  - any `obscureText` hides the password;
  - the `validator`s become a `_validate()` that fills in the `errorText` of each field;
  - `_controller.clear()` becomes `editX.clear()`;
  - `if (mounted) setState(...)` comes out correct;
  - `onPressed: ocupado ? null : f` disables the button;
  - copied navigation is flagged in the report;
  - the percentage counts the widgets that stay inside the TWidgetHosts;
  - the report says what was saved.

## 0.5.1 (December 2026)

- **Much more reliable importer**: measured on 302 screens from 16 projects (yours and the official Flutter
  samples), build errors in the generated code fell from 852 to 318 (from 507 to 30 without the
  `material_3_demo` sample, which uses an experimental Dart feature). `final` fields become `late`, the file's
  private widgets always come along, `setState` inside arrow functions, `vsync: this`, names that clash with TForm
  (`color` → `colorValue`).
- **TForm.vsync** for animations made in code; the runtime also compiles in projects with Dart < 3.7.
- TImage.ErrorText with the component's font size; TCheckBox with a 48 px touch area.

## 0.5 (December 2026)

- **Complete Help**: manual with search, context-sensitive F1 (component and property), reference of
  every component generated from the inspector, frequently asked questions, recipes, the "From Delphi to
  DartRAD" guide, shortcuts, what's new and licenses.
- **Smarter LaLa**: the "DartRAD Studio" library (manual, reference and runtime) ships in the setup, with
  the indexes already built; assistant instructions revised to write correct DartRAD code.
- **Multilingual IDE**: Portuguese and English (Tools ▸ Options ▸ IDE language); ready for more languages.
- **Installation in the VBC SoftSuite ecosystem**: `C:\VBC SoftSuite\DartRAD Studio` and LaLa next to it.
- **Flutter project importer** improved with what the Tenda conversion taught: keyboard, OnSubmit,
  ErrorText and a growing TMemo in text fields; ExpansionTile → TExpander; SelectableText; indeterminate progress
  bar; SnackBar → `showSnackBar` and `Navigator.pop` → `close` in the code.
- **TForm.OnCloseQuery** (`canClose`, also on the phone's Back button), **TEdit.KeyboardType**, **TMemo.AutoSize**
  (`MinLines`/`MaxLines`), **TExpander** (collapsible panel), **TProgressBar.Style = pbMarquee** and the theme
  colors `clTertiary…`, `clErrorContainer`, `clOnErrorContainer`.
- **TEdit.OnSubmit** (Enter / the keyboard's "go" button), **TCheckBox** that wraps and is announced as
  checked/unchecked (and TRadioGroup as radio), **TLabel.Selectable**, **ExcludeSemantics** on all
  components, colors `clSurfaceContainerHighest/Low/Lowest`.
- **Images**: `Application.imageLoader` (load by bytes, with your own code), **TImage.OnError** and
  **ErrorText**.
- **Layout**: in a row, an alClient child next to a text gets the rest (before, it split in half); showing
  a hidden child no longer swaps the state of its neighbors.

## 0.4 (December 2026)

Built during the conversion of the Igreja Anglicana Tenda app:

- **Flowing layout**: TScrollBox, TFlowPanel, TGridPanel; box appearance (corners, border, shadow,
  gradient).
- **Application theme**: primary color, font, dark mode, theme colors, `Application` (textScale, languages,
  routes, builder), CaptionKey and startup function.
- **Material icons**: TIcon, TIconButton and Icon on TButton.
- **Data**: TListView (sections, reordering), TBlocksView, images from the internet with signed URLs.
- **Navigation**: TNavigationBar + TNavItem + TFormHost (application shell), `close()`, `replaceWith()`,
  `showModal()`.
- **Fields**: TDateEdit, TTimeEdit, ErrorText/HelperText, `confirmDlg`, TChip, TSegmentedButton,
  `showSnackBar`, Opacity, SemanticLabel.
- **Optional units**: TAudioPlayer (just_audio), TOpenDialog (file_picker), TAudioRecorder (record).
- **TWidgetHost** for Flutter widgets made in code.
- **Outside Flutter projects**: adopted mode and screen importer.
- **Assistants**: local LaLa (default) with library, built-in Claude, external agents, local MCP/REST API.
- Installer with Flutter SDK and LaLa.

## 0.3

Menus (TMainMenu + editor), Code Insight, drag to change container, automatic `import` between
forms.

## 0.2

Multiple selection and alignment, TRadioGroup, TPageControl/TTabSheet, TStringGrid, Classic Windows style.

## 0.1

First version: palette, inspector, designer, Dart code, F9/F12, Standard components.
