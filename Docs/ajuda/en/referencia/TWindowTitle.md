# TWindowTitle

The window title follows the form Caption (optional unit: ffi).

Put it on the main form. While the form is open, the title of the Windows window stays equal to its **Caption**: it changes when the code changes the Caption and when the language changes (with CaptionKey). With **Title** filled in, that text is used instead. If another form that also has a TWindowTitle opens, that one rules until it closes. On the web it changes the title of the browser tab; on Android, the name in the recent apps list; on macOS and Linux it does nothing. On Windows it looks for the window created by `flutter create` (class FLUTTER_RUNNER_WIN32_WINDOW); in a project with its own runner it may not find it.

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **window** (`lib/rad/dartrad_window.dart`): on save, DartRAD adds `ffi` to pubspec.yaml only in the projects that use it.
- In code, the component `WindowTitle1` is called `windowTitle1`.

Keywords: TWindowTitle, WindowTitle, window title, title bar, Windows, SetWindowText, browser tab, language.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Title | `title` | text | '' | Fixed title for the window. Empty (the usual) = the Caption of the form the component is on, which changes with the code and with the language. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
// Just put the component on the main form. The title follows the Caption:
void listView1Change(TComponent sender) {
  caption = 'Customers (${listView1.items.length})';   // the window now says the same
}
```

