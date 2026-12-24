# TPageControl

Tabs with pages (right-click: new page).

- On the palette: **Additional** page.
- It is a container: you can put other components inside it.
- In code, the component `PageControl1` is called `pageControl1`.

Keywords: TPageControl, PageControl, tabs, tab control, tabbed pages, TabBar, pages.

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
| ActivePageIndex | `activePageIndex` | integer | 0 | Selected page, starting at 0. |
| TabBarMaxWidth | `tabBarMaxWidth` | number | 0 | Maximum width of the tab bar, in pixels. In a wider component the bar is centred at this width; the pages still use the full width. 0 = the bar uses the full width. |
| TabBarMargin | `tabBarMargin` | number | 0 | Margin to the left and right of the tab bar, in pixels; the pages still use the full width. It counts before TabBarMaxWidth: with margin 20 and maximum 552, the bar is 360 wide on a 400 screen. |
| TabBarMarginTop | `tabBarMarginTop` | number | 0 | Space above the tab bar, in pixels. |
| TabBarMarginBottom | `tabBarMarginBottom` | number | 0 | Space below the tab bar, between it and the page, in pixels. |
| TabBarHeight | `tabBarHeight` | number | 28 | Tab height in pixels. Defaults to 48 with Flutter-faithful sizing and 28 when it is off or in classic style. With the icon above the text, the minimum is 72. The strip also includes the top and bottom margins. |
| TabsFill | `tabsFill` | True/False | False | Tabs share the bar's width equally, like Flutter's TabBar. When off, each tab is as wide as its text and they sit at the left. |
| TabsOnly | `tabsOnly` | True/False | False | Only the tab strip, with no page below (a Flutter TabBar without a TabBarView). Tapping a tab changes ActivePageIndex and runs OnChange; the rest is shown in code. The pages only give each tab's Caption and Icon (in the designer, components are not dropped on them). Give the component the strip's height (TabBarHeight plus the top and bottom margins). |
| TabIconPosition | `tabIconPosition` | TTabIconPosition | tipLeft | tipLeft places the icon to the left (18 px). tipTop places it above the caption (24 px), with a 10 px gap and a strip at least 72 px high. |
| TabStyle | `tabStyle` | TTabStyle | tsUnderline | How the tabs are drawn: tsUnderline underlines the chosen one; tsPill puts them in a rounded track, with the chosen one on a light pill; tsSegmented, in an outlined track, with the chosen one on the theme secondary container. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 289 × 193).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TTabIconPosition`: `tipLeft`, `tipTop` (in code: `TTabIconPosition.tipLeft`).
Values of `TTabStyle`: `tsUnderline`, `tsPill`, `tsSegmented` (in code: `TTabStyle.tsUnderline`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void pageControl1Change(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnChange | `onChange` | Fires when the page changes. |

## In code

Besides the properties above (with the name used in code), the component has:

- `activePage`: property, `TTabSheet?`.
- `className`: property, `String`. The name of the class (TButton…).
- `click()`: method, `void`. Does the same as tapping the component (runs OnClick).
- `hide()`: method, `void`. Hides the component (visible = false).
- `name`: property, `String`. The name given in the Object Inspector.
- `pages`: property, `List<TTabSheet>`.
- `parent`: property, `TComponent?`. The container it is in.
- `setBounds(left, top, width, height)`: method, `void`. Changes position and size in one call.
- `show()`: method, `void`. Shows the component (visible = true). On a TForm: opens the form on top of the current one.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
void btnSeguinteClick(TComponent sender) {
  pageControl1.activePageIndex = 1;   // or tabSheet2.activate();
}
```

