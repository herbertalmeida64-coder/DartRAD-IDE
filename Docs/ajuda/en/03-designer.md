# Designing forms

Keywords: designer, place component, drop, drag, move, resize, select, multiple selection, align, grid, container, panel, menu, TMainMenu, TPageControl, tabs, copy, paste, undo.

## Placing components

- Click a component in the palette and then click the form (or inside a panel). It gets the default size.
- Click and drag on the form to place it at the size you want right away.
- **Shift** while clicking the palette keeps the component selected so you can place several in a row.
- **Double-click** in the palette puts the component straight onto the form (or into the selected container).
- Names are assigned automatically (`Button1`, `Button2`…); change them in `Name` in the inspector. Give names
  that say what the thing is (`btnGuardar`, `editEmail`): that is the name you use in code.

## Moving and resizing

- Drag to move; the handles on the corners and sides resize. The grid helps you align; **Alt** while dragging
  ignores it.
- **Arrow keys** move the selection (Ctrl+arrows: 1 pixel; Shift+arrows: resize).
- On a layer of a TLayerPanel, **Ctrl+PageUp** moves it up and **Ctrl+PageDown** moves it down one place.
- In flowing containers (TScrollBox, TFlowPanel, TGridPanel, TExpander), dragging **changes the order** instead
  of the position; the arrow keys move it up or down one place.

## Selecting

- Click to select. **Shift+click** or **Ctrl+click** adds to the selection (only components in the same
  container, as in Delphi).
- Drag on the form background to select with a rectangle. Inside a panel or another container,
  **Ctrl+drag** draws the rectangle in there (as in Delphi); if the container does not move (Align other than
  alNone, a page of a TPageControl), just drag on its background. **Ctrl+A** selects all siblings.
- With several selected: dragging moves them all, Del deletes them all, Ctrl+C/Ctrl+V copies them all, and the
  inspector shows the properties they have in common (changing one changes it in all of them).
- Clicking in the **Structure** tree also selects (useful for components that are hidden or inside others).

## Aligning

Alignment bar (above the designer) and Edit ▸ Align: left, right, centers, top, bottom, space equally, same
width/height, center in the container. The first one selected is the reference.

## Containers

- TPanel, TGroupBox, TTabSheet and the Layout containers accept other components inside them.
- **Dragging a component and dropping it inside a container** changes its container (Ctrl+Z undoes it).
  Dropping it on the form background takes it out of the container.
- Align (`alTop`, `alBottom`, `alLeft`, `alRight`, `alClient`) and Anchors work as in Delphi, on the phone too.
  For screens that change size a lot, prefer the [flowing layout](05-layout-que-flui.md).

## Layers (TLayerPanel)

**TLayerPanel** (Layout page) puts its children on top of one another, like Flutter's Stack: a background
picture with the text on top, a badge in a corner. Each child is a **layer**.

- In the **Structure**, layers are listed from top to bottom, labelled "layer N (top)" … "(bottom)". With a
  layer selected, the arrows next to its name move it up or down one place.
- On a layer, the inspector shows **LayerLeft**, **LayerTop**, **LayerRight**, **LayerBottom**,
  **LayerWidth**, **LayerHeight** and **LayerAlign** instead of Left, Top, Width, Height, Align and Anchors
  (which stay saved, so the component goes back to its place if it leaves the panel). -1 = no value.
- **Dragging** a layer only changes the edges it is pinned to: a layer pinned to the right (LayerRight)
  stays pinned to the right, without jumping. A layer with no position (all -1) stays where you drop it, with
  the size it had. Resizing by the handle changes the edge you pull, or the width and height if it is not
  pinned there.
- **Dropping** a component inside the panel (from the palette or from another container) makes it a layer
  where you drop it; taking it out of the panel gives it its Left, Top, Width and Height back.
- A layer with no position sits at the panel's **Alignment**, or at its own LayerAlign.

## Menus (TMainMenu)

Put a **TMainMenu** on the form and double-click it (or right-click ▸ Menu editor): new item, subitem,
separator, move up/down, change level. Each item has `Caption` (`&` marks the Alt letter, `-` is a
separator), `Name`, `ShortCut` (`Ctrl+S`, `Ctrl+Shift+N`, `F5`…), `Checked` and `Enabled`. As in Delphi,
**clicking a menu item in the designer creates its OnClick** and opens the code.

A **TPopupMenu** (context menu) is edited in the same editor. Then choose it in the `PopupMenu` property of each
control that should open it: right-click on a computer, long press on a phone.

**Menu on a button click.** A TButton and a TIconButton have the `DropDownMenu` property: choose a TPopupMenu
in it, and a normal tap on the button opens the menu below it, aligned to its left edge, or to its right edge if the button is in the right half of the screen (the "⋮" or "More"
button of a bar). The button's OnClick runs before the menu opens. In code, `PopupMenu1.popupAt(Button1)`
opens the menu below any control. Each item can have an icon (`Icon`), shown to the left of the text, in the
context menu and in the main menu. Sub-items still open in the same place as the menu, one level at a time,
not as a cascade to the side.

## Tabs (TPageControl)

It starts with two pages (TTabSheet); right-click ▸ **New page**. In the designer, clicking a tab switches
page. In code: `pageControl1.activePageIndex = 1` or `tabSheet2.activate()`.

Tabs start at the left, each as wide as its text. With `TabsFill` on they share the bar's width equally, like
Flutter's TabBar. `TabBarMaxWidth` (e.g. 552) limits the width of the bar and centres it on a wide screen; the
pages still use the full width.

## Navigation bar (TNavigationBar)

Right-click ▸ **New destination** adds a TNavItem (`Caption`, `Icon`, `SelectedIcon`, `Badge`). See
[Forms and navigation](06-formularios-e-navegacao.md).

## Undo and copy

Ctrl+Z / Ctrl+Y undo and redo everything you did in the designer (and what the Claude assistant did). Ctrl+C /
Ctrl+V copy components (with whatever is inside them) to another place on the form or to another form.

## Visual style

Project ▸ Project options ▸ **Material** (modern, the default) or **Classic Windows** (3D bevels like
Delphi 7: buttons, sunken boxes, grids, tabs, a block-style progress bar). It applies to the designer and to
the built application.
