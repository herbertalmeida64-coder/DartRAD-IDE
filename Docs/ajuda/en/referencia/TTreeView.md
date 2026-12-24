# TTreeView

Tree of nodes from indented text or from code (optional unit, no packages).

- On the palette: **Additional** page.
- It lives in the optional unit **tree** (`lib/rad/dartrad_tree.dart`): on save, DartRAD copies it into the project only in the projects that use it; it needs no package.
- In code, the component `TreeView1` is called `treeView1`.

Keywords: TTreeView, TreeView.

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
| Font.Weight | `fontWeight` | integer | 0 | Font weight, from 100 to 900: 400 normal, 500 medium (Material 3 titleMedium, titleSmall and label*, and button text), 600 semi-bold, 700 bold. 0 = Font.Bold decides. It wins over Font.Bold. |
| Font.LineHeight | `fontLineHeight` | number | 0 | Height of each line of text, in pixels, with the extra space split above and below (the height of Flutter's text styles: titleMedium has 24 px on a 16 px font). 0 = the font's natural height. |
| Font.LetterSpacing | `fontLetterSpacing` | number | 0 | Extra space between letters, in pixels (the letterSpacing of Flutter's text styles: Material 3 bodyLarge has 0.5, labelLarge 0.1). It can be negative. 0 = the font's own. |
| Items | `items` | TStrings | (empty) | The nodes as text: one line per node and two spaces (or a tab) of indentation per level. Up to 2000 nodes and 20 levels. In code use nodes and addNode. |
| Indent | `indent` | number | 20 | The pixels of indentation per level (8 to 64). |
| RowHeight | `rowHeight` | number | 40 | The height of each row, in pixels (24 to 96). |
| ShowLines | `showLines` | True/False | True | Shows the vertical lines that join the nodes to their parent. |
| ShowCheckBoxes | `showCheckBoxes` | True/False | False | Shows a check box before each node: checking a parent checks its children, and all children checked check the parent. |
| ExpandLevel | `expandLevel` | integer | 0 | The levels open when the tree is created: -1 = all, 0 = none, n = up to level n. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 220 × 240).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void treeView1Change(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnChange | `onChange` | Fires when the selected node changes (selectedNode, selectedPath). |
| OnExpanded | `onExpanded` | Fires when a node opens (node is the node). |
| OnCollapsed | `onCollapsed` | Fires when a node closes (node is the node). |
| OnNodeClick | `onNodeClick` | Fires when a node is tapped or Enter is pressed on it (node is the node). |
| OnCheck | `onCheck` | Fires when a node is checked or unchecked (node and node.checked). |

## In code

Besides the properties above (with the name used in code), the component has:

- `addNode(texto, {data})`: method, `TTreeNode`. Adds a top-level node and returns it. Children are added with node.addChild(text). Changing Items rebuilds the tree and loses the nodes added in code.
- `checkedNodes`: property, `List<TTreeNode>`. The nodes with the box checked.
- `className`: property, `String`. The name of the class (TButton…).
- `click()`: method, `void`. Does the same as tapping the component (runs OnClick).
- `collapseAll()`: method, `void`. Closes every node.
- `expandAll()`: method, `void`. Opens every node.
- `findNode(texto)`: method, `TTreeNode?`. Finds the first node with this text (case-insensitive); null if none.
- `hide()`: method, `void`. Hides the component (visible = false).
- `itemsProblems`: property, `List<String>`. The warnings from the last text read from Items (too many nodes or levels).
- `name`: property, `String`. The name given in the Object Inspector.
- `node`: property, `TTreeNode?`. The node of the last event (inside OnExpanded, OnCollapsed, OnNodeClick and OnCheck).
- `nodes`: property, `List<TTreeNode>`. The top-level nodes (read-only). Each TTreeNode has text, data, expanded, checked, parent, children (read-only), level, addChild(text), add(node), remove(node).
- `nodesChanged()`: method, `void`. Tells the tree its nodes changed in code (after changing the children of a node).
- `parent`: property, `TComponent?`. The container it is in.
- `removeNode(no)`: method, `void`. Removes a top-level node (and the selection, if it was in it).
- `select(no)`: method, `void`. Selects the node (opens its parents so it shows) and runs OnChange; null clears the selection.
- `selectedNode`: property, `TTreeNode?`. The selected node (null = none).
- `selectedPath`: property, `String`. The chain of texts down to the selected node, like "Fruit/Apples" (empty with no selection).
- `setBounds(left, top, width, height)`: method, `void`. Changes position and size in one call.
- `setChecked(no, valor)`: method, `void`. Checks or unchecks the node and all its children; parents end up checked only if all their children are.
- `show()`: method, `void`. Shows the component (visible = true). On a TForm: opens the form on top of the current one.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).
- `toggle(no)`: method, `void`. Opens the node if closed and closes it if open (a node without children does not change).
- `visibleNodes`: property, `List<TTreeNode>`. The nodes that show, in screen order (the children of a closed node do not count).

