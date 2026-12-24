# TExpander

Collapsible panel: tapping the header opens or closes the content.

A collapsible panel: the header with the Caption opens and closes the content (e.g. "More options").

- On the palette: **Layout** page.
- It is a flow container: the children are laid out one after another in the order of the Structure tree (Left and Top are ignored; in the designer, dragging changes the order).
- In code, the component `Expander1` is called `expander1`.

Keywords: TExpander, Expander, collapsible, expand, collapse, ExpansionTile, accordion, TCategoryPanel, more options.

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
| Caption | `caption` | text | '' | Header text; tapping it opens or closes the panel. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| Icon | `icon` | icon | (none) | Optional icon to the left of the header text (empty = no icon). |
| Expanded | `expanded` | True/False | True | Whether the content is visible. In the designer it is always shown, so you can edit the child components. |
| Gap | `gap` | number | 8 | Space, in pixels, between the child components. |
| Padding | `padding` | number | 8 | Inner margin, in pixels, around all the child components. |
| PaddingVertical | `paddingVertical` | number | -1 | The inner margin at the top and bottom, when it differs from the sides' (Flutter's EdgeInsets.symmetric): Padding is then for the sides. -1 (the default) = the Padding. |
| PaddingTop | `paddingTop` | number | -1 | The inner margin at the top, when it differs from the bottom one (Flutter's EdgeInsets.only, e.g. top: 20, bottom: 4). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| PaddingBottom | `paddingBottom` | number | -1 | The inner margin at the bottom, when it differs from the top one (Flutter's EdgeInsets.only). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Cross-axis alignment: faStretch stretches (in a column, to the full width); faStart, faCenter, and faEnd align to the start, the center, or the end. In a column that does not stretch, a child with Align = alTop (or alBottom) still fills the width, and the others stay where this alignment puts them. |
| MaxContentWidth | `maxContentWidth` | number | 0 | Maximum width of the content. On wide screens it is centered at this width. 0 = no limit. |
| AutoSize | `autoSize` | True/False | True | The height is that of the header plus the content (opens and closes with an animation). When off, Height is used and the content scrolls. |
| BorderRadius | `borderRadius` | number | 0 | Corner radius, in pixels. 0 = square corners; 12 to 24 gives modern cards. |
| BorderColor | `borderColor` | color | clDefault | Border color. clDefault = no border. |
| BorderWidth | `borderWidth` | number | 1 | Border thickness, in pixels (only with BorderColor). |
| Elevation | `elevation` | number | 0 | Shadow under the panel. 0 = no shadow; 2 to 8 is typical. |
| Color2 | `color2` | color | clDefault | Second color: with it the background is a gradient from Color to Color2. clDefault = single color. |
| GradientAngle | `gradientAngle` | number | 90 | Gradient direction, in degrees: 0 = left to right, 90 = top to bottom. |
| GradientKind | `gradientKind` | TGradientKind | gkLinear | gkLinear: the gradient from Color to Color2 follows GradientAngle. gkRadial: it spreads in a circle from GradientCenter (Color in the middle, Color2 outside), up to GradientRadius. |
| GradientCenterX | `gradientCenterX` | number | 0 | With gkRadial, the horizontal centre: -1 = the left edge, 0 = the middle, 1 = the right edge (it can go past them). |
| GradientCenterY | `gradientCenterY` | number | 0 | With gkRadial, the vertical centre: -1 = the top, 0 = the middle, 1 = the bottom. |
| GradientRadius | `gradientRadius` | number | 0.5 | With gkRadial, the radius as a fraction of the shorter side of the box (0.5 = half; 1 = the whole side). |
| CornerArcs | `cornerArcs` | True/False | False | Two thin arcs in the top-right corner, clipped by the rounded corners (the decoration of highlight cards). |
| CornerArcColor | `cornerArcColor` | color | clDefault | The colour of the corner arcs. clDefault = the theme tertiary colour. |
| CornerArcsCorner | `cornerArcsCorner` | TArcCorner | acTopRight | The corner holding the arcs: acTopRight (the default), acTopLeft, acBottomLeft or acBottomRight. |
| CornerArcsRadius | `cornerArcsRadius` | number | 0.42 | The radius of the largest arc, as a fraction of the shorter side of the box (0.42 by default; up to 2). |
| CornerArcsWidth | `cornerArcsWidth` | number | 1.5 | The stroke width of the arcs, in pixels (1.5 by default; up to 32). |
| CornerArcsCount | `cornerArcsCount` | number | 2 | How many concentric arcs (2 by default, up to 8); each is 0.82 of the radius of the previous one. 0 = none. |
| Margin | `margin` | number | 0 | Space around the box, in pixels, inside the component's rectangle: the colour, border and shadow stay inside it. Flutter's Card has 4. In a flowing container with AutoSize, the height grows by twice that. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 320 × 160).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (in code: `TFlowAlign.faStretch`).
Values of `TGradientKind`: `gkLinear`, `gkRadial` (in code: `TGradientKind.gkLinear`).
Values of `TArcCorner`: `acTopRight`, `acTopLeft`, `acBottomLeft`, `acBottomRight` (in code: `TArcCorner.acTopRight`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void expander1Change(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnChange | `onChange` | Fires when the user opens or closes the panel (Expanded already has the new value). |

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
void expander1Change(TComponent sender) {
  label1.caption = expander1.expanded ? 'Open' : 'Closed';
}
```

