# TLabel

Static text.

In a flow container, with AutoSize (the default) the height is that of the text; turn on WordWrap to wrap lines.

- On the palette: **Standard** page.
- In code, the component `Label1` is called `label1`.

Keywords: TLabel, Label, text, label, caption, Text, title.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| AlignSelf | `alignSelf` | TAlignSelf | asAuto | Inside a row or column (TFlowPanel, TScrollBox), the alignment of this component on the other axis, apart from the container AlignItems: in a column, asStart to the left, asCenter in the middle, asEnd to the right and asStretch the full width; in a row, at the top, in the middle, at the bottom or the height of the row (with AutoSize, that of the tallest child). asAuto (the default) follows AlignItems. It does not apply in a Wrap, in a panel with ContentWidth, or outside a flow container. |
| Flex | `flex` | integer | 0 | Inside a row, or a column with a height (TFlowPanel without AutoSize), the share of the leftover space this component takes, like the flex of Flutter Flexible and Expanded: two children with 1 and 2 split the rest in thirds. It wins over alClient. 0 (the default) = no share. It does not count in a column that grows with its content (inside something that scrolls) nor with Wrap. |
| FlexFit | `flexFit` | TFlexFit | ffTight | With Flex: ffTight (the default) fills the whole share, like Expanded; ffLoose keeps its own size (Width or Height), at most the share, like Flexible with a loose fit. |
| WidthFactor | `widthFactor` | number | 0 | Inside a row or column (TFlowPanel, TScrollBox), the width as a fraction of what the container gives, like the widthFactor of Flutter FractionallySizedBox: 0.5 = half, against the start. 0 (the default) = the Width. In a row it only counts with Flex (the share it takes is bounded). |
| HeightFactor | `heightFactor` | number | 0 | Like WidthFactor, for the height (the heightFactor of FractionallySizedBox): in a column it only counts with Flex; in a row, it is a fraction of the row height. 0 (the default) = the Height. |
| Slot | `slot` | text | '' | Inside a structured TWidgetHost: the branch this component fills, one of the host Slots (the outer widget argument: 'title', 'leading'…; ending in [] is a list, 'actions[]'). Several children in the same branch go in a column, in order. Empty (the default): it goes in the host child/children. |
| Color | `color` | color | clDefault | Background color. clDefault uses the theme color. Theme colors (clPrimary, clSurface, clSurfaceContainer…) follow the project's primary color and light/dark mode. |
| AnimationDuration | `animationDuration` | integer | 0 | Duration, in milliseconds, of the changes that animate, like the duration of Flutter's Animated… widgets: Opacity (AnimatedOpacity) and, on panels, the colour, corners, border, shadow and Margin (AnimatedContainer). 0 = they change at once. The designer does not animate. Visible and Enabled do not animate. Set it at design time: turned on or off while the app runs, the control is rebuilt (a field inside loses focus). Each control with it gets its own drawing layer: use it on the ones that change, not on all. |
| AnimationCurve | `animationCurve` | TAnimationCurve | acLinear | The curve of the AnimationDuration animations (the curve of the Animated… widgets): acLinear (the default), acEase, acEaseIn, acEaseOut, acEaseInOut, acFastOutSlowIn, acDecelerate, acBounceOut, acElasticOut. |
| Font.Weight | `fontWeight` | integer | 0 | Font weight, from 100 to 900: 400 normal, 500 medium (Material 3 titleMedium, titleSmall and label*, and button text), 600 semi-bold, 700 bold. 0 = Font.Bold decides. It wins over Font.Bold. |
| Font.LineHeight | `fontLineHeight` | number | 0 | Height of each line of text, in pixels, with the extra space split above and below (the height of Flutter's text styles: titleMedium has 24 px on a 16 px font). 0 = the font's natural height. |
| Font.LetterSpacing | `fontLetterSpacing` | number | 0 | Extra space between letters, in pixels (the letterSpacing of Flutter's text styles: Material 3 bodyLarge has 0.5, labelLarge 0.1). It can be negative. 0 = the font's own. |
| Caption | `caption` | text | '' | Text shown on the component. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| Alignment | `alignment` | TAlignment | taLeftJustify | Horizontal text alignment: left, center, or right. |
| Layout | `layout` | TTextLayout | tlTop | Vertical text alignment: top, middle, or bottom. |
| WordWrap | `wordWrap` | True/False | False | Whether the text wraps when it does not fit the width. |
| MaxLines | `maxLines` | integer | 0 | At most this many lines, with an ellipsis at the end when the text does not fit (Flutter's maxLines, e.g. 2 in a preview). With more than one, the text wraps even without WordWrap. 0 = no limit. |
| Selectable | `selectable` | True/False | False | Allows selecting and copying the text (codes, keys, JSON). |
| AutoSize | `autoSize` | True/False | True | Inside a flow container (TFlowPanel, TGridPanel, TScrollBox), the height is that of the text (turn on WordWrap to wrap lines). In other containers Height applies. |
| ParentFont | `parentFont` | True/False | False | Like the VCL's ParentFont: the font comes from the surrounding widget (Flutter's DefaultTextStyle, e.g. the title of a ListTile or of a bar). The font parts written on the label (a Font.Size other than 14, Font.Color, Font.Bold, Font.Weight, Font.Italic, Font.Name, the line height and the letter spacing) still win. A value equal to the default counts as not written: with ParentFont you cannot force size 14, nor normal weight, nor remove the surrounding italic. False (the default): its own font, as always. |
| TextScaleFactor | `textScaleFactor` | number | (empty) | Text scale for this label only. Leave blank to follow the system scale (MediaQuery), including accessibility preferences. To override it, enter a number greater than 0 and at most 10. Use 1 to keep the font size or 2 to double it. |
| DateFormat | `dateFormat` | text | '' | How to show a text that is a date (like 2026-12-10): a pattern (`MMMM d, y`, `dd/MM`, `EEEE`…) or dateLong, dateWithWeekday or dateShort; in the application's language. Empty: the text as is. A text that is not a date stays as is. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 60 × 20).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TAlignment`: `taLeftJustify`, `taCenter`, `taRightJustify` (in code: `TAlignment.taLeftJustify`).
Values of `TTextLayout`: `tlTop`, `tlCenter`, `tlBottom` (in code: `TTextLayout.tlTop`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void label1Click(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnClick | `onClick` | Fires when the component is clicked. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `click()`: method, `void`. Does the same as tapping the component (runs OnClick).
- `hide()`: method, `void`. Hides the component (visible = false).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `setBounds(left, top, width, height)`: method, `void`. Changes position and size in one call.
- `show()`: method, `void`. Shows the component (visible = true). On a TForm: opens the form on top of the current one.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
void formCreate(TComponent sender) {
  label1.caption = 'Hello, ${Application.title}!';
  label1.fontSize = 20;
  label1.fontBold = true;
  label1.fontColor = clPrimary;
}
```

