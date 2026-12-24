# Run, build and publish

Keywords: run, F9, execute, hot reload, live reload, compile, build, exe, Windows, APK, Android, Web, publish, release, install, Play Store, Google Play, publish for Android, sign, signing, keystore, upload key, keytool, key.properties, App Bundle, aab, version, build number, iOS, iPhone, App Store, flutter doctor, build errors, compile errors, phone, emulator, automation, test, automated test, script, dartrad-drive, radDrive, click by name, screenshot, exit code, resize, window size, long path, long paths, FTK1011, no network, offline, pdfium, printing, Firebase, NuGet.

## Run (F9)

**F9** saves everything and runs `flutter run -d <target>`: Windows by default. What Flutter writes appears
in **Messages**.

**Where it runs (the target).** In the Classic style, the list next to Run (and **Run › Target** in the
menu); in Modern, the **Windows | Web | Phone** group in the top bar. The list always has Windows and
Chrome, plus the connected phones and open emulators that Flutter finds (**Find devices** asks again). The
target is saved in the project. An Android phone needs USB debugging turned on; an emulator must be open
before you search.

**Run › Run the tests (flutter test)** runs the tests in the project's `test/` folder and shows the result
in Messages.

With the app open:

- **F9** again or **Ctrl+R**: hot reload (the changes in the code and in the designer appear without closing the
  app; the state is kept).
- **Ctrl+F2**: stop.

Changes that require a restart (new packages, changes to the startup): stop and run again.

## Debug (Shift+F9)

**Shift+F9** runs the app with the Flutter debugger (F9 still runs it as always, without the debugger). In
this version debugging is Windows only.

- **Breakpoints**: a click in the editor's gutter, next to the line number, sets or clears a red dot. They
  can only be set in form units and the rest of your code in `lib/`; in generated code (`*.g.dart`,
  `lib/rad`) the gutter refuses and says why. They are saved with the project, in `.dartrad/pontos.json`,
  and do not touch the `.rform`.
- When the app stops, the IDE opens the file at that line, with an arrow in the gutter, and the
  **Debugging** panel (above Messages) shows the call stack and the local variables. A click on a variable
  with `▸` shows what is inside it. Values are shown as text, cut after the first 1000 characters.
- **Shift+F9** continues, **F8** steps over, **F7** steps into, **Shift+F8** steps out and **Ctrl+F2**
  stops. Stopping closes the app, the debugger and everything they started.
- Memory: debugging takes about 1.5 GB (measured on a small app), on top of Code Insight's 1 GB or so. With
  less than 3 GB free, the IDE warns you when starting (and lets you continue); with 8 GB of RAM or less, it
  suggests turning Code Insight off while debugging.

## Build

