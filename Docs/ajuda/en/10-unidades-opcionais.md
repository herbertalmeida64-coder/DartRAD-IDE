# Optional units (sound, files, recording)

Keywords: app files, assets, TAssets, add file, json, optional unit, package, pub.dev, pubspec, dependency, just_audio, file_picker, record, TAudioPlayer, TOpenDialog, TAudioRecorder, TRESTRequest, TSupabaseTable, REST, Supabase, TMapView, map, flutter_map, TWindowTitle, ffi, visuals, TActivityIndicator, TRichLabel, TDivider, activity indicator, spinner, rich text, divider, inputs, TRadioButton, TNumberBox, TSearchBox, radio button, number, search, dialogs, TDialog, TBottomSheet, dialog box, sheet, TSaveDialog, save file, TSelectDirectoryDialog, choose folder, tree, TTreeView, dbcontrols, TDBCheckBox, TDBMemo, TDBComboBox, TDBLookupComboBox, sound, audio, music, open file, file picker, microphone.

Some components need a package from pub.dev. So that they do not weigh on every project, they live in an
**optional unit**: on save, DartRAD copies it to `lib/rad/` and adds the package to the `dependencies` of the
`pubspec.yaml` **only** in the projects that use the component; the generated code imports it only in the forms
that use it. You do not have to do anything other than put the component on the form.

| Unit | Components | Package |
|---|---|---|
| audio | TAudioPlayer | just_audio, just_audio_windows (on Windows: the system player) |
| files | TOpenDialog, TSaveDialog, TSelectDirectoryDialog | file_picker |
| recorder | TAudioRecorder | record |
| rest | TRESTClient, TRESTRequest, TSupabaseConnection, TSupabaseTable, TSupabaseStorage | http |
| map | TMapView | flutter_map, latlong2 |
| links | TLinks | url_launcher, share_plus |
| window | TWindowTitle | ffi |
| visuals | TActivityIndicator, TRichLabel, TDivider | none (Flutter only) |
| inputs | TRadioButton, TNumberBox, TSearchBox, TRichEdit, TBlocksEditor, TSecretEdit | none (Flutter only) |
| dialogs | TDialog, TBottomSheet | none (Flutter only) |
| tree | TTreeView | none (Flutter only) |
| dbcontrols | TDBCheckBox, TDBMemo, TDBComboBox, TDBLookupComboBox, TEditableRows, TDBImage, TDBRadioGroup, TDBDateEdit | none (Flutter only) |

## TAudioPlayer (sound)

Player with play/pause, ↺/↻ (`SkipSeconds`), position bar and speed. `Url`, `Title`, `AutoPlay`. In
code: `play()`, `pause()`, `seek(Duration(...))`, `resolveUrl` (for signed URLs), `headers`. Event
**OnStateChange** (`state`, `position`, `duration`).

On Windows it plays through the system player (just_audio_windows): MP3, M4A/AAC and Ogg/Vorbis tested.
Windows N (without the media codecs) was not checked. `Url` only accepts `https`, `http` with a host and
`asset:///` (local files and network paths do not play). In the debug console the plugin writes
"Error accessing BufferingProgress" for each sound: it is the plugin's and changes nothing.

## App files (audio, data, documents)

**Project ▸ Add file to the app…** copies a file into the project folder and adds it to the app's list. You
pick the folder (Audio, Data or Documents) and the dialog shows the **final name**, `assets/<folder>/<name>`,
before copying. The name keeps only letters, digits, `.`, `_` and `-` (the rest becomes `_`), up to 64 characters.
Nothing is deleted or replaced: if a file with that name already exists (even in different letter case), it does
not copy.

| Folder | Extensions | Limit per file |
|---|---|---|
| Audio | mp3, wav, ogg, m4a | 25 MB |
| Data | json, txt, csv, md | 5 MB |
| Documents | md, txt, csv, json | 5 MB |

At most 200 files and 100 MB in total. When saving, DartRAD writes the list into `pubspec.yaml`, in a marked
section (do not edit it by hand). If you delete a file outside the IDE, it leaves the list when the project is
opened and the IDE tells you.

- **Sound:** put `asset:///assets/audio/hymn.mp3` in the `Url` of the `TAudioPlayer`.
- **Text and data in code:** `await TAssets.text('assets/data/times.json')` returns the text (utf-8) and
  `await TAssets.bytes('assets/audio/hymn.mp3')` the bytes. They only serve files in the app's list; any other
  path gives a fixed "file not declared in the app" message. The generated startup calls
  `TAssets.declare` with the project's list; whoever calls `TAssets.declare` in their own code widens the list
  at their own risk.

Fonts do not go in this way yet.

## TOpenDialog (opening files)

Non-visual. `Filter` (`jpg;png;pdf`), `Title`, `Multiple`.

```dart
Future<void> btnAnexarClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    final f = openDialog1.files.first;    // name, extension, size
    imgPreview.bytes = await f.readBytes();
  }
}
```

