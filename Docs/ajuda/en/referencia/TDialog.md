# TDialog

Dialog box: the children are the content; opens with showModal (optional unit, no packages).

- On the palette: **Layout** page.
- It is a flow container: the children are laid out one after another in the order of the Structure tree (Left and Top are ignored; in the designer, dragging changes the order).
- It lives in the optional unit **dialogs** (`lib/rad/dartrad_dialogs.dart`): on save, DartRAD copies it into the project only in the projects that use it; it needs no package.
- In code, the component `Dialog1` is called `dialog1`.

Keywords: TDialog, Dialog.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Color | `color` | color | clDefault | Background color. clDefault uses the theme color. Theme colors (clPrimary, clSurface, clSurfaceContainer…) follow the project's primary color and light/dark mode. |
| Caption | `caption` | text | '' | Text shown on the component. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| Kind | `kind` | TDialogKind | dkAlert | dkAlert is the alert box (title, content and buttons); dkSimple, the options one; dkFullScreen fills the screen. |
| Buttons | `buttons` | TStrings | (empty) | One button per line: the first is the refusal and the last the main button. Empty = Cancelar and OK. showModal returns the index of the one tapped. |
| Dismissible | `dismissible` | True/False | True | Tapping outside, pressing Esc or the Back button closes (with null, no choice). Off, it only closes with a button or close. |
| MaxWidth | `maxWidth` | number | 560 | The maximum width of the box, in pixels (200 to 2000). |
| ScrollContent | `scrollContent` | True/False | True | The content scrolls when it does not fit in the box. |
| Gap | `gap` | number | 8 | Space, in pixels, between the child components. |
| Padding | `padding` | number | 8 | Inner margin, in pixels, around all the child components. |
| PaddingVertical | `paddingVertical` | number | -1 | The inner margin at the top and bottom, when it differs from the sides' (Flutter's EdgeInsets.symmetric): Padding is then for the sides. -1 (the default) = the Padding. |
| PaddingTop | `paddingTop` | number | -1 | The inner margin at the top, when it differs from the bottom one (Flutter's EdgeInsets.only, e.g. top: 20, bottom: 4). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| PaddingBottom | `paddingBottom` | number | -1 | The inner margin at the bottom, when it differs from the top one (Flutter's EdgeInsets.only). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Cross-axis alignment: faStretch stretches (in a column, to the full width); faStart, faCenter, and faEnd align to the start, the center, or the end. In a column that does not stretch, a child with Align = alTop (or alBottom) still fills the width, and the others stay where this alignment puts them. |
| MaxContentWidth | `maxContentWidth` | number | 0 | Maximum width of the content. On wide screens it is centered at this width. 0 = no limit. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Visible (size when created: 320 × 200).

Values of `TDialogKind`: `dkAlert`, `dkSimple`, `dkFullScreen` (in code: `TDialogKind.dkAlert`).
Values of `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (in code: `TFlowAlign.faStretch`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void dialog1Show(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnShow | `onShow` | Fires when the box opens (showModal or show). |
| OnClose | `onClose` | Fires when the box closes: result holds the button index (null if closed without choosing). |
| OnButtonClick | `onButtonClick` | Fires when a button is tapped, before closing: buttonIndex holds the index. |

## In code

Besides the properties above (with the name used in code), the component has:

- `buttonIndex`: property, `int`. The button tapped (inside OnButtonClick).
- `className`: property, `String`. The name of the class (TButton…).
- `close([resultado])`: method, `void`. Closes the box with this result (the button index; null = no choice). Closes only this box, and only once.
- `hide()`: method, `void`. Closes the open box (the pair of show).
- `isOpen`: property, `bool`. Whether the box is open.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `result`: property, `int?`. How the box closed (inside OnClose): the button index, or null.
- `show()`: method, `void`. Opens the box without waiting for the result.
- `showModal()`: method, `Future<int?>`. Opens the box and waits until it closes; returns the index of the button tapped (null if closed without choosing).
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

