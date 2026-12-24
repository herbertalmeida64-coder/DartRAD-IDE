# TChart

Grouped or stacked bar, line, area, or pie chart with optional gaps in Values and customizable tooltips (no packages).

**Stacked** — Stacks ckBar series in order from zero, separately for positive and negative values. Lines (ckLine) and areas (ckArea) keep their own values. ShowTooltips shows the signed total and the value of each bar series.

With **EmptyAsGap** enabled, `Mar=` leaves a gap for March. In `Mar=12;`, the first series has value 12 and the second has a gap. The legend omits missing pie slices and series with no values.

With **ShowTooltips** enabled and **TooltipFormat** set to `{x}\n{valor} visits`, the point `Jan=42` shows `Jan` on the first line and `42 visits` on the second.

- On the palette: **Additional** page.
- In code, the component `Chart1` is called `chart1`.

Keywords: TChart, Chart, stacked bars, grouped bars, series, gaps, missing values, tooltips, TooltipFormat, TooltipValueFormat.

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
| Kind | `kind` | TChartKind | ckBar | The chart type: bars (ckBar, ckHorizontalBar), line (ckLine), area (ckArea), or pie (ckPie, ckDonut). |
| Values | `values` | TStrings | (empty) | One value per line, label=value (e.g. Janeiro=12). With DataSource, LabelField and ValueField are used. |
| Title | `title` | text | '' | Title above the chart (empty = no title). |
| DataSource | `dataSource` | TDataSource | null | The TDataSource that links this control to the data. |
| LabelField | `labelField` | text | '' | With DataSource: the field with the label of each value. |
| ValueField | `valueField` | text | '' | With DataSource: the field with the number for each bar, point, or slice. |
| ShowValues | `showValues` | True/False | True | Writes the value next to each bar or point (in a pie chart, the percentage). |
| MinValueLabelPercent | `minValueLabelPercent` | number | 4.7746482927568605 | With ShowValues enabled, sets the minimum percentage for labelling a pie or donut slice. With 8, a 7% slice has no label and an 8% slice shows 8%. Accepts values from 0 to 100. The default keeps the original threshold of more than 0.3 radians (about 4.8%). |
| ShowLegend | `showLegend` | True/False | True | In a pie chart, shows the color and label of each slice alongside. |
| SeriesColor | `seriesColor` | color | clDefault | Color of the bars and the line (clDefault = the theme's primary color). A pie chart uses shades around it. |
| Series | `series` | TStrings | (empty) | One series per line: Title;field=field;kind=ckLine;dash;color=clGray. kind: ckBar, ckLine or ckArea (empty = the chart Kind); dash = dashed; field = the DataSource field (with Values, each line carries label=v1;v2 and the 1st series reads v1, the 2nd v2). Empty = a single series. Example: Planned;field=planned;kind=ckLine;dash;color=clGray |
| XAxisKind | `xAxisKind` | TChartAxisKind | akCategory | How the X labels are read: akCategory (in order), akNumber or akDate (spacing proportional to the value). |
| XAxisFormat | `xAxisFormat` | text | '' | The format of the X labels: dd/MM or MMM yyyy for dates; 0 or 0.0 for numbers. Empty = automatic. |
| YAxisMin | `yAxisMin` | text | '' | The minimum of the Y axis (a number). Empty = automatic. |
| YAxisMax | `yAxisMax` | text | '' | The maximum of the Y axis (a number). Empty = automatic. |
| YAxisFormat | `yAxisFormat` | text | '' | The format of the values on the Y axis and above the points: 0, 0.0, 0k (thousands), 0.0M (millions), $ 0. Empty = automatic. |
| YAxisWidth | `yAxisWidth` | number | 0 | Width of the Y axis in logical pixels for vertical bar, line and area charts. With 0, the chart measures its labels. Set both panels to the same width, such as 44, to align their grids even when their labels differ. Long labels are shortened to fit. |
| ReferenceLines | `referenceLines` | TStrings | (empty) | One reference line per line: h=value;Label;color=clRed;dash (horizontal, at a Y value) or v=value;Label (vertical, at an X value). On a date axis v= takes 2026-12-09 or now (today); on categories, the category label. Example: h=1250000;Contract;dash |
| LegendPosition | `legendPosition` | TLegendPosition | lpAuto | Where the legend goes: lpAuto (right for pie charts, bottom with several series), lpTop, lpBottom or lpRight. |
| PointColors | `pointColors` | TStrings | (empty) | One color per bar or slice, one per line: the color (in point order) or label=color, for example Contract A=clRed or #2e7d32. Single series only. |
| EmptyAsGap | `emptyAsGap` | True/False | False | Treats an empty field in Values as a gap. Lines and areas break at the gap. A missing bar has no segment or tooltip and adds zero to a stack. A written 0 remains a selectable point. |
| Stacked | `stacked` | True/False | False | Stacks ckBar series in order from zero, separately for positive and negative values. Lines (ckLine) and areas (ckArea) keep their own values. ShowTooltips shows the signed total and the value of each bar series. |
| ShowTooltips | `showTooltips` | True/False | False | Tapping a bar, a point or a slice shows its label and value. |
| TooltipFormat | `tooltipFormat` | text | '' | An empty format keeps the default ShowTooltips text. Use {serie} for the series name, {x} for the label, {valor} for the formatted tooltip value, and \n for a line break. On a stacked bar, {total} shows the signed sum in the same format. On other points it is empty. The inspector flags unknown markers, which appear as text. |
| TooltipValueFormat | `tooltipValueFormat` | text | '' | Currency for tooltip values and totals. Enter locale\|symbol, for example pt_PT\|€, pt_BR\|R$ or en\|$. Supported locales are pt_PT, pt_BR and en. Use a currency sign, one or two uppercase letters before $, or three uppercase letters such as EUR. An empty or invalid format uses YAxisFormat. |

It also has the [common properties](comuns.md): Left, Top, Width, Height, Align, Anchors, LayerLeft, LayerTop, LayerRight, LayerBottom, LayerWidth, LayerHeight, LayerAlign, Visible, Enabled, Hint, SemanticLabel, ExcludeSemantics, Opacity, PopupMenu, Font.Size, Font.Color, Font.Bold, Font.Italic, Font.Name (size when created: 320 × 200).

Values of `TAlignSelf`: `asAuto`, `asStart`, `asCenter`, `asEnd`, `asStretch` (in code: `TAlignSelf.asAuto`).
Values of `TFlexFit`: `ffTight`, `ffLoose` (in code: `TFlexFit.ffTight`).
Values of `TAnimationCurve`: `acLinear`, `acEase`, `acEaseIn`, `acEaseOut`, `acEaseInOut`, `acFastOutSlowIn`, `acDecelerate`, `acBounceOut`, `acElasticOut` (in code: `TAnimationCurve.acLinear`).
Values of `TChartKind`: `ckBar`, `ckHorizontalBar`, `ckLine`, `ckArea`, `ckPie`, `ckDonut` (in code: `TChartKind.ckBar`).
Values of `TChartAxisKind`: `akCategory`, `akNumber`, `akDate` (in code: `TChartAxisKind.akCategory`).
Values of `TLegendPosition`: `lpAuto`, `lpTop`, `lpBottom`, `lpRight` (in code: `TLegendPosition.lpAuto`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void chart1Click(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnClick | `onClick` | Fires when the chart is tapped. |
| OnPointClick | `onPointClick` | Fires when a bar, a point or a slice is tapped: pointSeries and pointIndex tell which one. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `click()`: method, `void`. Does the same as tapping the component (runs OnClick).
- `hide()`: method, `void`. Hides the component (visible = false).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `pointIndex`: property, `int`.
- `points`: property, `List<(String, double)>`.
- `pointSeries`: property, `int`.
- `seriesData`: property, `List<RadChartSeries>`.
- `setBounds(left, top, width, height)`: method, `void`. Changes position and size in one call.
- `show()`: method, `void`. Shows the component (visible = true). On a TForm: opens the form on top of the current one.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

