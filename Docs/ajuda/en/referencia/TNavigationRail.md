# TNavigationRail

Side navigation rail with icons, labels and selection indicator.

Side navigation with at least two visible TNavItem destinations. Right-click the rail and choose New destination. Set Align to alLeft and Width to 256 for extended labels.

- On the palette: **Layout** page.
- It is a container: you can put other components inside it.
- In code, the component `NavigationRail1` is called `navigationRail1`.

Keywords: TNavigationRail, NavigationRail, navigation rail, NavigationRail, destinations, selected indicator.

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
| ItemIndex | `itemIndex` | integer | 0 | Zero-based index of the selected destination among visible items. |
| LabelType | `labelType` | TRailLabelType | rlNone | On the collapsed rail, rlNone hides all labels, rlSelected shows the selected label and rlAll shows every label. Collapsing the rail restores this setting. In older projects, RailLabels on means rlAll and off means rlNone. |
| GroupAlignment | `groupAlignment` | TRailGroupAlignment | gaTop | Aligns the group of destinations at the top (gaTop), centre (gaCenter) or bottom (gaBottom). |
| Extended | `extended` | True/False | False | Shows each label beside its icon. Without an explicit Width, the rail is 80 wide when collapsed and 256 when extended. |
| Leading | `leading` | TControl | null | Control from the same form shown before the destinations. For a floating action button, Extended switches between the icon alone and the icon with its caption. |
| Trailing | `trailing` | TControl | null | Control from the same form shown after the destinations. Clear the reference to return the control to its original position. |
| UseIndicator | `useIndicator` | True/False | True | Highlights the selected icon with a coloured background. |
| IndicatorColor | `indicatorColor` | color | clDefault | Selection indicator colour. With clDefault the theme supplies the colour. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 80 × 400).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TRailLabelType`: `rlNone`, `rlSelected`, `rlAll` (in code: `TRailLabelType.rlNone`).
Values of `TRailGroupAlignment`: `gaTop`, `gaCenter`, `gaBottom` (in code: `TRailGroupAlignment.gaTop`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void navigationRail1Change(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnChange | `onChange` | Fires when the value changes (the user types, selects, or drags). |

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
  navigationRail1.leading = button1;
  navigationRail1.trailing = label1;
}

void navigationRail1Change(TComponent sender) {
  hostMain.form = navigationRail1.itemIndex == 0 ? TFormInicio() : TFormAgenda();
}
```

See also: [TNavigationBar](TNavigationBar.md) and [TFormHost](TFormHost.md).

