# TScrollHeader

Header that collapses, inside a TScrollBox (SliverAppBar); its children are the actions.

Inside a TScrollBox, the header that collapses on scroll (Flutter SliverAppBar): the Caption is the title and the children are the actions, on the right. With it (or with a TScrollSection) the TScrollBox becomes a CustomScrollView, with the children in order; without them it stays as always.

- On the palette: **Layout** page.
- It is a flow container: the children are laid out one after another in the order of the Structure tree (Left and Top are ignored; in the designer, dragging changes the order).
- In code, the component `ScrollHeader1` is called `scrollHeader1`.

Keywords: TScrollHeader, ScrollHeader, header, collapse, SliverAppBar, CustomScrollView, sliver, pinned, floating, snap.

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
| Caption | `caption` | text | '' | Text shown on the component. |
| Kind | `kind` | TScrollHeaderKind | shSmall | The size of the header, like Flutter SliverAppBar: shSmall (56, the AppBar one, with the title in the bar), shMedium (opens at 112 and collapses to 64, SliverAppBar.medium) or shLarge (opens at 152 and collapses to 64, SliverAppBar.large); in medium and large the big title sits at the bottom. |
| FlexibleTitle | `flexibleTitle` | True/False | False | Places the Caption at the bottom of the header, aligned to the start (FlexibleSpaceBar). The title shrinks as the header collapses. With shSmall, set ExpandedHeight above 56 to allow room to collapse. Off by default, it keeps the title layout of the selected Kind. |
| FlexibleColor | `flexibleColor` | color | clDefault | Background colour of the FlexibleSpaceBar. Fades as the header collapses to reveal the bar Color. |
| FlexibleColor2 | `flexibleColor2` | color | clDefault | With FlexibleColor, draws a vertical gradient ending in this colour. On its own, gives a solid background. |
| BackgroundPicture | `backgroundPicture` | image | '' | Image covering the flexible space. Choose a project asset or an http(s) URL. The designer does not download remote images. |
| CollapseMode | `collapseMode` | TCollapseMode | cmParallax | As the header collapses, the background moves up a quarter of the distance with cmParallax, the full distance with cmPin and stays still with cmNone. Pinned controls the bar. |
| Pinned | `pinned` | True/False | False | While scrolling, the header stays at the top (collapsed, in medium and large). Off (the default), it scrolls away with the content. |
| Floating | `floating` | True/False | False | The header comes back as soon as you scroll up, without going to the start. |
| Snap | `snap` | True/False | False | With Floating: the header shows and hides all at once, never half-way (it also turns Floating on). |
| ExpandedHeight | `expandedHeight` | number | 0 | The height of the open header, in pixels. 0 (the default) = the Kind one: 56, 112 or 152. |
| BackButton | `backButton` | True/False | False | The back arrow left of the title, like the system Back (it asks first if the form has OnCloseQuery). It only shows when there is a screen below to go back to. Off (the default): no arrow. |
| Gap | `gap` | number | 8 | Space, in pixels, between the child components. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 320 × 112).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TScrollHeaderKind`: `shSmall`, `shMedium`, `shLarge` (in code: `TScrollHeaderKind.shSmall`).
Values of `TCollapseMode`: `cmParallax`, `cmPin`, `cmNone` (in code: `TCollapseMode.cmParallax`).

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

