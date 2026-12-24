# TFlowPanel

Panel that lays out its children in a column, row or Material footer.

With Direction = fdRow it is a row (icon + text, buttons side by side); with fdColumn, a column.

- On the palette: **Layout** page.
- It is a flow container: the children are laid out one after another in the order of the Structure tree (Left and Top are ignored; in the designer, dragging changes the order).
- In code, the component `FlowPanel1` is called `flowPanel1`.

Keywords: TFlowPanel, FlowPanel, column, row, Column, Row, Wrap, layout, responsive, footer, persistentFooterButtons, OverflowBar.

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
| VisibleFromWidth | `visibleFromWidth` | number | 0 | The panel only shows when the window is at least this wide, in pixels; when narrower, it hides and leaves no space (like Visible = False). To show one panel in wide windows and another in narrow ones, give one VisibleFromWidth and the other VisibleUntilWidth with the same value. The width is that of the window, also in a dialog or a TFormHost, not that of the container; only in a direct child of a TLayoutBox is it the width of the box (like Flutter LayoutBuilder). In the designer the panel is always shown (in a TLayoutBox, only the branch for the current width). 0 = no limit. |
| VisibleUntilWidth | `visibleUntilWidth` | number | 0 | The panel only shows when the window is narrower than this width, in pixels; from it on, it hides and leaves no space. With VisibleFromWidth, it shows only between the two. The width is that of the window, as in VisibleFromWidth; in a direct child of a TLayoutBox, that of the box. 0 = no limit. |
| Direction | `direction` | TFlowDirection | fdColumn | fdColumn lays the components out top to bottom; fdRow, left to right. The order is that of the Structure tree: in the designer, dragging a component changes its order. |
| Wrap | `wrap` | True/False | False | When they do not fit, the components continue on the next row (or column). |
| RunGap | `runGap` | number | -1 | With Wrap, the space between the rows (or columns) that form, in pixels (Flutter's Wrap runSpacing); Gap stays between the components of each row. -1 = the same as Gap; 0 = touching. |
| Justify | `justify` | TFlowJustify | fjStart | Where the children go along the direction they flow in, when there is room to spare: fjStart at the start, fjCenter in the middle, fjEnd at the end (in a row, against the right edge, like the buttons of a dialog), fjSpaceBetween with the space shared between them. After allowing for Gap, fjSpaceAround leaves half as much extra space at each end as between two children. With fjSpaceEvenly, each end gets the same share as each interval. With Wrap, each row or column shares out its own space. It only counts when the panel is larger than its content: in a row with AutoSize that shrinks to the content, or with an alClient child, it does nothing. |
| Footer | `footer` | TFlowFooter | ffNone | Only for direct children of a Material form. ffNone keeps the panel in the body. For the first panel with ffEnd or ffCenter, the Scaffold places its visible children in tree order in the fixed footer (persistentFooterButtons), at the end of the line or in the centre. Flutter handles the safe area, divider and padding. To group actions in the footer, put another panel inside this one. With AutoSize and FlutterMetrics, Flutter measures the text of buttons without icons placed directly in the footer. On narrow screens the last action may fall outside the visible area. Check the preview at the intended width. |
| OverflowBar | `overflowBar` | True/False | False | Lays out the children in one row using Justify and Gap. If they do not fit, the Flutter OverflowBar moves all of them into one column with RunGap between them (Gap if RunGap is negative). Ignores Direction and Wrap. Off by default. |
| Gap | `gap` | number | 8 | Space, in pixels, between the child components. |
| Padding | `padding` | number | 8 | Inner margin, in pixels, around all the child components. |
| PaddingVertical | `paddingVertical` | number | -1 | The inner margin at the top and bottom, when it differs from the sides' (Flutter's EdgeInsets.symmetric): Padding is then for the sides. -1 (the default) = the Padding. |
| PaddingTop | `paddingTop` | number | -1 | The inner margin at the top, when it differs from the bottom one (Flutter's EdgeInsets.only, e.g. top: 20, bottom: 4). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| PaddingBottom | `paddingBottom` | number | -1 | The inner margin at the bottom, when it differs from the top one (Flutter's EdgeInsets.only). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Cross-axis alignment: faStretch stretches (in a column, to the full width); faStart, faCenter, and faEnd align to the start, the center, or the end. In a column that does not stretch, a child with Align = alTop (or alBottom) still fills the width, and the others stay where this alignment puts them. |
| MaxContentWidth | `maxContentWidth` | number | 0 | Maximum width of the content. On wide screens it is centered at this width. 0 = no limit. |
| MaterialCard | `materialCard` | True/False | False | Draws the panel as a Material 3 card. Defaults to a 4 px margin, elevation 1, a 12 px corner radius and zero padding. |
| MinHeight | `minHeight` | number | 0 | The panel's minimum height, in pixels, padding included (e.g. 72, a Material 3 two-line list row, or Flutter's constraints: BoxConstraints(minHeight: …)). In a row the children are centred in that height; in a column, at the top. 0 = the content height. |
| AutoSize | `autoSize` | True/False | True | In a column: the height is that of the content. In a row: the width also shrinks to the content (chips, labels); inside a column, use AlignItems faStart on the parent to keep it from stretching. |
| ContentWidth | `contentWidth` | True/False | False | For a column panel placed in a row or a Wrap (inside another TFlowPanel fdRow) or in a column that does not stretch its children: it takes the width of its widest child instead of Width (a button made of an icon and a text, a small card). The children keep their own width: AlignItems faStretch counts as faStart. A row panel already shrinks with AutoSize. |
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
| BackgroundPicture | `backgroundPicture` | image | '' | A background image, below the children (like a Stack of an image that fills and the content on top): the same source as TImage's Picture, a project image (assets/images) or an http(s) address. It stays inside the corners (BorderRadius). Empty (the default) = none. Unlike TImage: an internet image comes without the Application's headers or signed URL (for protected images, use a TImage); if it does not load, the panel keeps its colour (and the console says which); with AnimationDuration, swapping the image has no transition. |
| BackgroundFit | `backgroundFit` | TImageFit | ifCover | How the background image fills the panel, with TImage's Fit values: ifCover (the default) fills and crops the rest, ifContain shows all of it, ifFill stretches, ifFitWidth takes the width and ifNone keeps its own size. ifAuto counts as ifCover. |
| ScaleContent | `scaleContent` | TContentScale | csNone | Scales the content to the size the panel has in the window, like Flutter's FittedBox: the children stay as designed (Width × Height) and the whole grows or shrinks. csScaleDown only shrinks (what does not fit, such as a title in a narrow window); csContain scales until it fits without distortion; csFill stretches each axis; csFitWidth and csFitHeight follow one axis; csCover fills and crops. The background, border, margin and the TPanel Caption text do not scale, and in the designer the content shows unscaled. In a TFlowPanel the width is always Width (ContentWidth and a row shrinking to its content no longer apply) and, with AutoSize, the height is that of the content (an alClient child does not fill). csNone = no scaling. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 240 × 120).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TFlowDirection`: `fdColumn`, `fdRow` (in code: `TFlowDirection.fdColumn`).
Values of `TFlowJustify`: `fjStart`, `fjCenter`, `fjEnd`, `fjSpaceBetween`, `fjSpaceAround`, `fjSpaceEvenly` (in code: `TFlowJustify.fjStart`).
Values of `TFlowFooter`: `ffNone`, `ffEnd`, `ffCenter` (in code: `TFlowFooter.ffNone`).
Values of `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (in code: `TFlowAlign.faStretch`).
Values of `TGradientKind`: `gkLinear`, `gkRadial` (in code: `TGradientKind.gkLinear`).
Values of `TArcCorner`: `acTopRight`, `acTopLeft`, `acBottomLeft`, `acBottomRight` (in code: `TArcCorner.acTopRight`).
Values of `TImageFit`: `ifAuto`, `ifCover`, `ifContain`, `ifFill`, `ifFitWidth`, `ifNone` (in code: `TImageFit.ifAuto`).
Values of `TContentScale`: `csNone`, `csScaleDown`, `csContain`, `csFill`, `csFitWidth`, `csFitHeight`, `csCover` (in code: `TContentScale.csNone`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void flowPanel1Click(TComponent sender)`).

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

See also: [TScrollBox](TScrollBox.md), [TGridPanel](TGridPanel.md).

