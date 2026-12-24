# TColorDialog

Colour picker dialog (non-visual).

Open it in code with `execute()`, which returns true if the user chose a colour (it is then in **Color**) and false if they cancelled. The dialog has swatches, three sliders (R, G, B) and the hexadecimal value; it opens on the colour that is in Color. It lives in the main runtime: it adds no packages to the project.

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `ColorDialog1` is called `colorDialog1`.

Keywords: TColorDialog, ColorDialog, choose colour, color, palette, colour picker, color picker, hexadecimal, RGB.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Color | `color` | color | clBlack | The colour the dialog opens with and, after an execute() that returns true, the chosen colour. |
| Title | `title` | text | '' | Title of the colour dialog. Empty = "Cor". |
| OkCaption | `okCaption` | text | 'OK' | Text of the button that confirms the choice. |
| CancelCaption | `cancelCaption` | text | 'Cancelar' | Text of the button that cancels. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `execute()`: method, `Future<bool>`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
Future<void> btnCorClick(TComponent sender) async {
  colorDialog1.color = panel1.color ?? clWhite;   // opens on the current colour
  if (await colorDialog1.execute()) {
    panel1.color = colorDialog1.color;
  }
}
```

