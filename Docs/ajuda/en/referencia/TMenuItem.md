# TMenuItem


- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `MenuItem1` is called `menuItem1`.

Keywords: TMenuItem, MenuItem.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Caption | `caption` | text | '' | Item text. & before a letter marks the Alt key; '-' makes a separator. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| ShortCut | `shortCut` | text | '' | Keyboard shortcut for the item, for example Ctrl+S, Ctrl+Shift+N, or F5. |
| Icon | `icon` | icon | (none) | Material icon to the left of the item text. Empty = no icon. On a checked item (Checked) the check mark is shown in its place. |
| Subtitle | `subtitle` | text | '' | Second line in a TPopupMenu. Leave empty to show only the title. |
| ItemHeight | `itemHeight` | number | 36 | Minimum row height in a TPopupMenu, in pixels. The row grows if the text needs more room. |
| IconSize | `iconSize` | number | 0 | Icon size in a TPopupMenu. Zero uses 18 px for the icon and 16 px for the check mark. |
| IconGap | `iconGap` | number | -1 | Gap in pixels between the icon and title in a TPopupMenu. Zero removes the gap. A value of -1 reserves a column of at least 24 px even without an icon. |
| Font.Size | `fontSize` | number | 0 | Title font size in a TPopupMenu. Zero uses the theme size. |
| Checked | `checked` | True/False | False | Whether it is on or checked. |
| Enabled | `enabled` | True/False | True | Whether it responds to the user. When off, it is grayed out and accepts no clicks or text. |
| Visible | `visible` | True/False | True | Whether it appears in the app. In the designer it stays visible, dimmed. |

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void menuItem1Click(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnClick | `onClick` | Fires when the item is chosen from the menu or its shortcut is pressed. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `click()`: method, `void`. Does the same as tapping the component (runs OnClick).
- `items`: property, `List<TMenuItem>`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
// In the context menu OnPopup handler, before showing the history.
mnuGuardar
  ..caption = 'Save'
  ..subtitle = 'Watch later'
  ..itemHeight = 48
  ..iconSize = 16
  ..iconGap = 6
  ..fontSize = 13;
```

