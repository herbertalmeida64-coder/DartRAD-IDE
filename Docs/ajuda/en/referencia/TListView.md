# TListView

Data-bound list (TListItem items in code, or Lines in the Object Inspector).

For lists that come from data (an API, a database): fill `items` in code with `TListItem` objects. In the Object Inspector, `Lines` gives fixed items (`Title;Subtitle`).

- On the palette: **Additional** page.
- In code, the component `ListView1` is called `listView1`.

Keywords: TListView, ListView, data list, list view, ListView, ListTile, items, reorder, swipe, Dismissible.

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
| Lines | `lines` | TStrings | (empty) | Static items, one per line: Title;Subtitle. In code, listView.items = [TListItem(...)] replaces them (with icon, image, date, label, and sections). |
| EmptyText | `emptyText` | text | '' | Text shown when the list has no items. |
| Separators | `separators` | True/False | True | Thin line between the items. |
| Dense | `dense` | True/False | False | Shorter items (long lists). |
| ShowChevron | `showChevron` | True/False | True | Shows › to the right of the items when OnItemClick is assigned. |
| Reorderable | `reorderable` | True/False | False | Allows reordering the items by dragging them (by the handle on the right). No sections or separators. |
| AutoSize | `autoSize` | True/False | True | Inside a flow container, the height is that of the content. When off, Height is used. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu (size when created: 320 × 240).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void listView1ItemClick(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnItemClick | `onItemClick` | Fires when an item is tapped: itemIndex and selectedItem (with your data) tell which one. |
| OnReorder | `onReorder` | Fires after the user changes the order: the items are already in the new order; reorderFrom and reorderTo tell what moved. Save the order to your data here. |
| OnSwipeLeft | `onSwipeLeft` | On a left swipe, itemIndex and selectedItem identify the row. To remove it, update items or Lines in the handler. Otherwise the row slides back. |
| OnSwipeRight | `onSwipeRight` | On a right swipe, read itemIndex and selectedItem. Each direction is independent. Only directions with a handler accept the gesture. |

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
  listView1.items = [
    TListItem(title: 'Sunday service', subtitle: '10:30', icon: Icons.church, data: 1),
    TListItem(title: 'Bible study', subtitle: 'Wednesday, 20:00', icon: Icons.menu_book, data: 2),
  ];
}

void listView1ItemClick(TComponent sender) {
  showMessage('You chose item ${listView1.selectedItem?.data}');
}

void listView1SwipeLeft(TComponent sender) {
  // Remove the swiped row from the application list.
  listView1.items = [...listView1.items]..removeAt(listView1.itemIndex);
}
```

See also: [TBlocksView](TBlocksView.md), [TStringGrid](TStringGrid.md).

