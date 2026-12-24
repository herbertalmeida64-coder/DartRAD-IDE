# TButton

Button.

Double-clicking the button in the designer creates the `OnClick` and opens the code.

- On the palette: **Standard** page.
- In code, the component `Button1` is called `button1`.

Keywords: TButton, Button, button, ElevatedButton, FilledButton, click, tap, press.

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
| Style | `style` | TButtonStyle | bsElevated | Elevated, filled, outlined or text button. With Flutter-faithful sizing and no explicit dimensions, bsFab, bsFabSmall and bsFabLarge measure 56, 40 and 96 px. In flow, bsFab with text fits the content and is 56 px tall. In a larger box it sits at the bottom right. bsCupertino and bsCupertinoFilled use iOS buttons. Classic style uses a raised button. |
| Elevation | `elevation` | number | -1 | Resting elevation for bsFab, bsFabSmall and bsFabLarge, including the extended button. Use -1 for the theme default, 0 for no shadow or a positive value in logical pixels. |
| Icon | `icon` | icon | (none) | Material icon by name (church, menu_book, play_arrow…; also _outlined/_rounded). … opens the searchable list. |
| IconPosition | `iconPosition` | TIconPosition | ipLeft | Where the icon goes: ipLeft to the left of the text, ipRight to the right, ipTop above it. |
| AutoSize | `autoSize` | True/False | False | In a flow container, the width is that of the text and the icon (Width is ignored); in a full row, the text is shortened with … instead of being clipped. |
| DropDownMenu | `dropDownMenu` | TPopupMenu | null | The menu (a TPopupMenu on the form) that opens below the button when it is tapped. The button's OnClick runs before the menu opens. Empty = none. |
| FlutterMetrics | `flutterMetrics` | True/False | False | Flutter's button measurements (Material 3), with the platform's density as in a Flutter app with no theme of its own: on a phone, 40 px height with a 48 px touch target; on a computer, the compact density. 12 px padding (text) or 24 (filled, outlined), 64 px minimum width and rounded corners. With AutoSize it is the size of Flutter's TextButton or FilledButton; without AutoSize it fills the width and the height is Flutter's, centred. With Flutter-faithful sizing, bsElevated without Height keeps Flutter's height even at a fixed width, and with Height set and AutoSize off it is centred in that box. Off, the button is more compact and fills its box. |
| MinHeight | `minHeight` | number | 0 | With FlutterMetrics, the button's minimum visible height, in pixels (Flutter's minimumSize, e.g. Size.fromHeight(48) on a full-width button with Align = alTop). On a computer the compact density takes 8 off, as in Flutter. 0 = Material 3's (40 on a phone). |
| InTitleBar | `inTitleBar` | True/False | False | The button goes to the form's title bar, on the right (the AppBar actions), with its text and icon (Flutter's TextButton.icon, with Style = bsText), in tree order and alongside any TIconButton there; it takes no space in the body and is as large as its content. The designer draws it there. With TitleBar = False it stays in the body. |
| TitleBarSide | `titleBarSide` | TTitleBarSide | tsActions | With InTitleBar, the side of the bar: tsActions (the default) on the right, among the actions; tsLeading on the left, in place of the back button (the AppBar's leading, or the left side of the iOS bar, e.g. "Cancel"). Only one goes to the left, the first in the tree (TButton or TIconButton): the others stay among the actions. With TitleBar = False it stays in the body. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 90 × 32).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TButtonStyle`: `bsElevated`, `bsFilled`, `bsOutlined`, `bsText`, `bsFab`, `bsFabSmall`, `bsFabLarge`, `bsCupertino`, `bsCupertinoFilled` (in code: `TButtonStyle.bsElevated`).
Values of `TIconPosition`: `ipLeft`, `ipRight`, `ipTop` (in code: `TIconPosition.ipLeft`).
Values of `TTitleBarSide`: `tsActions`, `tsLeading` (in code: `TTitleBarSide.tsActions`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void button1Click(TComponent sender)`).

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
void button1Click(TComponent sender) {
  button1.enabled = false;           // avoids a double tap
  label1.caption = 'Thank you, ${edit1.text}!';
  button1.enabled = true;
}
```

