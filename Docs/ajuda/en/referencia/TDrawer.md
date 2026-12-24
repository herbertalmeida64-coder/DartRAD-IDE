# TDrawer

Side drawer: opens from the title bar menu button (like Flutter's Drawer).

- On the palette: **Layout** page.
- It is a flow container: the children are laid out one after another in the order of the Structure tree (Left and Top are ignored; in the designer, dragging changes the order).
- In code, the component `Drawer1` is called `drawer1`.

Keywords: TDrawer, Drawer.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Side | `side` | TDrawerSide | dsStart | dsStart opens at the start (the default, on the left in English). dsEnd uses endDrawer and opens at the end, on the right. The first visible drawer on each side is used. The Material app bar adds the end menu button when it has no actions. With custom actions or an iOS navigation bar, connect a button to open(). Use close() to close the drawer and isOpen to check its state. |
| Inline | `inline` | True/False | False | Show the drawer in the page body. Set Align to alClient to fill the available space. Add a TNavigationBar with Style = nbDrawer as the only child to display destinations without a second frame. Side, open and close have no effect in this mode. |
| Color | `color` | color | clDefault | Background color. clDefault uses the theme color. Theme colors (clPrimary, clSurface, clSurfaceContainer…) follow the project's primary color and light/dark mode. |
| Gap | `gap` | number | 8 | Space, in pixels, between the child components. |
| Padding | `padding` | number | 8 | Inner margin, in pixels, around all the child components. |
| PaddingVertical | `paddingVertical` | number | -1 | The inner margin at the top and bottom, when it differs from the sides' (Flutter's EdgeInsets.symmetric): Padding is then for the sides. -1 (the default) = the Padding. |
| PaddingTop | `paddingTop` | number | -1 | The inner margin at the top, when it differs from the bottom one (Flutter's EdgeInsets.only, e.g. top: 20, bottom: 4). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| PaddingBottom | `paddingBottom` | number | -1 | The inner margin at the bottom, when it differs from the top one (Flutter's EdgeInsets.only). -1 (the default) = the PaddingVertical or, without it, the Padding. |
| AlignItems | `alignItems` | TFlowAlign | faStretch | Cross-axis alignment: faStretch stretches (in a column, to the full width); faStart, faCenter, and faEnd align to the start, the center, or the end. In a column that does not stretch, a child with Align = alTop (or alBottom) still fills the width, and the others stay where this alignment puts them. |
| MaxContentWidth | `maxContentWidth` | number | 0 | Maximum width of the content. On wide screens it is centered at this width. 0 = no limit. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Visible (size when created: 304 × 480).

Values of `TDrawerSide`: `dsStart`, `dsEnd` (in code: `TDrawerSide.dsStart`).
Values of `TFlowAlign`: `faStretch`, `faStart`, `faCenter`, `faEnd` (in code: `TFlowAlign.faStretch`).

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `click()`: method, `void`. Does the same as tapping the component (runs OnClick).
- `enabled`: property, `bool`.
- `hide()`: method, `void`. Hides the component (visible = false).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `setBounds(left, top, width, height)`: method, `void`. Changes position and size in one call.
- `show()`: method, `void`. Shows the component (visible = true). On a TForm: opens the form on top of the current one.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

