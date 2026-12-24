# TImage

Image.

- On the palette: **Additional** page.
- In code, the component `Image1` is called `image1`.

Keywords: TImage, Image, image, picture, photo, Image.network, Image.asset, logo, avatar, CircleAvatar, zoom, InteractiveViewer.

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
| Picture | `picture` | image | '' | The image: a project file (… picks one and copies it to assets/images) or an http(s) URL. For protected images, use Application.resolveImageUrl / imageHeaders at startup. In the designer an internet image is not loaded: a placeholder shows its address, and the image appears when you run the app. |
| Stretch | `stretch` | True/False | True | Whether the image is scaled to the size of the component. |
| Proportional | `proportional` | True/False | True | With Stretch, keeps the image's aspect ratio. |
| Fit | `fit` | TImageFit | ifAuto | How the image fills the space: ifCover fills and crops the overflow (photos, covers), ifContain shows everything, ifFill stretches, ifFitWidth matches the width. ifAuto = as set by Stretch and Proportional. |
| BorderRadius | `borderRadius` | number | 0 | Corner radius of the image, in pixels. |
| Circular | `circular` | True/False | False | Crop a centered avatar to the shorter side of the box. Overrides BorderRadius. With Fit = ifAuto, fill the circle without stretching the image. |
| ZoomEnabled | `zoomEnabled` | True/False | False | Pinch or scroll to zoom, then drag the image within the crop. Gestures are disabled in the designer. |
| ErrorText | `errorText` | text | '' | Text shown when the image from the internet fails to load. Empty = a broken-image icon. |
| AutoSize | `autoSize` | True/False | False | In a flowing container, the image fills the width and its height is the one its proportions ask for, instead of Height. While the image has not arrived it takes no height. Off, it uses Height. |
| HideWhenEmpty | `hideWhenEmpty` | True/False | False | With no image to show (empty Picture, or the image failed to load), the TImage takes no space: in a flowing container its neighbours close the gap. It comes back with another image. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 105 × 105).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TImageFit`: `ifAuto`, `ifCover`, `ifContain`, `ifFill`, `ifFitWidth`, `ifNone` (in code: `TImageFit.ifAuto`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void image1Click(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnClick | `onClick` | Fires when the component is clicked. |
| OnError | `onError` | Fires when the image from the internet fails to load (e.g. to hide it or show another one). |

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
  image1.picture = 'https://picsum.photos/400/200';   // assets/… or http…; loading and error already drawn
  image1.fit = TImageFit.ifCover;
}
```

