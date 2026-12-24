# TTabSheet


- It is a container: you can put other components inside it.
- In code, the component `TabSheet1` is called `tabSheet1`.

Keywords: TTabSheet, TabSheet.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Caption | `caption` | text | '' | Tab text. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| Icon | `icon` | icon | (none) | Tab icon. TabIconPosition controls its position relative to the caption. |
| IconSize | `iconSize` | number | 0 | Tab icon size in pixels. Zero uses the size for TabIconPosition. |
| Color | `color` | color | clDefault | Background color. clDefault uses the theme color. Theme colors (clPrimary, clSurface, clSurfaceContainer…) follow the project's primary color and light/dark mode. |
| Font.Weight | `fontWeight` | integer | 0 | Font weight, from 100 to 900: 400 normal, 500 medium (Material 3 titleMedium, titleSmall and label*, and button text), 600 semi-bold, 700 bold. 0 = Font.Bold decides. It wins over Font.Bold. |
| Font.LineHeight | `fontLineHeight` | number | 0 | Height of each line of text, in pixels, with the extra space split above and below (the height of Flutter's text styles: titleMedium has 24 px on a 16 px font). 0 = the font's natural height. |
| Font.LetterSpacing | `fontLetterSpacing` | number | 0 | Extra space between letters, in pixels (the letterSpacing of Flutter's text styles: Material 3 bodyLarge has 0.5, labelLarge 0.1). It can be negative. 0 = the font's own. |

It also has the [common properties](comuns.md): Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name.

## In code

Besides the properties above (with the name used in code), the component has:

- `activate()`: method, `void`.
- `className`: property, `String`. The name of the class (TButton…).
- `click()`: method, `void`. Does the same as tapping the component (runs OnClick).
- `enabled`: property, `bool`.
- `height`: property, `double`.
- `hide()`: method, `void`. Hides the component (visible = false).
- `left`: property, `double`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `setBounds(left, top, width, height)`: method, `void`. Changes position and size in one call.
- `show()`: method, `void`. Shows the component (visible = true). On a TForm: opens the form on top of the current one.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).
- `top`: property, `double`.
- `visible`: property, `bool`.
- `width`: property, `double`.

