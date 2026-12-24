# Flowing layout (screens that adapt)

Keywords: responsive, adaptive, adapt, phone, mobile, tablet, computer, desktop, large font, TScrollBox, TFlowPanel, TGridPanel, TExpander, Column, Row, Wrap, gap, padding, AutoSize, alClient, MaxContentWidth, order.

## Why

In the classic containers (form, TPanel, TGroupBox) each component has a fixed `Left`/`Top`, as in
Delphi. That works in a window of known size, but on a phone the width changes, the font may be
larger and the keyboard covers half the screen. The containers on the **Layout** page solve this: the
components are placed **one after another in the order of the Structure tree**, with `Gap` between them and
`Padding` around them, and nothing overlaps.

## The containers

- **TScrollBox**: an area that scrolls vertically, with its children in a column. It is the typical phone
  screen: put a TScrollBox with `Align = alClient` on the form and everything else inside it.
  `MaxContentWidth` (e.g. 720) centers the content on wide screens, as on a web page. `OnRefresh` is
  "pull to refresh".
- **TFlowPanel**: a column (`Direction = fdColumn`) or a row (`fdRow`); with `Wrap` the children continue on
  the next row when they do not fit. In a row, a child with `Align = alClient` takes up the space that is left.
- **TGridPanel**: a grid whose number of columns changes with the width: `ColumnsPhone` (under 600 px),
  `ColumnsTablet` (under 1000 px), `ColumnsDesktop`; or `MinItemWidth` (as many columns as will
  fit). `ItemHeight = 0` makes each row as tall as its tallest card.
- **TExpander**: a collapsible panel with a header; the children are in a column and open/close with animation.

## Sizing rules

- **Width**: in a column, the children are as wide as the container (`AlignItems = faStretch`); with `faStart`,
  `faCenter` or `faEnd` they use their `Width` and snap to that side.
- **Height**: components with **AutoSize** measure their content (TLabel, text boxes with an error message,
  TMemo with AutoSize, lists, flowing containers); the others use their `Height`.
- In a **row**, text, buttons with AutoSize and chips use the width of their content, at most what is left
  (they shorten with … instead of overflowing); the icon is vertically centered on the text.
- The children's `Left`, `Top` and `Anchors` do not count.

## In the designer

Dragging a component inside a flowing container **changes the order**.
Dropping a component from the palette inserts it at the mouse position. The arrow keys move it up or down one place.

## Box look

TPanel and the flowing containers have `BorderRadius` (corners), `BorderColor`/`BorderWidth` (outline),
`Elevation` (shadow), `Color2`/`GradientAngle` (gradient). A TPanel or TFlowPanel with `OnClick` reacts like a
card (tap effect).

## Recipe: phone screen

```
Form1
└─ ScrollMain      TScrollBox  Align=alClient, Padding=16, Gap=12, MaxContentWidth=720
   ├─ LabelTitulo  TLabel      Font.Size=22, Font.Bold=True
   ├─ EditNome     TEdit       TextHint='Name'
   ├─ EditEmail    TEdit       KeyboardType=ktEmail
   ├─ RowBotoes    TFlowPanel  Direction=fdRow, Padding=0, AlignItems=faEnd
   │  ├─ BtnCancelar TButton   Style=bsText, AutoSize=True
   │  └─ BtnGuardar  TButton   Style=bsFilled, AutoSize=True
   └─ Expander1    TExpander   Caption='Optional fields', Expanded=False
      └─ MemoNotas TMemo       AutoSize=True, MaxLines=6
```

## Recipe: card grid

A TGridPanel with `MinItemWidth = 240` and, inside it, one TFlowPanel per card (`BorderRadius = 12`,
`Elevation = 2`, `Color = clSurfaceContainer`) with a TImage, a TLabel for the title and another for the text.
