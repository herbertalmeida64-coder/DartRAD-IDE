# Common properties

Keywords: Left, Top, Width, Height, Align, Anchors, Visible, Enabled, Hint, Opacity, Font, position, size, hide, disable, font, typeface.

These properties exist in almost every visual component and always work the same way. In flow containers (TScrollBox, TFlowPanel, TGridPanel, TExpander), the Left, Top and Anchors of the children are ignored: the order is what counts.

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Left | `left` | integer | 0 | Distance, in pixels, from the left edge of the container. |
| Top | `top` | integer | 0 | Distance, in pixels, from the top of the container. |
| Width | `width` | integer | (the component's) | Width in pixels. |
| Height | `height` | integer | (the component's) | Height in pixels. |
| Align | `align` | TAlign | alNone | Docks the component to one side of the container (alTop, alBottom, alLeft, alRight) or fills the remaining space (alClient). When aligned, Left and Top are ignored. |
| Anchors | `anchors` | set | [akLeft,akTop] | Sides pinned to the container when it is resized. With akLeft and akRight the component stretches horizontally; with akRight alone it follows the right edge. |
| LayerLeft | `layerLeft` | number | -1 | In a child of a TLayerPanel: the distance from the panel left edge (the Positioned left). -1 (the default) = no value. |
| LayerTop | `layerTop` | number | -1 | In a child of a TLayerPanel: the distance from the panel top (the Positioned top). -1 = no value. |
| LayerRight | `layerRight` | number | -1 | In a child of a TLayerPanel: the distance from the panel right edge (the Positioned right). With no LayerLeft or LayerWidth, the layer is pinned to the right at its own width. -1 = no value. |
| LayerBottom | `layerBottom` | number | -1 | In a child of a TLayerPanel: the distance from the panel bottom (the Positioned bottom). -1 = no value. |
| LayerWidth | `layerWidth` | number | -1 | In a child of a TLayerPanel: the layer width (the Positioned width). -1 = its own, or the one LayerLeft and LayerRight give. |
| LayerHeight | `layerHeight` | number | -1 | In a child of a TLayerPanel: the layer height (the Positioned height). -1 = its own, or the one LayerTop and LayerBottom give. |
| LayerAlign | `layerAlign` | TLayerAlign | laInherit | In a child of a TLayerPanel with no position (all Layer* at -1): where it sits in the panel (the Align). laInherit = the panel Alignment. |
| Visible | `visible` | True/False | True | Whether it appears in the app. In the designer it stays visible, dimmed. |
| Enabled | `enabled` | True/False | True | Whether it responds to the user. When off, it is grayed out and accepts no clicks or text. |
| Hint | `hint` | text | '' | Tooltip shown when the mouse hovers over the component. |
| SemanticLabel | `semanticLabel` | text | '' | What screen readers say about this component. Empty = what it shows. Set it on images, icons, and cards that are purely graphical. |
| ExcludeSemantics | `excludeSemantics` | True/False | False | Hides the component from screen readers. Turn it on for purely decorative elements (backgrounds, repeated icons, dividers). |
| Opacity | `opacity` | number | 1 | Opacity: 1 = normal, 0.7 fades it (e.g. past items), 0 = invisible but still takes up space. |
| PopupMenu | `popupMenu` | TPopupMenu | null | The context menu (a TPopupMenu on the form) that opens with a right-click or a long press on this component. Empty = none. |
| Font.Size | `fontSize` | number | 14 | Font size. |
| Font.Color | `fontColor` | color | clDefault | Font color. clDefault uses the theme color. |
| Font.Bold | `fontBold` | True/False | False | Bold text. |
| Font.Italic | `fontItalic` | True/False | False | Italic text. |
| Font.Name | `fontName` | text | '' | Font family, e.g. Fraunces. Empty = the theme font. It must be in assets/fonts (or registered in pubspec). |

Values of `TAlign`: `alNone`, `alTop`, `alBottom`, `alLeft`, `alRight`, `alClient` (in code: `label1.align = TAlign.alClient;`).

The **Color** property (background color) also exists in almost all of them; see [Colors](cores.md).
