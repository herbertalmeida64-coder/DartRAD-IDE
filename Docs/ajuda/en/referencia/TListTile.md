# TListTile

Material 3 list row (title, subtitle, icons; with a check box, switch or radio).

A Material 3 list row, like Flutter's `ListTile`: title, subtitle, an icon on the left and an icon or text on the right. With `Control` it becomes a row with a check box, switch or radio (the `CheckboxListTile`, `SwitchListTile` and `RadioListTile`): tapping the row changes `Checked`. It has Flutter's heights (56, 72 or 88 px on a phone; 8 px less on a computer) and is for settings screens and fixed lists; for lists bound to data use TListView.

- On the palette: **Standard** page.
- In code, the component `ListTile1` is called `listTile1`.

Keywords: TListTile, ListTile, list row, list tile, ListTile, CheckboxListTile, SwitchListTile, RadioListTile, settings, radio.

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
| Caption | `caption` | text | '' | The row's title (the ListTile's title). |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| Subtitle | `subtitle` | text | '' | The line below, smaller and lighter (the subtitle). Empty = none. |
| Icon | `icon` | icon | (none) | The icon on the left (the leading). In rows with a check box, switch or radio it goes on the side opposite the control (Flutter's secondary). Empty = none. |
| AvatarColor | `avatarColor` | color | clDefault | A round avatar on the left (Flutter's CircleAvatar, 40 px), in place of the Icon, with this background colour. It also shows with AvatarText or AvatarImage (with the theme colour). clDefault and both empty = no avatar. |
| AvatarText | `avatarText` | text | '' | The text inside the avatar, e.g. an initial. Empty = none. |
| AvatarImage | `avatarImage` | text | '' | The avatar image: an http address or a project asset (assets/...). Empty = none. |
| AvatarIcon | `avatarIcon` | icon | (none) | An icon inside the round avatar (Flutter's CircleAvatar with an Icon). Empty = none; with AvatarText, the text wins. |
| TrailingIcon | `trailingIcon` | icon | (none) | The icon on the right (the trailing), e.g. chevron_right. Only in rows without a control. |
| TrailingText | `trailingText` | text | '' | A short text on the right, e.g. a price or a count. Only without a control and without TrailingIcon. |
| IconColor | `iconColor` | color | clDefault | Icon color. clDefault = the theme's text color. |
| Control | `control` | TTileControl | tcNone | The variant: tcNone (just the row, the ListTile), tcCheckBox (CheckboxListTile), tcSwitch (SwitchListTile) or tcRadio (RadioListTile). With a control, tapping the row changes Checked. |
| Checked | `checked` | True/False | False | The state of the check box, switch or radio. Checking a radio unchecks the others with the same GroupName in the same container. |
| GroupName | `groupName` | text | '' | Radios with the same name, in the same container, are a group: only one stays checked. Empty = alone. |
| ControlSide | `controlSide` | TTileControlSide | csAuto | Which side the control goes on: csAuto as in Flutter (check box and switch at the end, radio at the start), csLeading at the start, csTrailing at the end. |
| ThreeLine | `threeLine` | True/False | False | Three lines (88 px on a phone): the subtitle can take two. |
| Dense | `dense` | True/False | False | Flutter's dense version: 48, 64 or 76 px instead of 56, 72 or 88. |
| ContentPadding | `contentPadding` | number | -1 | The side padding, in pixels (Flutter's contentPadding): 0 puts the text and the control against the sides, as in a row inside a card that already has padding. -1 (the default) = Flutter's, 16 px. The height does not change. |
| AutoSize | `autoSize` | True/False | True | In a flowing container, the height is that of Flutter's ListTile (56, 72 or 88 px on a phone, with the platform's density). Off, it uses Height. Without Height, the Material tile measures 56 px with a title, 72 with a subtitle or 88 with ThreeLine. With Dense it measures 48, 64 or 76 px. |
| Style | `style` | TListTileStyle | lsMaterial | lsMaterial, the Material 3 ListTile; lsCupertino, the iOS row (Flutter's CupertinoListTile, with its sizes and font). With a Control (check box, switch, radio) the Material one is used. In lsCupertino, Dense, ContentPadding and ThreeLine do not apply. |
| Chevron | `chevron` | True/False | False | The iOS «open» indicator on the right (the small grey arrow), instead of TrailingIcon and TrailingText. For a row that leads to another screen; works in both styles. |
| Notched | `notched` | True/False | False | With lsCupertino, use the inset iOS row (CupertinoListTile.notched) for grouped sections. |
| LeadingColor | `leadingColor` | color | clDefault | With lsCupertino, show a square of this color on the left. clDefault keeps the avatar or icon. |
| AdditionalInfo | `additionalInfo` | text | '' | With lsCupertino, show text on the right before the chevron or icon. Works together with Chevron. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 320 × 56).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TTileControl`: `tcNone`, `tcCheckBox`, `tcSwitch`, `tcRadio` (in code: `TTileControl.tcNone`).
Values of `TTileControlSide`: `csAuto`, `csLeading`, `csTrailing` (in code: `TTileControlSide.csAuto`).
Values of `TListTileStyle`: `lsMaterial`, `lsCupertino` (in code: `TListTileStyle.lsMaterial`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void listTile1Click(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnClick | `onClick` | Fires when the component is clicked. |
| OnChange | `onChange` | Happens after a tap changes Checked (in rows with a check box, switch or radio). |
| OnTrailingClick | `onTrailingClick` | With it, TrailingIcon becomes a button: tapping the button runs this event (e.g. mark as favourite) and not the row's OnClick. |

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
// tileEscuro: Control = tcSwitch, Caption = 'Dark mode'
void tileEscuroChange(TComponent sender) {
  Application.themeMode = tileEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}

// tilePt and tileEn: Control = tcRadio, GroupName = 'language' (checking one unchecks the other)
void tileEnChange(TComponent sender) => Application.locale = const Locale('en');
```

See also: [TListView](TListView.md), [TCheckBox](TCheckBox.md), [TSwitch](TSwitch.md).

