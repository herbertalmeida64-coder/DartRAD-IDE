# TMaskEdit

Text field with an input mask.

DartRAD syntax, a subset of Delphi masks. The mask applies when typing and pasting. Text includes the separators. Leave EditMask empty for free text.

| Character | Accepted input |
|---|---|
| 0 or # | Digit from 0 to 9 |
| L | ASCII letter |
| A | ASCII letter or digit |
| Other | Literal separator |

- On the palette: **Standard** page.
- In code, the component `MaskEdit1` is called `maskEdit1`.

Keywords: TMaskEdit, MaskEdit, masked edit input format digits.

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
| EditMask | `editMask` | text | '' | 0 or # accepts a digit, L an ASCII letter and A either one. Other characters are literals. |
| Text | `text` | text | '' | Text including separators. |
| TextHint | `textHint` | text | '' | Placeholder text, dimmed, shown while the box is empty. |
| LabelText | `labelText` | text | '' | Label that moves to the border when the field is filled. |
| KeyboardType | `keyboardType` | TKeyboardType | ktText | Keyboard shown on the phone: ktNumber (digits only), ktDecimal (numbers with a decimal point), ktEmail (with @), ktUrl, ktPhone, or ktText (standard). |
| ReadOnly | `readOnly` | True/False | False | Shows the text but does not allow changing it. |
| MaxLength | `maxLength` | integer | 0 | Maximum number of characters (0 = no limit). |
| ShowCounter | `showCounter` | True/False | False | Shows the character count when MaxLength is set. |
| ErrorText | `errorText` | text | '' | Error message below the field, in red. Empty = no error. Set it when validating and clear it once the value is valid (in a flow container the field grows to show it). |
| HelperText | `helperText` | text | '' | Helper text below the field (e.g. the expected format). Empty = none. |
| PrefixIcon | `prefixIcon` | icon | (none) | Icon at the start of the field. |
| SuffixIcon | `suffixIcon` | icon | (none) | Icon at the end of the field. OnSuffixClick turns it into a button. |
| FlutterMetrics | `flutterMetrics` | True/False | False | Use Material 3 TextField dimensions and platform density. |
| Outlined | `outlined` | True/False | False | An outline around the field (Flutter's OutlineInputBorder) instead of the underline. Only with FlutterMetrics. |
| Filled | `filled` | True/False | False | A filled background in the theme colour (or the Color), like Flutter's filled. Only with FlutterMetrics. |
| BorderRadius | `borderRadius` | number | -1 | The outline's corner radius, in pixels. -1 (default) = Flutter's (4). Only with FlutterMetrics and Outlined. |
| ContentPadding | `contentPadding` | number | -1 | The inner padding, in pixels, the same on all four sides (Flutter's contentPadding). -1 (default) = Flutter's. A different side goes in ContentPaddingLeft, Top, Right or Bottom. Only with FlutterMetrics. |
| ContentPaddingLeft | `contentPaddingLeft` | number | -1 | The inner padding on this side, in pixels (like Flutter's EdgeInsets.only and symmetric). -1 (default) = ContentPadding's or, without it, Flutter's. Only with FlutterMetrics. |
| ContentPaddingTop | `contentPaddingTop` | number | -1 | The inner padding on this side, in pixels (like Flutter's EdgeInsets.only and symmetric). -1 (default) = ContentPadding's or, without it, Flutter's. Only with FlutterMetrics. |
| ContentPaddingRight | `contentPaddingRight` | number | -1 | The inner padding on this side, in pixels (like Flutter's EdgeInsets.only and symmetric). -1 (default) = ContentPadding's or, without it, Flutter's. Only with FlutterMetrics. |
| ContentPaddingBottom | `contentPaddingBottom` | number | -1 | The inner padding on this side, in pixels (like Flutter's EdgeInsets.only and symmetric). -1 (default) = ContentPadding's or, without it, Flutter's. Only with FlutterMetrics. |
| AutoSize | `autoSize` | True/False | True | Inside a flow container, the height is that of the content. When off, Height is used. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 180 × 36).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TKeyboardType`: `ktText`, `ktNumber`, `ktDecimal`, `ktEmail`, `ktUrl`, `ktPhone` (in code: `TKeyboardType.ktText`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void maskEdit1Change(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnChange | `onChange` | The user changed the text. |
| OnSubmit | `onSubmit` | The user submitted the text with Enter. |
| OnSuffixClick | `onSuffixClick` | Fires when the user taps the trailing icon. |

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
maskEdit1.labelText = 'Postcode';
maskEdit1.editMask = '0000-000';
```

