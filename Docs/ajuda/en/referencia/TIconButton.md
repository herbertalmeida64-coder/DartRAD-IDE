# TIconButton

Icon-only button (Hint = tooltip and name for screen readers).

- On the palette: **Standard** page.
- In code, the component `IconButton1` is called `iconButton1`.

Keywords: TIconButton, IconButton, icon button, IconButton.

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
| Icon | `icon` | icon | settings | Material icon by name (church, menu_book, play_arrow…; also _outlined/_rounded). … opens the searchable list. |
| Badge | `badge` | text | '' | Badge text in the corner of the icon, as in TIcon. Counts above 999 appear as 999+ without changing the saved value. Leave it empty to hide the badge. |
| InTitleBar | `inTitleBar` | True/False | False | The button goes to the form's title bar, on the right (the AppBar actions), in Structure tree order, and takes no space in the body; the designer draws it there. Only actions: the arrow or button on the left (leading) cannot be chosen. In Structure it stays where it is. If they do not fit, the title shrinks first; if they still do not fit, they overflow as in Flutter's AppBar. With TitleBar = False it stays in the body. |
| TitleBarSide | `titleBarSide` | TTitleBarSide | tsActions | With InTitleBar, the side of the bar: tsActions (the default) on the right, among the actions; tsLeading on the left, in place of the back button (the AppBar's leading, e.g. the menu that opens the drawer). Only one goes to the left: if there are more, the others stay among the actions. With TitleBar = False it stays in the body. |
| IconSize | `iconSize` | number | 24 | Icon size, in pixels. |
| Padding | `padding` | number | -1 | Padding in pixels on all four sides of the icon in Material buttons, except floating action buttons. The default -1 keeps automatic padding. Use 0 (EdgeInsets.zero) to show a 14 px icon inside a 24 px button. |
| IconColor | `iconColor` | color | clDefault | Icon color. With clDefault and bsText in the form body, the Material theme uses clOnSurfaceVariant. In the title bar, the bar supplies the default color. |
| Style | `style` | TButtonStyle | bsText | bsText shows the icon alone, bsFilled uses the primary color, bsElevated a tonal background and bsOutlined an outline. Without Width or Height in the Material form body, all four styles use a 48 by 48 px touch target and a 24 px icon by default. |
| DropDownMenu | `dropDownMenu` | TPopupMenu | null | The menu (a TPopupMenu on the form) that opens below the button when it is tapped. The button's OnClick runs before the menu opens. Empty = none. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 48 × 48).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TTitleBarSide`: `tsActions`, `tsLeading` (in code: `TTitleBarSide.tsActions`).
Values of `TButtonStyle`: `bsElevated`, `bsFilled`, `bsOutlined`, `bsText`, `bsFab`, `bsFabSmall`, `bsFabLarge`, `bsCupertino`, `bsCupertinoFilled` (in code: `TButtonStyle.bsElevated`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void iconButton1Click(TComponent sender)`).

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

