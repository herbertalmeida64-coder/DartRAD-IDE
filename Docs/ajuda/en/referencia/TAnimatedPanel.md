# TAnimatedPanel

Panel with size, colour, opacity and content transitions.

Change Width, Height, Color, Padding, Opacity or Visible in code to animate the panel. Alignment still controls dimensions that fill the available space. To change the content, hide one child and show another. Flutter’s AnimatedSwitcher fades one out while the other fades in.

- On the palette: **Layout** page.
- It is a container: you can put other components inside it.
- In code, the component `AnimatedPanel1` is called `animatedPanel1`.

Keywords: TAnimatedPanel, AnimatedPanel, animated panel, transition, AnimatedContainer, AnimatedOpacity, AnimatedSwitcher.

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
| VisibleFromWidth | `visibleFromWidth` | number | 0 | The panel only shows when the window is at least this wide, in pixels; when narrower, it hides and leaves no space (like Visible = False). To show one panel in wide windows and another in narrow ones, give one VisibleFromWidth and the other VisibleUntilWidth with the same value. The width is that of the window, also in a dialog or a TFormHost, not that of the container; only in a direct child of a TLayoutBox is it the width of the box (like Flutter LayoutBuilder). In the designer the panel is always shown (in a TLayoutBox, only the branch for the current width). 0 = no limit. |
| VisibleUntilWidth | `visibleUntilWidth` | number | 0 | The panel only shows when the window is narrower than this width, in pixels; from it on, it hides and leaves no space. With VisibleFromWidth, it shows only between the two. The width is that of the window, as in VisibleFromWidth; in a direct child of a TLayoutBox, that of the box. 0 = no limit. |
| Duration | `duration` | integer | 300 | Transition time in milliseconds. The default is 300. Use 0 for an immediate change. |
| Curve | `curve` | TPanelCurve | pcLinear | Transition speed. Linear keeps a steady speed. EaseInOut speeds up and slows down. EaseOut and Decelerate slow down towards the end. |
| Padding | `padding` | number | 0 | Inner margin, in pixels, around all the child components. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 240 × 120).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TPanelCurve`: `pcLinear`, `pcEaseInOut`, `pcEaseOut`, `pcDecelerate` (in code: `TPanelCurve.pcLinear`).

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
void showSummary() {
  animatedPanel1.width = 320;
  animatedPanel1.padding = 16;
  titulo1.visible = false;
  resumo1.visible = true;
}
```