| Run menu | Command | Where it goes |
|---|---|---|
| Build for Windows (.exe), **Ctrl+F9** | `flutter build windows` | `build\windows\x64\runner\Release\` (copy the whole folder, not just the .exe) |
| Build for Android (.apk) | `flutter build apk` | `build\app\outputs\flutter-apk\app-release.apk` |
| Build for the Web | `flutter build web` | `build\web\` (put it on static hosting) |

## Testing the app with a script (`--dartrad-drive`)

An app made in DartRAD accepts a script that clicks components by name, types, checks values and takes
screenshots. It lets an agent (or a shell script) test the real app with nobody at the mouse:

```
build\windows\x64\runner\Debug\MyApp.exe --dartrad-drive C:\tests\script.json
```

**It only exists outside release builds.** F9 builds in debug mode and leaves the .exe in
`build\windows\x64\runner\Debug\`: that is the one to use (or `flutter build windows --debug`, or `--profile`).
"Build for Windows" in the menu is a release build: it does not have the automation and ignores the argument,
so the app you hand to a customer cannot be driven by a file. Windows only (and Linux and macOS); not
available on Android or on the web.

The script is a list of steps in JSON:

```json
[
  {"waitFor": "EditNome"},
  {"type": {"EditNome": "Ana"}},
  {"click": "BtnGuardar"},
  {"dialog": "OK"},
  {"expect": {"LabelEstado.caption": "Guardado", "BtnGuardar.enabled": false}},
  {"screenshot": "capturas/depois.png"},
  {"close": true}
]
```

| Step | What it does |
|---|---|
| `{"click": "Button1"}` | A real tap at the centre of the component. It fails if the component is hidden, disabled or covered (by an open dialog, for example), as it would for a person. Inside a scrolling area, it brings the component into view first. It also clicks a destination of a TNavigationBar (`{"click": "NavDevocional"}`, the name of the TNavItem) and a tab of a TPageControl (`{"click": "TabSheet2"}`, the name of the page). With a menu open (a context menu or the one of a button with `DropDownMenu`), it clicks one of its items by the name of the TMenuItem (`{"click": "miApagar"}`); with the menu closed, it fails. The items of the main menu (TMainMenu) are picked with `menu`. |
| `{"type": {"Edit1": "text"}}` | Taps the text box and sets its text, through the keyboard path (OnChange runs). |
| `{"wait": 500}` | Waits 500 milliseconds. |
| `{"waitFor": "Label1"}` | Waits until the component exists and is on screen. Limit: 5 seconds, or `"timeout"` in milliseconds in the same step. |
| `{"expect": {"Label1.caption": "Hello"}}` | Checks properties. It reads `caption`, `text`, `checked`, `visible`, `enabled`, `itemIndex`, `position`, `hint`, `count`, `activePageIndex`, `dateText`, `timeText` and `name`, and any other that has already been changed (in the inspector or in code). If the component does not have the property, the step fails and says so. `count` is the number of items of a list (TListView, TDBListView, TListBox, TComboBox, TRadioGroup…) or of lines of a TMemo. A colour is compared as `"#AARRGGBB"`. It checks every property in the step and, if any fail, reports all the ones that failed, one per line. With `"timeout"`, it retries until that time. |
| `{"screenshot": "screen.png"}` | Saves a screenshot (PNG) to a path relative to the script's folder. Absolute paths and `..` are refused. |
| `{"dialog": "OK"}` | Clicks the button with that text in the open dialog (showMessage, confirmDlg, messageDlg, inputBox, TColorDialog): dialogs have no component names. It waits for the dialog up to 5 seconds (or `"timeout"`). |
| `{"resize": [360, 800]}` | Changes the size of the area the app draws in (width and height, in the same pixels as the designer), to see the same screen narrow and wide in one script. Windows only. It waits until the app has that size (5 seconds, or `"timeout"`); if Windows does not allow it (windows have a minimum width), the step fails and says what size it ended up with. Each `resize` takes one or two seconds. |
| `{"select": {"ListaClientes": "Ana Ribeiro"}}` | Picks an option by its text (ignoring case, if only one matches) or by its position, counting from 0 (`{"select": {"Combo1": 2}}`), in a TListView (the item's title; runs OnItemClick), TListBox and TRadioGroup (run OnClick), TComboBox and TSegmentedButton (run OnChange; with MultiSelect, it turns the option on or off). With the same events as a tap, but without opening the TComboBox list. It fails if the component is not on screen, is disabled or covered (by an open dialog), does not have the option (it lists the ones it has), or, in a TListView, has no OnItemClick. |
| `{"menu": "MenuAbrir"}` | Picks an item of the main menu (TMainMenu) or of a TPopupMenu by the name of the TMenuItem and runs its OnClick, without opening the menu (in a TPopupMenu it runs OnPopup first). It fails if the item, or an item above it, is hidden or disabled, if a dialog or another form covers the menu, and on an item with subitems or a separator. |
| `{"scroll": {"ScrollBox1": 300}}` | Turns the mouse wheel with the pointer in the middle of the component: positive scrolls down, negative up, in pixels. It scrolls whatever area is under the pointer, as with a real mouse. |
| `{"close": true}` | Ends the script here. |

**Names.** `Button1` is looked up first in the form on top and then in the other open forms: the one hosting it
in a TFormHost (the shell with the navigation bar), the ones left underneath. If the name exists in more than
one of those others, the step fails and the message says how to write each one (`FormShell.Button1 ou
FormA.Button1`). `Form2.Button1` picks the form. The form name on its own (`Form1.caption` in an `expect`) is
the form itself. Upper and lower case do not matter. If the name does not exist, the step fails and the message
gives the name it looked for and the open forms.

**Result.** Each step writes one line, and the last one says how the script ended:

```
ok 3 click BtnGuardar
FALHOU 5 expect LabelEstado.caption: LabelEstado.caption devia ser "Guardado", está "A guardar"
FIM falhou
```

`ok`, `FALHOU` (failed), `FIM ok` and `FIM falhou` (the end) are the same in every language, so a program
can read them. The lines go to standard output and to a file next to the
script with the same name and the `.log` extension (`script.log`): use the file, because the output of a
windowed app does not always reach whoever started it. When the script ends, the app closes with the exit
code:

- **0**: every step passed.
- **1**: a step failed. The script stops there and a screenshot of that moment is left in `script.falha.png`.
- **2**: the script cannot be read or is not valid (an `INVALIDO …` line). No step runs.

The whole script has a 2-minute limit, so the app never hangs; for another value, write
`{"timeout": 300000, "steps": [ … ]}` instead of the list.

**What it does not do.** Screenshots show what the app draws: they do not include the window frame, the system
dialogs (TOpenDialog, TSaveDialog) or native menus, and the script cannot click in those dialogs. `resize` calls
Windows through PowerShell (the app has no native plugin): on a computer where PowerShell is blocked, start the
app twice with windows of different sizes. In a Flutter
project that already existed (with its own `main.dart`), the script only runs if `main` calls `radDrive(args)`
before `runApp` (see [Existing Flutter projects](11-projetos-flutter-existentes.md)).

## Android

- You need Android Studio (Android SDK). Tools ▸ **Flutter doctor** says what is missing.
- To run on a phone: turn on USB debugging and run `flutter run -d <device>` on the command line
  in the project folder (DartRAD's F9 runs on Windows).
- For the Play Store you need to sign the app (upload key) and an App Bundle: use **Project ▸ Publish
  for Android…** (the next section), which does the steps of the official guide "Build and release an Android app".
- **Network access in the release APK**: when you save the project, the IDE adds the `INTERNET` permission to
  `android/app/src/main/AndroidManifest.xml`, so the release APK can reach the network too (before, only the debug
  one could). If you had it commented out, it comes back. If the app must not use the network, write
  `<uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>` in `AndroidManifest.xml`
  (the `<manifest>` element must declare `xmlns:tools="http://schemas.android.com/tools"`).
- **Android backup is off in new projects**: when you create a project, the IDE writes `android:allowBackup="false"`
  in the `<application>` of `AndroidManifest.xml`, and Android stops keeping a copy of the app's data. Saving does not
  add it to a project that already exists, and a value you wrote is never touched. To turn backup on, write
  `android:allowBackup="true"` in the `<application>`.

## Publish for Android (Google Play)

**Project ▸ Publish for Android…** does, in one go, the signed build that Google Play asks for. The dialog
has three parts:

1. **Signing key (keystore)**
   - **Create new**: the `.jks` file (by default `keystores\<app>-upload-keystore.jks` in your personal
     folder, outside the project), the alias (`upload`), your name and the organization (they go into the
     certificate), the country (two letters), the validity (30 years; Google Play asks for at least 25) and the
     password, twice. DartRAD runs `keytool -genkeypair` (from JAVA_HOME, from Android Studio or from the PATH)
     and never replaces a file that already exists.
   - **Use existing**: the file, the alias and the passwords of the keystore and of the key (empty = the same).
     DartRAD checks with `keytool -list` that the keystore opens before building.
2. **Version**: the name (1.2.3) and the build number, read from the `version: 1.2.3+4` of the `pubspec.yaml` and
   saved there. Every upload to Google Play needs a higher build number than the previous one.
3. **Output**: **App Bundle (.aab)**, the Google Play format (the default), or a signed **APK**, to
   install straight onto a phone.

Then, in Messages, you see each step:

- `android/key.properties` with `storePassword`, `keyPassword`, `keyAlias` and `storeFile`, as in the
  Flutter documentation. **It holds the passwords**: DartRAD adds it to the project's `.gitignore` (and
  the keystore too, if you put it inside the project). Do not share it or send it to Git.
- `android/app/build.gradle.kts` (or `build.gradle`, in older Groovy projects) starts reading
  `key.properties` and signing the `release` build with your key. The first time, it keeps a copy of the
  original (`build.gradle.kts.dartrad-original`); publishing again does not repeat anything. Without the
  `key.properties` (on another computer, for example) it keeps signing with the debug key, as in the Flutter
  template. If the file already has a hand-made `release` signing, or does not have the expected structure,
  DartRAD does not touch it and says why.
- `flutter build appbundle --release` (or `flutter build apk --release`). At the end it shows the file
  (`build\app\outputs\bundle\release\app-release.aab` or `build\app\outputs\flutter-apk\app-release.apk`) and
  a button to open the folder.

DartRAD **does not send anything** to Google Play or to the internet: you upload the `.aab` in the Google Play
Console. The passwords are only typed in the dialog; they do not appear in Messages (keytool receives them
through the process environment, not through the command line).

**Make a backup of the keystore and of the password** (off this computer). If you lose them, you
cannot publish updates of the app on Google Play (with Google Play app signing you can ask in the
Play Console for the upload key to be reset, but it takes time).

If the Android SDK is missing, DartRAD says so and does not start: install Android Studio and see what is
missing in Tools ▸ **Flutter doctor**.

## iOS (iPhone and iPad)

Building and publishing for iOS requires a Mac with **Xcode** (and an Apple Developer account for the App Store):
Apple does not allow building iOS apps on Windows. That is why DartRAD has no "Publish for iOS". The
generated project is a normal Flutter project: copy the folder to a Mac, run `flutter create --platforms=ios .`
(if it does not have the `ios` folder yet) and follow the official guide "Build and release an iOS app"
(`flutter build ipa`).

## Components with plugins on Windows (Developer Mode)

Some components use Flutter plugins: TOpenDialog, TAudioPlayer, TAudioRecorder and TMapView. To build an
app with plugins on Windows, Flutter needs Windows **Developer Mode**, which is off by default. Without it,
Flutter stops with "Building with plugins requires symlink support".

When the project has plugins and the mode is off, DartRAD IDE warns you before running (F9) or building,
and explains in a window with the **Open developer settings** button. DartRAD IDE does not turn anything on
by itself: turn it on in Settings ▸ System ▸ For developers ▸ Developer Mode and press Run again. It is a
Windows setting, and it stays on for other programs too.

## Long paths (error FTK1011)

The Windows build can fail with **FTK1011** ("could not create the new file tracking log file") when the
project is in a folder with a long path. The cause: Windows limits each path to 260 characters and the build
creates, inside `build\windows\x64\`, deep folders named after each plugin; added to the project path, that
goes over the limit. You recognize it by the code FTK1011 in Messages, and because it only happens in projects
with long plugin names or in deep folders (a synced folder inside Documents, for example).

- **Fix**: move the project to a short folder, such as `C:\p\myapp`, delete the `build` folder and build
  again.
- **Alternative without moving the project**: give the folder a drive letter with Windows' `subst`
  (`subst P: "C:\Users\...\long folder\myapp"`), open the project through `P:\` and build from there; the
  path the build sees becomes short. `subst P: /D` undoes it, and the letter goes away when the Windows
  session ends. Suggested by someone using DartRAD on a real app; **we have not tried it**.
- Turning on Windows long paths (`LongPathsEnabled` in the registry) lets other programs use long paths; it is
  **not confirmed** that it fixes this error, because the tool that fails belongs to Visual Studio.
- DartRAD warns in Messages when you create or open a project in a folder with 100 characters or more. That is
  a safety margin, not the exact limit: it depends on the project's plugins.

## Building for Windows without a network

Building an app with plugins can go to the internet without anyone asking, because some plugins download
binaries when CMake configures them. Confirmed in the `windows\CMakeLists.txt` files of these plugins:

| Plugin | What it downloads | From where |
|---|---|---|
| `printing` (5.14, 5.15) | pdfium (`pdfium-win-x64.tgz`) | `github.com/bblanchon/pdfium-binaries` |
| `firebase_core` (5.1) | the Firebase C++ SDK (`firebase_cpp_sdk_windows_<version>.zip`) | `dl.google.com` |
| `local_auth_windows` (2.0) | `nuget.exe`, if there is none on the PATH, and with it two NuGet packages (WIL and CppWinRT) | `dist.nuget.org` and the NuGet feed |

**How to know before building.** After `flutter pub get`, search the project's plugins for the commands that
download:

```powershell
Select-String -Path windows\flutter\ephemeral\.plugin_symlinks\*\windows\CMakeLists.txt -Pattern 'file\(DOWNLOAD|FetchContent|DownloadProject|nuget'
```

A plugin that only shows up because of `googletest` downloads it for the plugin's own tests, not for your
app.

**What you can prepare.**

- The Dart packages: `flutter pub get --offline` uses what is already in the pub cache.
- Firebase: if the environment variable `FIREBASE_CPP_SDK_DIR` points to an already unpacked SDK of the version
  the plugin asks for, it does not download (this is in the `CMakeLists.txt` of `firebase_core`).
- NuGet: with a `nuget.exe` on the PATH, `local_auth_windows` does not download the executable. The packages
  still come from the feed; it is **not confirmed** that the local NuGet cache is enough without a network.
- Build once with a network and do not delete the `build` folder: the Firebase SDK stays there and is not
  downloaded again.
- pdfium of `printing`: see below.
- `--no-pub`: with `flutter build windows --no-pub` the file `.flutter-plugins-dependencies` may not be
  regenerated, and then a hand-prepared local plugin is ignored and the one in the cache is built. **Seen once,
  on 5 December 2026, by someone using DartRAD on a real app; not reproduced by us.** To avoid it, run
  `flutter pub get --offline` first (which regenerates the file) and only then build with `--no-pub`.

**The pdfium of `printing`.** The plugin's `windows\CMakeLists.txt` (versions 5.14.3 and 5.15.1) **has no
variable for pointing to a local file**. The address is put together inside the file itself and cannot be
changed from outside. The only two variables it accepts, `PDFIUM_VERSION` (default `5200`; `latest` asks for
the newest) and `PDFIUM_ARCH`, only choose which file it fetches from GitHub. What the file lets you do:

- **Do not delete the `build` folder.** pdfium is downloaded to `build\windows\x64\pdfium-download` and
  unpacked in `build\windows\x64\pdfium-src`, and the plugin's code says that steps already done are not
  repeated. After one build with a network, and without `flutter clean`, it should not download again; **we
  have not tried it without a network**.
- **With a clean `build` folder and no network**, only with a local copy of the plugin: copy the `printing`
  folder from the pub cache into the project, replace the address (`PDFIUM_URL`) in the copy's
  `windows\CMakeLists.txt` with the path of a `pdfium-win-x64.tgz` you already have on disk, and point
  `pubspec.yaml` to the copy:

  ```yaml
  dependency_overrides:
    printing:
      path: plugins/printing
  ```

  CMake accepts a local file where it accepts an address. Someone using DartRAD on a real app built it this
  way; **we have not tried it**. The copy has to be redone when you change the version of `printing`, and
  this is where the care with `--no-pub`, above, matters.

## Common problems

- **"Flutter not found"**: Tools ▸ Options ▸ **Path to flutter.bat**, or install the Flutter SDK component
  from the setup.
- **Visual Studio is missing** (Windows): install "Desktop development with C++".
- **Build errors**: they appear in Messages with the file and the line. The Claude assistant runs
  `flutter analyze` and fixes them; LaLa explains the error if you paste it into the panel.
- **Missing package**: Project ▸ Get packages (pub get).
- After updating DartRAD, save the project (Ctrl+S) to copy the new runtime to `lib/rad/`.

## Flutter missing

When it opens, the IDE warns if it cannot find Flutter (or `dart.exe`, which an antivirus may have deleted). Without it,
projects open and can be edited, but cannot be created, run or built. Point the IDE at `flutter.bat` in the IDE Options: it only
saves it if it is an absolute path with a drive letter (for example `C:\flutter\bin\flutter.bat`), the file exists and
it is really named `flutter.bat`; a network path (`\\server\share\…`) is not accepted.

In **The Flutter SDK is missing**, click `https://docs.flutter.dev/install` to open the official installation guide
in your browser. The dialog stays open. If you already have Flutter, click **Choose flutter.bat…** and select
the file in the Flutter `bin` folder. The IDE saves the path using the same rules as Options. If the path is
rejected, Messages shows a warning and the previous path stays in place.

## The Microsoft Store version

The Microsoft Store version ships only the IDE and does not include the Flutter SDK:

- **Without Flutter it opens and edits**: the designer, the code and the project files work. Creating a project, running
  (F9) and building need Flutter installed, and the warning above says what is missing.
- **Updates come from the Store**, so the Store IDE does not check for new versions itself.
- **The assistant in the Store** works with the providers and the IDE's own tools, but the Store does not include LaLa
  or its scripts.
