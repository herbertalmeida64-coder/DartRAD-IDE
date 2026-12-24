# TPanel

Panel (container).

- On the palette: **Standard** page.
- It is a container: you can put other components inside it.
- In code, the component `Panel1` is called `panel1`.

Keywords: TPanel, Panel, panel, box, card, Container, Card, background.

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
| Font.Weight | `fontWeight` | integer | 0 | Font weight, from 100 to 900: 400 normal, 500 medium (Material 3 titleMedium, titleSmall and label*, and button text), 600 semi-bold, 700 bold. 0 = Font.Bold decides. It wins over Font.Bold. |
| Font.LineHeight | `fontLineHeight` | number | 0 | Height of each line of text, in pixels, with the extra space split above and below (the height of Flutter's text styles: titleMedium has 24 px on a 16 px font). 0 = the font's natural height. |
| Font.LetterSpacing | `fontLetterSpacing` | number | 0 | Extra space between letters, in pixels (the letterSpacing of Flutter's text styles: Material 3 bodyLarge has 0.5, labelLarge 0.1). It can be negative. 0 = the font's own. |
| Caption | `caption` | text | '' | Text centered in the panel. Leave empty for a plain panel. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| BevelOuter | `bevelOuter` | TBevelCut | bvRaised | Bevel of the frame: none, lowered, or raised. |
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

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 185 × 41).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TBevelCut`: `bvNone`, `bvLowered`, `bvRaised` (in code: `TBevelCut.bvNone`).
Values of `TGradientKind`: `gkLinear`, `gkRadial` (in code: `TGradientKind.gkLinear`).
Values of `TArcCorner`: `acTopRight`, `acTopLeft`, `acBottomLeft`, `acBottomRight` (in code: `TArcCorner.acTopRight`).
Values of `TImageFit`: `ifAuto`, `ifCover`, `ifContain`, `ifFill`, `ifFitWidth`, `ifNone` (in code: `TImageFit.ifAuto`).
Values of `TContentScale`: `csNone`, `csScaleDown`, `csContain`, `csFill`, `csFitWidth`, `csFitHeight`, `csCover` (in code: `TContentScale.csNone`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void panel1Click(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnClick | `onClick` | Fires when the panel is tapped. In the app the panel responds like a card. |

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