**TSaveDialog** saves the bytes the app gives it: `await saveDialog1.execute(bytes)` (or `saveText('…')` for
text), with `FileName` as the suggested name and `DefaultExt` for the extension; after saving, `path` has the
chosen file. **TSelectDirectoryDialog** picks a folder: `await selectDirectoryDialog1.execute()` and the path is
in `path` (not available on the web). If the dialog fails, `lastError` says why.

## TLinks (opening links and sharing)

Non-visual. Drop one on the form so the project takes the unit; on save the packages are added and, in
`AndroidManifest.xml`, a marked `<queries>` block (`openUrl` opens without it; it serves code that calls the
url_launcher `canLaunchUrl`, which on Android 11+ only sees the apps declared there).

```dart
Future<void> btnDirectionsClick(TComponent sender) async {
  if (!await links1.openUrl('https://maps.google.com/?q=Santo+Tirso')) {
    showSnackBar('Could not open the map.');
  }
}

Future<void> btnShareClick(TComponent sender) async {
  final r = await links1.share('Sunday service at 10:30', subject: 'Church');
  if (!r.opened) showSnackBar('Could not share.');   // srDismissed is not a failure
}
```

`openUrl` only opens the schemes in `Application.urlSchemes`: `https`, `mailto`, `tel` and `geo` by default.
Others such as `whatsapp` are asked for at startup:
`Application.urlSchemes = {...Application.defaultUrlSchemes, 'whatsapp'};`. `http` is unencrypted: local
network only. Schemes that run code or open files (`javascript`, `file`, `data`, `intent`…) never open, even
if they are in the list. `openUrl` only checks the scheme: if the address comes from a server or the user,
check the host too. Neither of them throws.

## TAudioRecorder (recording sound)

Non-visual. Records AAC (.m4a). `start()` (returns false if there is no microphone or permission), `pause()`,
`resume()`, `stop()` (returns the file path), `cancel()`; `elapsed` and `level` (sound level);
`MaxSeconds`, `BitRate`, `Mono`. Events **OnTick** (4 times per second) and **OnStateChange**.

On Android, recording needs the microphone permission in the `AndroidManifest.xml`
(`<uses-permission android:name="android.permission.RECORD_AUDIO"/>`).

## Units without packages (visuals, inputs, dialogs)

The **visuals** unit adds nothing to `pubspec.yaml`: it is only copied to `lib/rad/` when the form has one of
its components. **TActivityIndicator** is the spinning circle (or shows a percentage with `Position` from 0 to
100); **TRichLabel** shows text with bold, italic, colored and link spans (`Spans`, one span per line, and the
**OnLinkClick** event); **TDivider** is a horizontal or vertical line with an optional caption. The details are
in each one's reference.

The address **OnLinkClick** receives (`linkUrl`) comes from the project's `Spans`. To open it, use the
**TLinks** `openUrl` (`await links1.openUrl(richLabel1.linkUrl)`), which already refuses dangerous schemes
(`javascript:`, `file:`, `data:`…), instead of calling the system directly.

The **inputs** unit brings three fields. **TRadioButton** is a standalone radio button: those on the form with
the same `GroupName` are exclusive (empty = those with the same parent), and checking one fires the
**OnChange** of both that change. **TNumberBox** is the number box with − and +, held between `MinValue`
and `MaxValue`, with `Mode` (integer, decimal or currency), `Prefix` and `Suffix`. **TSearchBox** is the
search box: **OnSearch** runs after `SearchDelay` milliseconds without keys, and with `FilterDataSet` it filters
a TMemTable by itself (see [Lists and data](08-listas-e-dados.md)).

The **dialogs** unit brings **TDialog** and **TBottomSheet**. You design them on the form like a panel (the
children are the content); they do not show on screen by themselves and open in code:

```dart
final i = await dialog1.showModal();        // the index of the button in Buttons, or null if closed outside
final r = await bottomSheet1.showModal();   // what was passed to bottomSheet1.close(...), or null
```

On TBottomSheet, `SheetHeightFactor` is the fraction of the screen the sheet takes (0 to 1); with 0 (the
default) it takes the height of its content and `Draggable` does not count. For a sheet that drags to grow,
give it a value such as 0.5.

The **tree** unit brings **TTreeView**: you write the nodes in `Items`, one line per node and two spaces of
indent per level, or in code with `nodes` and `addNode`. **OnChange** runs when the selected node changes
(`selectedNode`), **OnNodeClick** when a node is tapped and **OnCheck** when it is checked.

The **dbcontrols** unit includes controls for images, choices and dates. Like TDBEdit,
they connect to the record through `DataSource` and `DataField`. See
[Lists and data](08-listas-e-dados.md).

## Other packages

Any package from pub.dev works in a DartRAD project: add it to the `pubspec.yaml`, Project ▸ Get
packages, and import it in the unit. If the package has a widget (map, PDF viewer, video), show it with a
**TWidgetHost**.
