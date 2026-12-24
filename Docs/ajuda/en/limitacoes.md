# 1.1 limitations

Keywords: limitations, not supported, unsupported, missing, known issues, bugs, debugger, breakpoints, phone, border, card, drawer, fidelity.

What 1.1 does not do yet, or does with a difference worth knowing about.

- **Debugging**: Windows only in this version (Android and the Web run with F9, without the debugger); no
  conditional breakpoints, no expression evaluation and no value on hover.
- **Components with plugins on Windows** (TOpenDialog, TAudioPlayer, TAudioRecorder, TMapView): they only
  build with Windows Developer Mode on, which is off by default. The IDE warns you and opens the settings, but
  does not turn it on by itself. See "Run, build and publish".
- **Code Insight** knows the DartRAD components and routines, not the whole Flutter library.
- The **assistant** (LaLa or Claude) only sees the open project: it does not read other files on the disk or
  the internet.
- **Not seen on a phone**: 1.0 was checked on Windows. F9 runs on the devices Flutter can see (Windows,
  Chrome, connected phones and emulators that are already open) and the Run menu builds APK and Web, but no
  app has been seen running on a real phone. An emulator that is not running does not show up: start it and
  click "Find devices". On the web, "hot reload" may restart the app.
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
- **Project files**: the editor only highlights Dart (YAML, XML, JSON and Gradle open as plain text);
  "Search in project" does not replace; files over 1 MB or not in UTF-8 open read-only;
  deleting a Dart file does not fix the `import`s in other files, and renaming one only fixes them with
  Code Insight on.
- **TSegmentedButton**: without FlutterMetrics, texts that do not fit wrap to two lines and the third is
  cut with an ellipsis (with FlutterMetrics they overflow, as in Flutter).
- **TPopupMenu** does not replace the system menu of text boxes (TEdit, TMemo), and sub-items open in the
  same place as the menu, not beside it.
- The **window title** of a Windows app only changes while it runs if the form has a **TWindowTitle**
  (System page); without it, it keeps the Caption the main form had when the project was saved.
- **Preview with design data** (Run): the preview app closes with the IDE, even if the IDE crashes. The
  short programs that `flutter.bat` starts in the very first moment (for example `where` and `git`) may not
  close with it; the app's code starts later and always closes. If Windows does not let the preview be tied
  to the IDE, the log warns you: then only Stop (or the 30-minute limit) closes it.
- **Host code in the inspector**: the inspector only edits the literals in a TWidgetHost's code (texts,
  numbers, `true`/`false`, known Flutter enums, colours); expressions are read-only. In imported hosts, a
  builder assigned in more than one place, inside an `if` or with a `{ … }` body is read-only too.
- **App widgets as components**: only widgets that directly extend StatelessWidget or StatefulWidget and
  have a public unnamed constructor are included; a widget that extends another widget of the app, or that
  only has named constructors, is not included yet. In the designer they show as a marker with the class
  name: the real look only shows when running.
- **Internet images in the designer**: the designer does not fetch `http…` images (TImage, TListTile
  avatar, carousel, thumbnails): a placeholder with the address takes their place. They appear when you
  run the app. That way, opening someone else's project does not tell them you opened it.
- Help and IDE in Portuguese and English; other languages will come later.

- **Project theme**: the title font and the bars are worked out when the app starts; if the code later changes the
  primary color, call `aplicarTema()`. A title font the project has not registered falls back to the body font.
- **Microsoft Store version**: it opens and edits without the Flutter SDK, but creating, running and building need it.
  It does not include the full LaLa (no scripts, voice, e-mail, PC control…); the assistant uses providers.
- **Color scheme preview**: in Theme, the background and the row height of the preview still need fixing.
- **Fidelity of `material_ui_example`**: the screens imported from this sample do not have their fidelity measured yet.
