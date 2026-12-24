// Inglês das ajudas das propriedades e dos eventos (as mesmas chaves de prop_help.dart).
// O teste test/l10n_core_test.dart falha se faltar alguma.
// Fields with FlutterMetrics (TEdit and TMemo): Material 3 outline, fill, corners and padding.
const _m3Outlined = "An outline around the field (Flutter's OutlineInputBorder) instead of the underline. Only "
    'with FlutterMetrics.';
const _m3Filled = "A filled background in the theme colour (or the Color), like Flutter's filled. Only with "
    'FlutterMetrics.';
const _m3Radius = "The outline's corner radius, in pixels. -1 (default) = Flutter's (4). Only with FlutterMetrics "
    'and Outlined.';
const _m3Padding = "The inner padding, in pixels, the same on all four sides (Flutter's contentPadding). -1 "
    "(default) = Flutter's. A different side goes in ContentPaddingLeft, Top, Right or Bottom. Only with "
    'FlutterMetrics.';
const _m3PaddingSide = "The inner padding on this side, in pixels (like Flutter's EdgeInsets.only and symmetric). "
    "-1 (default) = ContentPadding's or, without it, Flutter's. Only with FlutterMetrics.";

const propHelpEn = <String, String>{
  'TListSection.InsetGrouped': 'Group rows with side margins and rounded corners. When off, rows use the available width.',
  'TListSection.FormStyle': 'Look of an iOS form section: dividers from the margin, small title and note in the secondary colour, no outer margin.',
  'TListSection.Header': 'Title above the rows. Leave empty to omit it.',
  'TListSection.Footer': 'Note below the rows. Leave empty to omit it.',
  'TListSection.AutoSize': 'Fit the content in a flow container. With a fixed height, the rows can scroll.',
  'TImage.Circular': 'Crop a centered avatar to the shorter side of the box. Overrides BorderRadius. With Fit = ifAuto, fill the circle without stretching the image.',
  'TImage.ZoomEnabled': 'Pinch or scroll to zoom, then drag the image within the crop. Gestures are disabled in the designer.',
  'TTrackBar.RangeMode': 'Show two thumbs to select a range between Min and Max. Dragging updates both Position and EndPosition before OnChange fires.',
  'TTrackBar.EndPosition': 'Upper end of the range. Both values are shown in order within the scale. With RangeMode off, only Position is used.',
  'TDBImage.DataField': 'A binary image field (BLOB). Accepts Uint8List or a list of bytes. Text, paths and URLs are ignored.',
  'TDBImage.AutoSize': 'In a flow container, keep the proportions of the image.',
  'TDBRadioGroup.Values': 'One stored value per option. If a line is missing, the corresponding Items text is used. A null or unknown field leaves all options clear.',
  'TDBRadioGroup.OnClick': 'Runs after the selection has been written to the current record.',
  'TDBDateEdit.DataField': 'Date field in YYYY-MM-DD format or a DateTime. Clearing the date stores null.',
  'TDBDateEdit.OnChange': 'Fires after the user picks or clears the date in the current record.',
  'Name': 'Component name. In code it is the field with a lowercase first letter (Button1 → button1).',
  'Left': 'Distance, in pixels, from the left edge of the container.',
  'TRating.StarCount': 'Number of stars, from 1 to 10.',
  'TRating.Value': 'Number of filled stars. Zero clears the rating.',
  'TRating.ReadOnly': 'Prevents user changes.',
  'TRating.StarColor': 'Colour of filled stars.',
  'Top': 'Distance, in pixels, from the top of the container.',
  'Width': 'Width in pixels.',
  'Height': 'Height in pixels.',
  'Align':
      'Docks the component to one side of the container (alTop, alBottom, alLeft, alRight) or fills '
      'the remaining space (alClient). When aligned, Left and Top are ignored.',
  'Anchors':
      'Sides pinned to the container when it is resized. With akLeft and akRight the component '
      'stretches horizontally; with akRight alone it follows the right edge.',
  'Anchors.akLeft': 'Pins to the left edge of the container.',
  'Anchors.akTop': 'Pins to the top of the container.',
  'Anchors.akRight': 'Pins to the right edge: the component follows it (or stretches, with akLeft).',
  'Anchors.akBottom': 'Pins to the bottom: the component follows it (or stretches, with akTop).',
  'Visible': 'Whether it appears in the app. In the designer it stays visible, dimmed.',
  'Enabled': 'Whether it responds to the user. When off, it is grayed out and accepts no clicks or text.',
  'Hint': 'Tooltip shown when the mouse hovers over the component.',
  'Color':
      'Background color. clDefault uses the theme color. Theme colors (clPrimary, clSurface, '
      "clSurfaceContainer…) follow the project's primary color and light/dark mode.",
  'CaptionKey':
      'Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), '
      'shows the text in the current language; Caption is the fallback and is what the designer shows.',
  'Font': 'Component font: size, color, and bold.',
  'Font.Size': 'Font size.',
  'Font.Color': 'Font color. clDefault uses the theme color.',
  'BackgroundPicture': 'A background image, below the children (like a Stack of an image that fills and the '
      "content on top): the same source as TImage's Picture, a project image (assets/images) or an http(s) address. "
      'It stays inside the corners (BorderRadius). Empty (the default) = none. Unlike TImage: an internet image '
      "comes without the Application's headers or signed URL (for protected images, use a TImage); if it does "
      'not load, the panel keeps its colour (and the console says which); with AnimationDuration, swapping the '
      'image has no transition.',
  'BackgroundFit': "How the background image fills the panel, with TImage's Fit values: ifCover (the default) "
      'fills and crops the rest, ifContain shows all of it, ifFill stretches, ifFitWidth takes the width and ifNone '
      'keeps its own size. ifAuto counts as ifCover.',
  'Margin':
      "Space around the box, in pixels, inside the component's rectangle: the colour, border and shadow stay "
      "inside it. Flutter's Card has 4. In a flowing container with AutoSize, the height grows by twice that.",
  'Font.Bold': 'Bold text.',
  'Font.Weight':
      'Font weight, from 100 to 900: 400 normal, 500 medium (Material 3 titleMedium, titleSmall and label*, '
      'and button text), 600 semi-bold, 700 bold. 0 = Font.Bold decides. It wins over Font.Bold.',
  'Font.Italic': 'Italic text.',
  'Font.LineHeight':
      'Height of each line of text, in pixels, with the extra space split above and below (the height of '
      "Flutter's text styles: titleMedium has 24 px on a 16 px font). 0 = the font's natural height.",
  'Font.LetterSpacing':
      "Extra space between letters, in pixels (the letterSpacing of Flutter's text styles: Material 3 bodyLarge "
      "has 0.5, labelLarge 0.1). It can be negative. 0 = the font's own.",
  'TLabel.TextScaleFactor': 'Text scale for this label only. Leave blank to follow the system scale '
      '(MediaQuery), including accessibility preferences. To override it, enter a number greater than 0 '
      'and at most 10. Use 1 to keep the font size or 2 to double it.',
  'TStatusBar.Panels': 'One message per line. Panels share the available width.',
  'TLabel.ParentFont':
      "Like the VCL's ParentFont: the font comes from the surrounding widget (Flutter's DefaultTextStyle, "
      'e.g. the title of a ListTile or of a bar). The font parts written on the label (a Font.Size other '
      'than 14, Font.Color, Font.Bold, Font.Weight, Font.Italic, Font.Name, the line height and the letter '
      'spacing) still win. A value equal to the default counts as not written: with ParentFont you cannot '
      'force size 14, nor normal weight, nor remove the surrounding italic. False (the default): its own '
      'font, as always.',
  'THeaderControl.Sections': 'Section titles.',
  'THeaderControl.SectionWidth': 'Initial width of each section in pixels.',
  'THeaderControl.Resizable': 'Allows the user to drag dividers.',
  'TIcon.Badge': 'Text of the badge in the upper-right corner of the icon, for example 12 for twelve unread notifications. Uses the theme colour and size, like the TNavItem badge. An empty value displays the icon alone.',
  'TIconButton.Padding': 'Padding in pixels on all four sides of the icon in Material buttons, except floating action buttons. '
      'The default -1 keeps automatic padding. Use 0 (EdgeInsets.zero) to show a 14 px icon inside a 24 px button.',
  'TPageScroller.Direction': 'fdRow scrolls a row and fdColumn scrolls a column.',
  'TPageScroller.Gap': 'Space between controls.',
  'TPageScroller.Padding': 'Padding inside the strip.',
  'TPageScroller.Step': 'Pixels per click. Zero moves one visible page at a time.',
  'TIconButton.Badge': 'Badge text in the corner of the icon, as in TIcon. Counts above 999 appear as 999+ without changing the saved value. Leave it empty to hide the badge.',
  'TIcon.ParentFont':
      "Like the VCL's ParentFont: the size and colour come from the surrounding widget (Flutter's "
      'IconTheme, e.g. in a ListTile or a bar). An IconSize other than 24 and a written IconColor still '
      'win (with ParentFont you cannot force size 24). False (the default): its own size, as always.',
  'TLabel.MaxLines':
      "At most this many lines, with an ellipsis at the end when the text does not fit (Flutter's maxLines, e.g. "
      '2 in a preview). With more than one, the text wraps even without WordWrap. 0 = no limit.',
  'Font.Name':
      'Font family, e.g. Fraunces. Empty = the theme font. It must be in assets/fonts '
      '(or registered in pubspec).',
  'Caption': 'Text shown on the component.',
  'TForm.Caption': "Title of the window and of the app's title bar.",
  'TSplitter.MinSize': 'Minimum neighbour size in pixels.',
  'TSplitter.MaxSize': 'Maximum size in pixels. Zero uses the available space.',
  'TPanel.Caption': 'Text centered in the panel. Leave empty for a plain panel.',
  'TGroupBox.Caption': 'Title of the box.',
  'TRadioGroup.Caption': 'Title of the options box.',
  'TTabSheet.Caption': 'Tab text.',
  'TMenuItem.Caption': "Item text. & before a letter marks the Alt key; '-' makes a separator.",
  'TMenuItem.Subtitle': 'Second line in a TPopupMenu. Leave empty to show only the title.',
  'TMenuItem.ItemHeight': 'Minimum row height in a TPopupMenu, in pixels. The row grows if the text needs more room.',
  'TMenuItem.IconSize': 'Icon size in a TPopupMenu. Zero uses 18 px for the icon and 16 px for the check mark.',
  'TMenuItem.IconGap': 'Gap in pixels between the icon and title in a TPopupMenu. Zero removes the gap. A value of -1 reserves a column of at least 24 px even without an icon.',
  'TMenuItem.Font.Size': 'Title font size in a TPopupMenu. Zero uses the theme size.',
  'Alignment': 'Horizontal text alignment: left, center, or right.',
  'Layout': 'Vertical text alignment: top, middle, or bottom.',
  'WordWrap': 'Whether the text wraps when it does not fit the width.',
  'TNavigationRail.ItemIndex': 'Zero-based index of the selected destination among visible items.',
  'TNavigationRail.Leading': 'Control from the same form shown before the destinations. '
      'For a floating action button, Extended switches between the icon alone and the icon with its caption.',
  'TNavigationRail.Trailing': 'Control from the same form shown after the destinations. '
      'Clear the reference to return the control to its original position.',
  'TNavigationRail.LabelType': 'On the collapsed rail, rlNone hides all labels, rlSelected shows the selected label and rlAll shows every label. Collapsing the rail restores this setting. In older projects, RailLabels on means rlAll and off means rlNone.',
  'TNavigationRail.GroupAlignment': 'Aligns the group of destinations at the top (gaTop), centre (gaCenter) or bottom (gaBottom).',
  'TNavigationRail.Extended': 'Shows each label beside its icon. Without an explicit Width, the rail is 80 wide when collapsed and 256 when extended.',
  'TNavigationRail.UseIndicator': 'Highlights the selected icon with a coloured background.',
  'TNavigationRail.IndicatorColor': 'Selection indicator colour. With clDefault the theme supplies the colour.',
  'TNavigationRail.OnChange': 'Fires after the chosen destination’s OnClick. ItemIndex already holds the new index.',
  'TNavigationBar.Style': 'nbBar is the Material 3 bottom bar (NavigationBar). With Flutter sizing enabled in '
      'the project and Height unset, it is 80 px high. nbRail is the side rail (NavigationRail, 80 px wide) '
      'and nbDrawer is the drawer list (NavigationDrawer). All use TNavItem, ItemIndex and OnChange.',
  'TNavigationBar.RailLabels': 'In nbRail, the labels of all destinations under the icons. Off, only the icons.',
  'TNavigationBar.Header': 'In nbDrawer, the title above the destinations, with a 16 margin around it.',
  'TListTile.Style':
      'lsMaterial, the Material 3 ListTile; lsCupertino, the iOS row (Flutter\'s CupertinoListTile, with '
      'its sizes and font). With a Control (check box, switch, radio) the Material one is used. '
      'In lsCupertino, Dense, ContentPadding and ThreeLine do not apply.',
  'TListTile.Notched': 'With lsCupertino, use the inset iOS row (CupertinoListTile.notched) for grouped sections.',
  'TListTile.LeadingColor': 'With lsCupertino, show a square of this color on the left. clDefault keeps the avatar or icon.',
  'TListTile.AdditionalInfo': 'With lsCupertino, show text on the right before the chevron or icon. Works together with Chevron.',
  'TListTile.Chevron':
      'The iOS «open» indicator on the right (the small grey arrow), instead of TrailingIcon and '
      'TrailingText. For a row that leads to another screen; works in both styles.',
  'TButton.Elevation': 'Resting elevation for bsFab, bsFabSmall and bsFabLarge, including the extended button. Use -1 for the theme default, 0 for no shadow or a positive value in logical pixels.',
  'TButton.Style': 'Elevated, filled, outlined or text button. With Flutter-faithful sizing and no explicit dimensions, bsFab, bsFabSmall and bsFabLarge measure 56, 40 and 96 px. In flow, bsFab with text fits the content and is 56 px tall. In a larger box it sits at the bottom right. bsCupertino and bsCupertinoFilled use iOS buttons. Classic style uses a raised button.',
  'Text': 'Text typed in the box.',
  'TextHint': 'Placeholder text, dimmed, shown while the box is empty.',
  'Password': 'Hides what is typed (passwords).',
  'ReadOnly': 'Shows the text but does not allow changing it.',
  'MaxLength': 'Maximum number of characters (0 = no limit).',
  'Lines': 'Initial lines of text. In code: memo1.lines.add(...).',
  'Checked': 'Whether it is on or checked.',
  'Items': 'List of options, one per line. In code: items.add(...), items.clear().',
  'ItemIndex': 'Position of the selected item, starting at 0 (-1 = none).',
  'BevelOuter': 'Bevel of the frame: none, lowered, or raised.',
  'Columns': 'Number of columns the options are laid out in.',
  'TTrackBar.Position': 'Current value, between Min and Max. With Flutter sizing enabled in the project and Height '
      'unset, the Material touch area is 48 px high. The Flutter theme sets the track and thumb sizes.',
  'Position': 'Current value, between Min and Max.',
  'Min': 'Minimum value.',
  'Max': 'Maximum value.',
  'Picture': "Image to show. It is copied to the project's assets/images folder.",
  'Stretch': 'Whether the image is scaled to the size of the component.',
  'Proportional': "With Stretch, keeps the image's aspect ratio.",
  'Interval': 'Milliseconds between OnTimer events (1000 = one second).',
  'TTextos.Lang': 'The language of the translations, by its code: en, es, fr… The texts apply when '
      'Application.locale is this language. There can be one TTextos per language.',
  'TTextos.Items': 'The texts used in code, one per line: text=translation (the text as it is in the code; '
      "after the first \"=\", the translation). In code, TTextos.tr(\"Cliente gravado.\") and TTextos.trf(\"{0} clientes\", [n]). The "
      'design texts (Caption, Hint…) are translated in the inspector.',
  'TActionList.Items': 'One Name=Shortcut per line, for example Save=Ctrl+S. A name alone creates an action without a shortcut.',
  'TActionList.Enabled': 'Enables actions and shortcuts for this list.',
  'TTimer.Enabled': 'Whether the timer is running.',
  'ActivePageIndex': 'Selected page, starting at 0.',
  'TabBarMaxWidth':
      'Maximum width of the tab bar, in pixels. In a wider component the bar is centred at this '
      'width; the pages still use the full width. 0 = the bar uses the full width.',
  'TabBarMargin':
      'Margin to the left and right of the tab bar, in pixels; the pages still use the full width. It '
      'counts before TabBarMaxWidth: with margin 20 and maximum 552, the bar is 360 wide on a 400 screen.',
  'TabBarMarginTop': 'Space above the tab bar, in pixels.',
  'TabBarMarginBottom': 'Space below the tab bar, between it and the page, in pixels.',
  'TabBarHeight': 'Tab height in pixels. Defaults to 48 with Flutter-faithful sizing and 28 when it is off or in classic style. With the icon above the text, the minimum is 72. The strip also includes the top and bottom margins.',
  'TImage.AutoSize':
      'In a flowing container, the image fills the width and its height is the one its proportions ask '
      'for, instead of Height. While the image has not arrived it takes no height. Off, it uses Height.',
  'HideWhenEmpty':
      'With no image to show (empty Picture, or the image failed to load), the TImage takes no space: '
      'in a flowing container its neighbours close the gap. It comes back with another image.',
  'TabsFill':
      "Tabs share the bar's width equally, like Flutter's TabBar. When off, each tab is as wide as "
      'its text and they sit at the left.',
  'Horizontal':
      'Scrolls sideways instead of down (a Flutter SingleChildScrollView with '
      'scrollDirection: Axis.horizontal): the children sit in a row, each with its own width, and '
      'in a flowing container the height is that of the content. For a row of buttons or a table '
      'wider than the screen. Ignored with sections (TScrollHeader, TScrollSection).',
  'TabsOnly':
      'Only the tab strip, with no page below (a Flutter TabBar without a TabBarView). Tapping a tab '
      'changes ActivePageIndex and runs OnChange; the rest is shown in code. The pages only give each '
      "tab's Caption and Icon (in the designer, components are not dropped on them). Give the component "
      "the strip's height (TabBarHeight plus the top and bottom margins).",
  'ColCount': 'Number of columns in the grid.',
  'RowCount': 'Number of rows in the grid.',
  'FixedCols': 'Header columns, on the left (cannot be selected).',
  'FixedRows': 'Header rows, at the top (cannot be selected).',
  'DefaultColWidth': 'Width of each column, in pixels.',
  'DefaultRowHeight': 'Height of each row, in pixels.',
  'Editing': 'Allows typing in the cells.',
  'Rows':
      "Grid contents: one line per row, cells separated by ';'. "
      'In code: cell(c, r) and setCell(c, r, text).',
  'ShortCut': 'Keyboard shortcut for the item, for example Ctrl+S, Ctrl+Shift+N, or F5.',
  'TForm.Width': 'Width of the form area, excluding the window borders.',
  'TForm.Height': 'Height of the form area, excluding the title bar and the menu.',
  'TForm.Color': "Background color of the form. clDefault uses the color of the project's style.",
  'TitleBar': 'Shows the bar with the Caption at the top of the app.',
  'AutoScroll': 'If the screen is shorter than the form (phones), allows scrolling.',
  // Aspeto de caixa (TPanel e contentores que fluem)
  'BorderRadius': 'Corner radius, in pixels. 0 = square corners; 12 to 24 gives modern cards.',
  'BorderColor': 'Border color. clDefault = no border.',
  'BorderWidth': 'Border thickness, in pixels (only with BorderColor).',
  'Elevation': 'Shadow under the panel. 0 = no shadow; 2 to 8 is typical.',
  'Color2': 'Second color: with it the background is a gradient from Color to Color2. clDefault = single color.',
  'GradientAngle': 'Gradient direction, in degrees: 0 = left to right, 90 = top to bottom.',
  'TTabSheet.IconSize': 'Tab icon size in pixels. Zero uses the size for TabIconPosition.',
  'TStepper.Items': 'Step titles.',
  'TStepper.Descriptions': 'Instructions in step order.',
  'TStepper.ItemIndex': 'Zero-based current step.',
  'TPageControl.TabIconPosition': 'tipLeft places the icon to the left (18 px). tipTop places it above the caption (24 px), with a 10 px gap and a strip at least 72 px high.',
  'TPageControl.TabStyle': 'How the tabs are drawn: tsUnderline underlines the chosen one; tsPill puts them in a rounded track, with the chosen one on a light pill; tsSegmented, in an outlined track, with the chosen one on the theme secondary container.',
  'GradientKind': 'gkLinear: the gradient from Color to Color2 follows GradientAngle. gkRadial: it spreads in a circle from GradientCenter (Color in the middle, Color2 outside), up to GradientRadius.',
  'GradientCenterX': 'With gkRadial, the horizontal centre: -1 = the left edge, 0 = the middle, 1 = the right edge (it can go past them).',
  'GradientCenterY': 'With gkRadial, the vertical centre: -1 = the top, 0 = the middle, 1 = the bottom.',
  'GradientRadius': 'With gkRadial, the radius as a fraction of the shorter side of the box (0.5 = half; 1 = the whole side).',
  'CornerArcs': 'Two thin arcs in the top-right corner, clipped by the rounded corners (the decoration of highlight cards).',
  'CornerArcColor': 'The colour of the corner arcs. clDefault = the theme tertiary colour.',
  'CornerArcsCorner': 'The corner holding the arcs: acTopRight (the default), acTopLeft, acBottomLeft or acBottomRight.',
  'CornerArcsRadius': 'The radius of the largest arc, as a fraction of the shorter side of the box (0.42 by default; up to 2).',
  'CornerArcsWidth': 'The stroke width of the arcs, in pixels (1.5 by default; up to 32).',
  'CornerArcsCount': 'How many concentric arcs (2 by default, up to 8); each is 0.82 of the radius of the previous one. 0 = none.',
  // Contentores que fluem
  'Gap': 'Space, in pixels, between the child components.',
  'Padding': 'Inner margin, in pixels, around all the child components.',
  'PaddingVertical': "The inner margin at the top and bottom, when it differs from the sides' (Flutter's "
      'EdgeInsets.symmetric): Padding is then for the sides. -1 (the default) = the Padding.',
  'TToolBar.Vertical': 'Stacks commands from top to bottom.',
  'TToolBar.Gap': 'Space between commands.',
  'TToolBar.Padding': 'Padding inside the toolbar.',
  'TFlowPanel.Footer':
      'Only for direct children of a Material form. ffNone keeps the panel in the body. For the first panel '
      'with ffEnd or ffCenter, the Scaffold places its visible children in tree order in the fixed footer '
      '(persistentFooterButtons), at the end of the line or in the centre. Flutter handles the safe area, '
      'divider and padding. To group actions in the footer, put another panel inside this one. '
      'With AutoSize and FlutterMetrics, Flutter measures the text of buttons without icons placed directly in the footer. On narrow screens the last action may fall outside the visible area. Check the preview at the intended width.',
  'TFlowPanel.OverflowBar':
      'Lays out the children in one row using Justify and Gap. If they do not fit, the Flutter OverflowBar '
      'moves all of them into one column with RunGap between them (Gap if RunGap is negative). '
      'Ignores Direction and Wrap. Off by default.',
  'TFlowPanel.MaterialCard': 'Draws the panel as a Material 3 card. Defaults to a 4 px margin, elevation 1, a 12 px corner radius and zero padding.',
  'TFlowPanel.MinHeight':
      "The panel's minimum height, in pixels, padding included (e.g. 72, a Material 3 two-line list row, or "
      "Flutter's constraints: BoxConstraints(minHeight: …)). In a row the children are centred in that height; in "
      'a column, at the top. 0 = the content height.',
  'PaddingTop':
      "The inner margin at the top, when it differs from the bottom one (Flutter's EdgeInsets.only, e.g. "
      'top: 20, bottom: 4). -1 (the default) = the PaddingVertical or, without it, the Padding.',
  'PaddingBottom':
      "The inner margin at the bottom, when it differs from the top one (Flutter's EdgeInsets.only). -1 (the "
      'default) = the PaddingVertical or, without it, the Padding.',
  'Flex':
      'Inside a row, or a column with a height (TFlowPanel without AutoSize), the share of the leftover space '
      'this component takes, like the flex of Flutter Flexible and Expanded: two children with 1 and 2 split '
      'the rest in thirds. It wins over alClient. 0 (the default) = no share. It does not count in a column '
      'that grows with its content (inside something that scrolls) nor with Wrap.',
  'TAnimatedPanel.Duration': 'Transition time in milliseconds. The default is 300. Use 0 for an immediate change.',
  'TAnimatedPanel.Curve': 'Transition speed. Linear keeps a steady speed. EaseInOut speeds up and slows down. '
      'EaseOut and Decelerate slow down towards the end.',
  'AnimationDuration':
      'Duration, in milliseconds, of the changes that animate, like the duration of Flutter\'s Animated… '
      'widgets: Opacity (AnimatedOpacity) and, on panels, the colour, corners, border, shadow and Margin '
      '(AnimatedContainer). 0 = they change at once. The designer does not animate. Visible and Enabled '
      'do not animate. Set it at design time: turned on or off while the app runs, the control is '
      'rebuilt (a field inside loses focus). Each control with it gets its own drawing layer: use it on '
      'the ones that change, not on all.',
  'AnimationCurve':
      'The curve of the AnimationDuration animations (the curve of the Animated… widgets): acLinear (the '
      'default), acEase, acEaseIn, acEaseOut, acEaseInOut, acFastOutSlowIn, acDecelerate, acBounceOut, '
      'acElasticOut.',
  'FlexFit':
      'With Flex: ffTight (the default) fills the whole share, like Expanded; ffLoose keeps its own size '
      '(Width or Height), at most the share, like Flexible with a loose fit.',
  'WidthFactor':
      'Inside a row or column (TFlowPanel, TScrollBox), the width as a fraction of what the container gives, '
      'like the widthFactor of Flutter FractionallySizedBox: 0.5 = half, against the start. 0 (the default) = '
      'the Width. In a row it only counts with Flex (the share it takes is bounded).',
  'LayerLeft':
      'In a child of a TLayerPanel: the distance from the panel left edge (the Positioned left). -1 (the default) = no value.',
  'LayerTop':
      'In a child of a TLayerPanel: the distance from the panel top (the Positioned top). -1 = no value.',
  'LayerRight':
      'In a child of a TLayerPanel: the distance from the panel right edge (the Positioned right). With no LayerLeft or LayerWidth, the layer is pinned to the right at its own width. -1 = no value.',
  'LayerBottom':
      'In a child of a TLayerPanel: the distance from the panel bottom (the Positioned bottom). -1 = no value.',
  'LayerWidth':
      'In a child of a TLayerPanel: the layer width (the Positioned width). -1 = its own, or the one LayerLeft and LayerRight give.',
  'LayerHeight':
      'In a child of a TLayerPanel: the layer height (the Positioned height). -1 = its own, or the one LayerTop and LayerBottom give.',
  'LayerAlign':
      'In a child of a TLayerPanel with no position (all Layer* at -1): where it sits in the panel (the Align). laInherit = the panel Alignment.',
  'TLayerPanel.Alignment':
      'Where the layers with no position sit (the Stack alignment). laInherit = laTopLeft.',
  'TLayerPanel.Fit':
      'The size of the layers with no position: lfLoose each its own; lfExpand fill the panel (the StackFit).',
  'ClipLayers':
      'Clips what goes outside the panel (the Stack clipBehavior). Off, a badge can stick out over the edge.',
  'Slot':
      "Inside a structured TWidgetHost: the branch this component fills, one of the host Slots (the outer "
      "widget argument: 'title', 'leading'…; ending in [] is a list, 'actions[]'). Several children in the "
      'same branch go in a column, in order. Empty (the default): it goes in the host child/children.',
  'HeightFactor':
      'Like WidthFactor, for the height (the heightFactor of FractionallySizedBox): in a column it only counts '
      'with Flex; in a row, it is a fraction of the row height. 0 (the default) = the Height.',
  'AlignSelf':
      'Inside a row or column (TFlowPanel, TScrollBox), the alignment of this component on the other axis, '
      'apart from the container AlignItems: in a column, asStart to the left, asCenter in the middle, asEnd '
      'to the right and asStretch the full width; in a row, at the top, in the middle, at the bottom or the '
      'height of the row (with AutoSize, that of the tallest child). asAuto (the default) follows AlignItems. '
      'It does not apply in a Wrap, in a panel with ContentWidth, or outside a flow container.',
  'AlignItems':
      'Cross-axis alignment: faStretch stretches (in a column, to the full width); '
      'faStart, faCenter, and faEnd align to the start, the center, or the end. In a column that does not '
      'stretch, a child with Align = alTop (or alBottom) still fills the width, and the others stay where '
      'this alignment puts them.',
  'ScaleContent':
      'Scales the content to the size the panel has in the window, like Flutter\'s FittedBox: the children '
      'stay as designed (Width × Height) and the whole grows or shrinks. csScaleDown only shrinks (what does '
      'not fit, such as a title in a narrow window); csContain scales until it fits without distortion; '
      'csFill stretches each axis; csFitWidth and csFitHeight follow one axis; csCover fills and crops. The '
      'background, border, margin and the TPanel Caption text do not scale, and in the designer the content '
      'shows unscaled. In a TFlowPanel the width is always Width (ContentWidth and a row shrinking to its '
      'content no longer apply) and, with AutoSize, the height is that of the content (an alClient child does '
      'not fill). csNone = no scaling.',
  'TDrawer.Width':
      'Drawer width in pixels (304 by default). In the designer the drawer is visible in place to edit its '
      'content. Without Inline it stays outside the form body. With dsStart, a back button or a tsLeading '
      'button replaces the automatic menu button. An edge swipe also opens the drawer. Dialogs have no '
      'drawers.',
  'TDrawer.Inline': 'Show the drawer in the page body. Set Align to alClient to fill the available space. Add a TNavigationBar with Style = nbDrawer as the only child to display destinations without a second frame. Side, open and close have no effect in this mode.',
  'TDrawer.Side':
      'dsStart opens at the start (the default, on the left in English). dsEnd uses endDrawer and opens at '
      'the end, on the right. The first visible drawer on each side is used. The Material app bar adds the '
      'end menu button when it has no actions. With custom actions or an iOS navigation bar, connect a '
      'button to open(). Use close() to close the drawer and isOpen to check its state.',
  'MaxContentWidth':
      'Maximum width of the content. On wide screens it is centered at this width. '
      '0 = no limit.',
  'VisibleFromWidth':
      'The panel only shows when the window is at least this wide, in pixels; when narrower, it hides and '
      'leaves no space (like Visible = False). To show one panel in wide windows and another in narrow '
      'ones, give one VisibleFromWidth and the other VisibleUntilWidth with the same value. The width is '
      'that of the window, also in a dialog or a TFormHost, not that of the container; only in a direct '
      'child of a TLayoutBox is it the width of the box (like Flutter LayoutBuilder). In the designer the '
      'panel is always shown (in a TLayoutBox, only the branch for the current width). 0 = no limit.',
  'VisibleUntilWidth':
      'The panel only shows when the window is narrower than this width, in pixels; from it on, it hides '
      'and leaves no space. With VisibleFromWidth, it shows only between the two. The width is that of '
      'the window, as in VisibleFromWidth; in a direct child of a TLayoutBox, that of the box. 0 = no limit.',
  'AutoSize': 'Inside a flow container, the height is that of the content. When off, Height is used.',
  'TLabel.AutoSize':
      'Inside a flow container (TFlowPanel, TGridPanel, TScrollBox), the height '
      'is that of the text (turn on WordWrap to wrap lines). In other containers Height applies.',
  'Direction':
      'fdColumn lays the components out top to bottom; fdRow, left to right. '
      'The order is that of the Structure tree: in the designer, dragging a component changes its order.',
  'Wrap': 'When they do not fit, the components continue on the next row (or column).',
  'RunGap':
      "With Wrap, the space between the rows (or columns) that form, in pixels (Flutter's Wrap runSpacing); "
      'Gap stays between the components of each row. -1 = the same as Gap; 0 = touching.',
  'ColumnsPhone': 'Columns when the grid is less than 600 px wide (phone).',
  'ColumnsTablet': 'Columns between 600 and 1000 px wide (tablet).',
  'ColumnsDesktop': 'Columns from 1000 px wide up (desktop).',
  'MinItemWidth':
      'Minimum width of each cell: as many columns as will fit are used. '
      '0 = use ColumnsPhone/Tablet/Desktop.',
  'ItemHeight':
      'Height of all cells, in pixels. 0 = each row takes the height of the tallest component '
      'in that row (good with TFlowPanel cards, which grow with the font).',
  'Icon':
      'Material icon by name (church, menu_book, play_arrow…; also _outlined/_rounded). '
      '… opens the searchable list.',
  'IconSize': 'Icon size, in pixels.',
  'ExcludeSemantics':
      'Hides the component from screen readers. Turn it on for purely decorative elements '
      '(backgrounds, repeated icons, dividers).',
  'Selectable': 'Allows selecting and copying the text (codes, keys, JSON).',
  'TCheckGroup.Items': 'Group options.',
  'TCheckGroup.CheckedIndices': 'Comma-separated checked indices such as 0,2. Invalid, duplicate or out-of-range values are ignored.',
  'TCheckGroup.Caption': 'Title of the checkbox group frame.',
  'TCheckGroup.Columns': 'Number of columns. Options fill each column from top to bottom.',
  'TCheckGroup.AutoSize': 'In a flow container, adjusts the height to the title and options.',
  'TCheckBox.AutoSize':
      'In a flow container, the text wraps and the box grows from 48 px. When off, the text stays on one '
      'line with … and Height sets the size. Without an explicit Height, the fixed height is 48 px with Flutter-faithful sizing and 25 px with it turned off. With this setting on and no Caption or Width, the control uses the Flutter touch target width.'
      ' A saved Height or Width always applies, even 25. With this setting on, a component dropped from the palette only has its Width saved; the Height is only saved when you change it.',
  'TRadioButton.AutoSize':
      'In a flow container, the option grows with the text from 48 px. When off, it uses Height. '
      'Without an explicit Height, the fixed height is 48 px with Flutter-faithful sizing and 25 px with it turned off. With this setting on and no Caption or Width, the control uses the Flutter touch target width.'
      ' A saved Height or Width always applies, even 25. With this setting on, a component dropped from the palette only has its Width saved; the Height is only saved when you change it.',
  'TImage.ErrorText': 'Text shown when the image from the internet fails to load. Empty = a broken-image icon.',
  'KeyboardType':
      'Keyboard shown on the phone: ktNumber (digits only), ktDecimal (numbers with a decimal point), '
      'ktEmail (with @), ktUrl, ktPhone, or ktText (standard).',
  'TMemo.AutoSize':
      'In a flow container, the box grows with the text, from MinLines up to MaxLines lines '
      '(then it scrolls). When off, Height is used.',
  'MinLines': 'With AutoSize, how many lines the box shows when it is empty.',
  'MaxLines': 'With AutoSize, how many lines the box can grow to (0 = no limit).',
  'TRadioButton.GroupName':
      'The group name: the buttons on the form with the same name are exclusive (checking one unchecks the others). Empty = the siblings, those with the same parent.',
  'TNumberBox.Value': 'The number. It always stays between MinValue and MaxValue and rounded to the mode digits.',
  'TNumberBox.MinValue': 'The smallest accepted value. Typing less is held at this limit and shows the error until it is fixed.',
  'TNumberBox.MaxValue': 'The largest accepted value. Typing more is held at this limit and shows the error until it is fixed.',
  'TNumberBox.Mode': 'nbmInteger accepts integers only; nbmFloat accepts decimals (no trailing zeros); nbmCurrency always shows Decimal digits.',
  'TNumberBox.Decimal': 'The decimal places (0 to 10) of the decimal and currency modes.',
  'TNumberBox.Increment': 'How much the − and + buttons change the value (stepUp and stepDown).',
  'TNumberBox.ShowButtons': 'Shows the − and + buttons beside the field.',
  'TNumberBox.Prefix': 'Fixed text before the number, such as € or £.',
  'TNumberBox.Suffix': 'Fixed text after the number, such as kg or %.',
  'TRichEdit.OnLinkClick':
      'Fires when a link in the preview is tapped: linkUrl is the address (http, https or mailto only). The link text may '
      'not be the address: show the address to the user before opening it.',
  'ValueJson': 'The block document as JSON: {"version": 1, "blocks": [{"id": "b1", "type": "heading", "text": "…"}]}. It also reads the plain TBlocksView list. Empty = no blocks.',
  'AllowedTypes': 'The block types that can be added, one per line: paragraph, heading, quote, list and image. Empty = all.',
  'MaxBlocks': 'The maximum number of blocks (200 by default, up to 1000).',
  'PreviewImages': 'Downloads the images (http and https) in the preview. When off, the preview shows the address instead of the image, so a document from outside never makes network requests on its own.',
  'IsConfigured': 'Whether a secret is already stored, as reported by the server. The field only shows "Configured", never the value.',
  'LastChangedAt': 'When the secret last changed, as free text (e.g. 2026-12-09 14:30). Display only.',
  'ButtonCaption': 'The button text (default: Substituir).',
  'ClearAfterSubmit': 'Clears the box after OnReplace runs (on by default). The value is never kept in the field.',
  'TBlocksEditor.ShowPreview': 'Shows the block preview (the TBlocksView) below the list.',
  'TEditableRows.Columns': 'The columns, one per line: field or field=Title. Empty = all the fields of the dataset. Leave the record key out: editing it changes the key.',
  'TEditableRows.ReadOnly': 'Shows the rows but does not let them be edited.',
  'TRichEdit.Lines': 'The Markdown, one line per entry. In code: richEdit1.markdown (all at once) or richEdit1.lines.',
  'AllowedMarks': 'The formatting options in the toolbar and the preview, one per line: bold, italic, heading, list and link. Empty = all.',
  'ShowPreview': 'Shows the Markdown preview instead of the text box (the toolbar button toggles it).',
  'TSearchBox.SearchDelay': 'The milliseconds without keystrokes until OnSearch runs (0 = on every key). Enter, picking a suggestion and clearing search at once.',
  'TSearchBox.ShowClear': 'Shows the × to clear the search when there is text.',
  'TSearchBox.Suggestions': 'Suggestions (one per line): while typing, those containing the text are shown, ignoring case and accents.',
  'TSearchBox.Style': 'ssMaterial is the Material box; ssCupertino, the iOS one.',
  'TSearchBox.FilterDataSet': 'The data set (e.g. a TMemTable) the search filters: only the records containing the text remain.',
  'TSearchBox.FilterFields': 'The fields the search looks in (one per line). Empty = all fields.',
  'ValueChecked': 'The value (text) of the field that checks the box. Not used with a bool field: true checks it.',
  'ValueUnchecked': 'The value (text) of the field that unchecks the box. Tapping the box writes this or ValueChecked to the record.',
  'ListSource': 'The TDataSource of the table that gives the list (e.g. the cities). DataSource is the one of the record being edited.',
  'ListField': 'The field of the list table that is shown (the city name).',
  'KeyField': 'The field of the list table that is stored in DataField (the city id). Empty = ListField itself.',
  'TDialog.Kind': 'dkAlert is the alert box (title, content and buttons); dkSimple, the options one; dkFullScreen fills the screen.',
  'TDialog.Buttons': 'One button per line: the first is the refusal and the last the main button. Empty = Cancelar and OK. showModal returns the index of the one tapped.',
  'Dismissible': 'Tapping outside, pressing Esc or the Back button closes (with null, no choice). Off, it only closes with a button or close.',
  'TDialog.MaxWidth': 'The maximum width of the box, in pixels (200 to 2000).',
  'ScrollContent': 'The content scrolls when it does not fit in the box.',
  'TBottomSheet.Modal': 'With a dimmed background (the modal sheet). Off, the sheet leaves the rest of the screen free.',
  'DragHandle': 'Shows the drag handle bar at the top of the sheet.',
  'SheetHeightFactor': 'The fraction of the screen the sheet takes (0 to 1). 0 = the height of the content.',
  'Draggable': 'Can be dragged to grow (with HeightFactor above 0).',
  'UseSafeArea': 'Respects the screen areas where nothing shows (the notch, the system bar).',
  'TRichLabel.MaxLines': 'At most this many lines, with an ellipsis at the end (0 = no limit).',
  'Animate': 'Whether the circle spins. Off, only the space is left on screen (the designer always shows the circle).',
  'TActivityIndicator.Position': 'Progress from 0 to 100. At -1 the circle spins. With Flutter-faithful sizing and without Width, Height or Size, the circle measures 40 px. Without the option, or in explicitly sized boxes, Size still defaults to 36 px.',
  'Size': 'The side of the circle, in pixels.',
  'StrokeWidth': 'The stroke thickness of the circle, in pixels.',
  'Adaptive': 'Uses the platform style: the iOS and macOS circle instead of the Material one.',
  'Spans':
      'The text spans, one per line: text;option;option… with b (bold), i, u (underline), s (strike-through), '
      'color=clRed or #RRGGBB, size=18 and link=https://… ; \\n starts a new line; \\; writes a ;.',
  'Orientation': 'doHorizontal draws a horizontal line and doVertical a vertical line. In Material, without an explicit height or width, the strip takes 16 px perpendicular to the line.',
  'Thickness': 'The thickness of the line, in pixels.',
  'Indent': 'The margin at the start of the line, in pixels.',
  'EndIndent': 'The margin at the end of the line, in pixels.',
  'DateFormat':
      'How to show a text that is a date (like 2026-12-10): a pattern (`MMMM d, y`, `dd/MM`, `EEEE`…) or dateLong, dateWithWeekday or dateShort; in the application\'s language. Empty: the text as is. A text that is not a date stays as is.',
  'TProgressBar.Style': 'pbNormal shows Position. pbMarquee animates the indicator when the remaining amount is unknown. With Flutter-faithful sizing and without Height, the linear bar is 4 px tall.',
  'TProgressBar.Circular': 'Show a circle instead of a bar. Without Width or Height it measures 36 × 36 px. In a rectangle the diameter follows the shorter side. Use Style = pbMarquee for indeterminate progress.',
  'TExpander.Caption': 'Header text; tapping it opens or closes the panel.',
  'TExpander.Icon': 'Optional icon to the left of the header text (empty = no icon).',
  'Expanded':
      'Whether the content is visible. In the designer it is always shown, so you can edit the '
      'child components.',
  'TExpander.AutoSize':
      'The height is that of the header plus the content (opens and closes with an animation). '
      'When off, Height is used and the content scrolls.',
  'IconColor': "Icon color. clDefault = the theme's text color.",
  'TIconButton.IconColor': 'Icon color. With clDefault and bsText in the form body, the Material theme uses clOnSurfaceVariant. In the title bar, the bar supplies the default color.',
  'IconPosition': 'Where the icon goes: ipLeft to the left of the text, ipRight to the right, ipTop above it.',
  'TIconButton.Style': 'bsText shows the icon alone, bsFilled uses the primary color, bsElevated a tonal background and bsOutlined an outline. Without Width or Height in the Material form body, all four styles use a 48 by 48 px touch target and a 24 px icon by default.',
  'TIconButton.Hint':
      'Tooltip on hover and the name announced by screen readers. Always set one on an '
      'icon-only button.',
  'Fit':
      'How the image fills the space: ifCover fills and crops the overflow (photos, covers), ifContain shows '
      'everything, ifFill stretches, ifFitWidth matches the width. ifAuto = as set by Stretch and Proportional.',
  'TImage.BorderRadius': 'Corner radius of the image, in pixels.',
  'TImage.Picture':
      'The image: a project file (… picks one and copies it to assets/images) or an http(s) URL. '
      'For protected images, use Application.resolveImageUrl / imageHeaders at startup. '
      'In the designer an internet image is not loaded: a placeholder shows its address, and the image '
      'appears when you run the app.',
  'TListView.Lines':
      'Static items, one per line: Title;Subtitle. In code, listView.items = [TListItem(...)] '
      'replaces them (with icon, image, date, label, and sections).',
  'EmptyText': 'Text shown when the list has no items.',
  'Separators': 'Thin line between the items.',
  'Dense': 'Shorter items (long lists).',
  'ShowChevron': 'Shows › to the right of the items when OnItemClick is assigned.',
  'TBlocksView.Lines':
      'Static content: lines with # are headings, > quotes, - list items; the others are '
      'paragraphs. In code, blocksView.blocks = list of blocks from the API.',
  'TBlocksView.Gap': 'Space between blocks, in pixels.',
  'TSegmentedButton.Style': 'ssMaterial, the Material 3 segmented bar; ssCupertino, the iOS segmented control (Flutter\'s CupertinoSegmentedControl); ssCupertinoSliding, the iOS control with a sliding thumb (CupertinoSlidingSegmentedControl). Both iOS styles pick a single option: MultiSelect and Icons do not apply.',
  'TSwitch.Style': 'swMaterial, the Material 3 switch; swCupertino, the iOS switch (Flutter\'s CupertinoSwitch).',
  'TSwitch.WordWrap': 'Whether the text wraps when it does not fit (large font, long-worded languages).',
  'TRadioGroup.AutoSize': 'Inside a flow container, the height is that of the options (grows with the font).',
  'TSwitch.AutoSize': 'Inside a flow container, the height is that of the text (with WordWrap).',
  'TWidgetHost.Slots':
      'The branches of the outer widget, one per line: the Widget arguments of the constructor that the '
      "WidgetCode uses as variables ('title', 'leading'; ending in [] a list, 'actions[]'), e.g. "
      'ListTile(leading: leading, title: title). Each child names its branch in Slot; a branch with no '
      'children is null (the optional argument left out) and a list branch is empty. A branch with children '
      'that the WidgetCode does not use, or a child in a branch not listed here, is an error: the generated '
      'code does not compile and says why. Empty (the default): the usual host, with the children in '
      'child/children.',
  'TWidgetHost.AutoSize':
      'Off (the usual setting), Height is used: widgets that scroll (Bible, PDF) need a '
      'height. On, in a flow container, the height is that of the widget.',
  'TFlowPanel.AutoSize':
      'In a column: the height is that of the content. In a row: the width also shrinks to the '
      'content (chips, labels); inside a column, use AlignItems faStart on the parent to keep it from stretching.',
  'SemanticLabel':
      'What screen readers say about this component. Empty = what it shows. Set it on '
      'images, icons, and cards that are purely graphical.',
  'SelectedIcon':
      'Icon when the destination is selected (e.g. the filled version of the icon). '
      'Empty = the same Icon.',
  'Badge': 'Small number or text over the icon (e.g. unread notifications). Empty = none.',
  'TNavigationBar.ItemIndex': 'The selected destination (0 = the first).',
  'WideBreakpoint': 'From this screen width up, the bar is shown as a top bar with text.',
  'MoveToTopWhenWide': 'If the bar is at the bottom (alBottom), it moves to the top on wide screens.',
  'WideStyle':
      'True: from WideBreakpoint up, the bar becomes a top bar with text. False: it is always the '
      'Material 3 bottom bar, at any width (like the Flutter NavigationBar).',
  'TNavItem.Caption': 'Destination text.',
  'TNavItem.Badge': 'Text over the destination icon, including when selected. Counts above 999 appear as 999+ without changing the saved value. Leave empty to hide the text.',
  'TNavItem.BadgeDot': 'Shows a dot instead of the Badge text. Turn off to restore the saved text.',
  'TNavItem.SectionHeader': 'In nbDrawer, show this heading before the destination. The heading has no index.',
  'TNavItem.DividerBefore': 'In nbDrawer, draw a divider before the heading and destination. This leaves ItemIndex unchanged.',
  'TNavItem.Visible': 'Whether the destination appears in the bar.',
  'TButton.AutoSize':
      'In a flow container, the width is that of the text and the icon (Width is ignored); in a '
      'full row, the text is shortened with … instead of being clipped.',
  'Kind':
      'ckLabel = display-only label (Pinned, New); ckAction = small button; ckFilter = filter that '
      'toggles on and off (Checked); ckChoice = pick one of several (Checked, the ChoiceChip); ckInput = an '
      'entry with a delete «x» (OnDelete, the InputChip).',
  'TChip.Checked': 'Filter on (only with Kind ckFilter; tapping toggles it before OnClick).',
  'TChip.FlutterMetrics':
      "Flutter's chip sizes (Material 3), with the platform's density and tap area as in a Flutter app with no "
      "theme of its own: on a phone, 32 px visible and 48 with the tap area, with the chip's font and icon. In a "
      'flowing container it takes that height (Height does not count); placed by hand, the box needs the full '
      'height. Font properties you change apply on top. Only with Kind ckAction and ckFilter, and not in the '
      'classic style.',
  'TSegmentedButton.Items':
      'The options, one per line (a few: 2 to 5). In code, segmentedButton.icons = [...] '
      'sets icons in the same order.',
  'TSegmentedButton.ItemIndex': 'The selected option (0 = the first).',
  'TSegmentedButton.FlutterMetrics':
      "Draws with Flutter's SegmentedButton (Material 3), with the platform's density and tap area as in a "
      'Flutter app with no theme of its own: on a phone, 40 px visible and 48 with the tap area. In a flowing '
      'container it takes that size (Width and Height do not count). If the options do not fit, they '
      "overflow as in Flutter. Off, the bar is DartRAD's own: the component's size, and long labels wrap to "
      'two lines.',
  'ShowSelectedIcon': 'Shows the ✓ on the selected option.',
  'TAudioPlayer.Url':
      'Audio URL (http/https). In code: audio.url = ...; for signed URLs, '
      'audio.resolveUrl = (u) async => ...; headers go in audio.headers (never in the .rform).',
  'Title': 'Title above the buttons. Empty = none.',
  'AutoPlay': 'Starts playing when the form is shown.',
  'ShowSpeed': 'Shows the speed button (0.75× to 2×).',
  'SkipSeconds': 'How many seconds the ↺ and ↻ buttons skip back and forward.',
  'TAudioPlayer.AutoSize': 'In a flow container, the height is that of the player (grows with the font).',
  'ErrorText':
      'Error message below the field, in red. Empty = no error. Set it when validating and clear it '
      'once the value is valid (in a flow container the field grows to show it).',
  'HelperText': 'Helper text below the field (e.g. the expected format). Empty = none.',
  'TMaskEdit.EditMask': '0 or # accepts a digit, L an ASCII letter and A either one. Other characters are literals.',
  'TMaskEdit.ShowCounter': 'Shows the character count when MaxLength is set.',
  'TMaskEdit.PrefixIcon': 'Icon at the start of the field.',
  'TMaskEdit.SuffixIcon': 'Icon at the end of the field. OnSuffixClick turns it into a button.',
  'TMaskEdit.FlutterMetrics': 'Use Material 3 TextField dimensions and platform density.',
  'TMaskEdit.Outlined': _m3Outlined,
  'TMaskEdit.Filled': _m3Filled,
  'TMaskEdit.BorderRadius': _m3Radius,
  'TMaskEdit.ContentPadding': _m3Padding,
  'TMaskEdit.ContentPaddingLeft': _m3PaddingSide,
  'TMaskEdit.ContentPaddingTop': _m3PaddingSide,
  'TMaskEdit.ContentPaddingRight': _m3PaddingSide,
  'TMaskEdit.ContentPaddingBottom': _m3PaddingSide,
  'TMaskEdit.Text': 'Text including separators.',
  'TMaskEdit.LabelText': 'Label that moves to the border when the field is filled.',
  'TEdit.AutoSize': 'In a flow container, the height grows to show ErrorText/HelperText.',
  'TMemo.MaxLength': 'Maximum number of characters (0 = no limit).',
  'TMemo.LabelText':
      "The field's label: it sits inside the field while it is empty and moves up to the border when you "
      "type (Flutter's labelText). Empty = none.",
  'DateText': 'The date, as YYYY-MM-DD (e.g. 2026-12-04). Empty = no date. In code: dateEdit.date.',
  'TDateEdit.Range': 'Enable to pick two dates in the calendar. DateText holds the start and EndDateText the end. '
      'Confirming or clearing both dates fires OnChange once. Cancelling keeps the selection.',
  'TDateEdit.EndDateText': 'Last day of the range, inclusive (YYYY-MM-DD). Used only when Range is enabled. '
      'In code, read or set endDate.',
  'FirstDate': 'Earliest selectable date (YYYY-MM-DD). Empty = 1900.',
  'LastDate': 'Latest selectable date (YYYY-MM-DD). Empty = 2100.',
  'TimeText': 'The time, as HH:MM in 24-hour format (e.g. 19:30). Empty = no time. In code: timeEdit.time.',
  'AllowClear': 'Shows an × to clear the value.',
  'TCalendar.DateText': 'Selected day as YYYY-MM-DD.',
  'TCalendar.FirstDate': 'Earliest allowed day. Defaults to 1900-01-01.',
  'TCalendar.LastDate': 'Latest allowed day. Defaults to 2100-12-31.',
  'TDateEdit.AutoSize': 'In a flow container, the height grows to show ErrorText/HelperText.',
  'TTimeEdit.AutoSize': 'In a flow container, the height grows to show ErrorText/HelperText.',
  'Opacity': 'Opacity: 1 = normal, 0.7 fades it (e.g. past items), 0 = invisible but still takes up space.',
  'Reorderable':
      'Allows reordering the items by dragging them (by the handle on the right). '
      'No sections or separators.',
  'Filter': 'Accepted extensions, separated by ; (e.g. jpg;jpeg;png;pdf). Empty = all files.',
  'TTreeView.Items': 'The nodes as text: one line per node and two spaces (or a tab) of indentation per level. Up to 2000 nodes and 20 levels. In code use nodes and addNode.',
  'TTreeView.Indent': 'The pixels of indentation per level (8 to 64).',
  'TTreeView.RowHeight': 'The height of each row, in pixels (24 to 96).',
  'TTreeView.ShowLines': 'Shows the vertical lines that join the nodes to their parent.',
  'TTreeView.ShowCheckBoxes': 'Shows a check box before each node: checking a parent checks its children, and all children checked check the parent.',
  'TTreeView.ExpandLevel': 'The levels open when the tree is created: -1 = all, 0 = none, n = up to level n.',
  'TSaveDialog.Title': "Title of the Save dialog. Empty = the system's.",
  'TSaveDialog.FileName': 'The suggested name (the name only: folders, forbidden characters and invisible ones are dropped). After saving, it holds the chosen name. If the name comes from outside data (an attachment, an address), check the extension: .exe, .lnk and .url run programs.',
  'TSaveDialog.DefaultExt': 'The extension added when the name has none (e.g. pdf). Without it, the first one of Filter is used.',
  'TSaveDialog.Filter': 'Extensions separated by ; (e.g. csv;txt). The save dialog does not filter: the first one is the default extension.',
  'TSaveDialog.InitialDir': 'The folder the dialog opens in. Empty = the system one.',
  'TSelectDirectoryDialog.Title': "Title of the Choose folder dialog. Empty = the system's.",
  'TSelectDirectoryDialog.InitialDir': 'The folder the dialog opens in. Empty = the system one.',
  'TOpenDialog.Title': "Title of the Open dialog. Empty = the system's.",
  'TColorDialog.Color':
      'The colour the dialog opens with and, after an execute() that returns true, the chosen colour.',
  'TColorDialog.Title': 'Title of the colour dialog. Empty = "Cor".',
  'OkCaption': 'Text of the button that confirms the choice.',
  'CancelCaption': 'Text of the button that cancels.',
  'TWindowTitle.Title':
      'Fixed title for the window. Empty (the usual) = the Caption of the form the component is on, '
      'which changes with the code and with the language.',
  'PopupMenu':
      'The context menu (a TPopupMenu on the form) that opens with a right-click or a long press '
      'on this component. Empty = none.',
  'TListTile.Caption': "The row's title (the ListTile's title).",
  'TListTile.Subtitle': 'The line below, smaller and lighter (the subtitle). Empty = none.',
  'TListTile.Icon':
      'The icon on the left (the leading). In rows with a check box, switch or radio it goes on the side '
      "opposite the control (Flutter's secondary). Empty = none.",
  'TListTile.TrailingIcon': 'The icon on the right (the trailing), e.g. chevron_right. Only in rows without a control.',
  'TListTile.TrailingText':
      'A short text on the right, e.g. a price or a count. Only without a control and without TrailingIcon.',
  'TListTile.Control':
      'The variant: tcNone (just the row, the ListTile), tcCheckBox (CheckboxListTile), tcSwitch '
      '(SwitchListTile) or tcRadio (RadioListTile). With a control, tapping the row changes Checked.',
  'TListTile.Checked':
      'The state of the check box, switch or radio. Checking a radio unchecks the others with the same '
      'GroupName in the same container.',
  'TListTile.GroupName':
      'Radios with the same name, in the same container, are a group: only one stays checked. Empty = alone.',
  'TListTile.ControlSide':
      'Which side the control goes on: csAuto as in Flutter (check box and switch at the end, radio at the '
      'start), csLeading at the start, csTrailing at the end.',
  'TListTile.ThreeLine': 'Three lines (88 px on a phone): the subtitle can take two.',
  'TListTile.AvatarColor':
      "A round avatar on the left (Flutter's CircleAvatar, 40 px), in place of the Icon, with this background "
      'colour. It also shows with AvatarText or AvatarImage (with the theme colour). clDefault and both empty = no '
      'avatar.',
  'TListTile.AvatarText': 'The text inside the avatar, e.g. an initial. Empty = none.',
  'TListTile.AvatarImage': 'The avatar image: an http address or a project asset (assets/...). Empty = none.',
  'TListTile.AvatarIcon':
      "An icon inside the round avatar (Flutter's CircleAvatar with an Icon). Empty = none; with AvatarText, the "
      'text wins.',
  'TEdit.Outlined': _m3Outlined,
  'TMemo.Outlined': _m3Outlined,
  'TEdit.Filled': _m3Filled,
  'TMemo.Filled': _m3Filled,
  'TEdit.BorderRadius': _m3Radius,
  'TMemo.BorderRadius': _m3Radius,
  'TEdit.ContentPadding': _m3Padding,
  'TMemo.ContentPadding': _m3Padding,
  'TMemo.ShowCounter': 'With MaxLength, shows the counter below the field, on the right ("0/200"), as in TEdit.',
  'TEdit.ContentPaddingLeft': _m3PaddingSide,
  'TEdit.ContentPaddingTop': _m3PaddingSide,
  'TEdit.ContentPaddingRight': _m3PaddingSide,
  'TEdit.ContentPaddingBottom': _m3PaddingSide,
  'TMemo.ContentPaddingLeft': _m3PaddingSide,
  'TMemo.ContentPaddingTop': _m3PaddingSide,
  'TMemo.ContentPaddingRight': _m3PaddingSide,
  'TMemo.ContentPaddingBottom': _m3PaddingSide,
  'TMemo.FlutterMetrics':
      "The measures of Flutter's TextField (Material 3), as in TEdit: not the dense field. With Outlined, Filled, "
      'BorderRadius and ContentPadding, the outline, fill, corners and padding of the original.',
  'TListTile.Dense': "Flutter's dense version: 48, 64 or 76 px instead of 56, 72 or 88.",
  'TListTile.ContentPadding':
      "The side padding, in pixels (Flutter's contentPadding): 0 puts the text and the control against the "
      'sides, as in a row inside a card that already has padding. -1 (the default) = Flutter\'s, 16 px. The '
      'height does not change.',
  'TListTile.AutoSize':
      "In a flowing container, the height is that of Flutter's ListTile (56, 72 or 88 px on a phone, with "
      "the platform's density). Off, it uses Height. Without Height, the Material tile measures 56 px with "
      "a title, 72 with a subtitle or 88 with ThreeLine. With Dense it measures 48, 64 or 76 px.",
  'TButton.FlutterMetrics':
      "Flutter's button measurements (Material 3), with the platform's density as in a Flutter app with no "
      'theme of its own: on a phone, 40 px height with a 48 px touch target; on a computer, the compact '
      'density. 12 px padding (text) or 24 (filled, outlined), 64 px minimum width and rounded corners. With '
      "AutoSize it is the size of Flutter's TextButton or FilledButton; without AutoSize it fills the width "
      "and the height is Flutter's, centred. With Flutter-faithful sizing, bsElevated without Height keeps Flutter's "
      'height even at a fixed width, and with Height set and AutoSize off it is centred in that box. '
      'Off, the button is more compact and fills its box.',
  'TButton.MinHeight':
      "With FlutterMetrics, the button's minimum visible height, in pixels (Flutter's minimumSize, e.g. "
      'Size.fromHeight(48) on a full-width button with Align = alTop). On a computer the compact density takes 8 '
      "off, as in Flutter. 0 = Material 3's (40 on a phone).",
  'TEdit.FlutterMetrics': 'Uses Flutter TextField measurements at the platform density. When Height is unset, '
      'the field adapts to the theme, label and helper or error lines. When off, the field keeps its dense outline.',
  'TIconButton.InTitleBar':
      "The button goes to the form's title bar, on the right (the AppBar actions), in Structure tree order, and "
      'takes no space in the body; the designer draws it there. Only actions: the arrow or button on the left '
      '(leading) cannot be chosen. In Structure it stays where it is. If they do not fit, the title shrinks first; '
      "if they still do not fit, they overflow as in Flutter's AppBar. With TitleBar = False it stays in the body.",
  'TButton.InTitleBar':
      "The button goes to the form's title bar, on the right (the AppBar actions), with its text and icon "
      "(Flutter's TextButton.icon, with Style = bsText), in tree order and alongside any TIconButton there; "
      'it takes no space in the body and is as large as its content. The designer draws it there. With '
      'TitleBar = False it stays in the body.',
  'TButton.TitleBarSide':
      'With InTitleBar, the side of the bar: tsActions (the default) on the right, among the actions; tsLeading '
      "on the left, in place of the back button (the AppBar's leading, or the left side of the iOS bar, e.g. "
      '"Cancel"). Only one goes to the left, the first in the tree (TButton or TIconButton): the others stay '
      'among the actions. With TitleBar = False it stays in the body.',
  'TIconButton.TitleBarSide':
      'With InTitleBar, the side of the bar: tsActions (the default) on the right, among the actions; tsLeading '
      "on the left, in place of the back button (the AppBar's leading, e.g. the menu that opens the drawer). "
      'Only one goes to the left: if there are more, the others stay among the actions. With TitleBar = False '
      'it stays in the body.',
  'TEdit.PrefixIcon': "Icon at the start of the field (Flutter's prefixIcon), e.g. search. Empty = none.",
  'TEdit.SuffixIcon': 'Icon at the end of the field (the suffixIcon), e.g. clear. With OnSuffixClick it becomes a button. Empty = none.',
  'TEdit.PasswordToggle':
      'With Password, an eye at the end of the field shows and hides the password (the most common suffixIcon). '
      'It wins over SuffixIcon; Password does not change.',
  'TEdit.ShowCounter':
      'With MaxLength, shows the counter below the field, on the right ("0/120"), as Flutter\'s TextField does by '
      "default. With FlutterMetrics the field gets Flutter's height (20 px taller with AutoSize). Off, the limit "
      'still applies but is not shown.',
  'TEdit.LabelText':
      "The field's label: it sits inside the field while it is empty and moves up to the border when you "
      "type (Flutter's labelText). Empty = none.",
  'PageStyle':
      'The page style: psMaterial (the default), with the Material bar, or psCupertino, the iOS page (the '
      'CupertinoPageScaffold with the CupertinoNavigationBar): the Caption in the middle of the bar, the left '
      'button (TitleBarSide = tsLeading) and the bar actions (InTitleBar) on the sides, and the iOS "back" '
      'when the form was opened on top of another (a tsLeading button takes its place). The body, the main menu '
      'and the shortcuts stay the same. The iOS bar is always 44 high (TitleBarHeight does not apply) and there '
      'is no large title (LargeTitle) or classic theme. A TDrawer opens with open() (e.g. from a tsLeading '
      'button) or with the edge swipe: the iOS bar does not add the menu button.',
  'IosLargeTitle':
      'With PageStyle = psCupertino, the iOS bar with a large title (Flutter\'s CupertinoNavigationBar.large): '
      '96 px high, the 44 of the bar and the 52 of the title, which does not collapse on scroll. Without it the bar is 44 px.',
  'LargeTitle':
      'Material 3 large title: the bar is 64 px tall and the Caption shows large at the top of the '
      'content; on scrolling, the large title leaves the screen and the one in the bar appears. ltMedium '
      "opens at 112 px, ltLarge at 152 (Flutter's SliverAppBar.medium and .large). It scrolls with the "
      'TScrollBox that fills the form (Align = alClient), also inside an alClient TPanel (a frame around the '
      'list), or with the form itself; with no content that '
      'scrolls it stays open. With it, TitleBarHeight does not count. It does not show in the designer.',
  'TitleBarHeight': 'Title bar height in pixels. When unset, the compact Material bar is 44 px high, or 56 px '
      'with Flutter sizing enabled in the project. Large titles and the iOS bar keep their own heights.',
  'TFlowPanel.ContentWidth':
      'For a column panel placed in a row or a Wrap (inside another TFlowPanel fdRow) or in a column that '
      'does not stretch its children: it takes the width of its widest child instead of Width (a button '
      'made of an icon and a text, a small card). The children keep their own width: AlignItems faStretch '
      'counts as faStart. A row panel already shrinks with AutoSize.',
  'DialogContentWidth':
      'Only with DialogAutoHeight. On, the dialog is as wide as its content (like a Flutter AlertDialog), '
      'between 280 and 560 px (the Material 3 maximum), instead of the designed Width: a long text widens '
      'it until it fits on one line (and, with WordWrap, wraps from 560 on). The width comes from texts, '
      'buttons and fields; controls that adapt to the width (TMemo, TCheckBox, TRadioGroup, lists) do not '
      'widen it. With children at fixed positions, the middle measures the Width.',
  'DialogAutoHeight':
      'Counts when the form opens with showModal, and in widget() (in a Flutter app made outside DartRAD), which '
      'returns the same window, centred. On, the dialog is as tall as its content (like a '
      'Flutter AlertDialog) and the Caption is shown as a dialog title. alTop children go at the top and '
      'alBottom ones at the bottom; the alClient child (a TFlowPanel or a TScrollBox) goes in the middle and '
      'scrolls if the dialog does not fit on the screen. Off, showModal uses the design Width and Height. '
      'The designer always shows the design Height.',
  'Justify':
      'Where the children go along the direction they flow in, when there is room to spare: fjStart at the '
      'start, fjCenter in the middle, fjEnd at the end (in a row, against the right edge, like the buttons '
      'of a dialog), fjSpaceBetween with the space shared between them. After allowing for Gap, fjSpaceAround '
      'leaves half as much extra space at each end as between two children. With fjSpaceEvenly, each end '
      'gets the same share as each interval. With Wrap, each row or column shares out its own space. It only counts when the panel is '
      'larger than its content: in a row with AutoSize that shrinks to the content, or with an alClient '
      'child, it does nothing.',
  'DropDownMenu':
      'The menu (a TPopupMenu on the form) that opens below the button when it is tapped. The '
      "button's OnClick runs before the menu opens. Empty = none.",
  'TMenuItem.Icon':
      'Material icon to the left of the item text. Empty = no icon. On a checked item (Checked) '
      'the check mark is shown in its place.',
  'Multiple': 'Allows selecting several files at once.',
  'MaxSeconds': 'Recording stops by itself after this many seconds (0 = no limit).',
  'BitRate': 'Quality in bits per second: 64000 is enough for voice; 128000 for music.',
  'Mono': 'Records a single channel (voice): half the size.',
  'WidgetCode':
      'An existing Flutter widget to show here, written in Dart (e.g. HomeScreen() or '
      'MyChart(data: dados)). DartRAD generates the builder. Empty = set it in code (host.builder = ...). '
      'If the host has components inside, the code receives them as child (all of them, in a column) '
      'and children (the list): e.g. MyCard(child: child).',
  'Imports':
      'The imports WidgetCode needs, one per line (e.g. package:minha_app/screens/home.dart '
      'or ../screens/home.dart).',
  'ContentWidth':
      'In a row or a Wrap (TFlowPanel fdRow), or in a column that does not stretch its children, '
      'the host takes the width of the widget '
      '(a chip) instead of Width.',
  'CenterItems': 'Centers the components in each row (the last, incomplete one is centered).',
  // ---- Página Data
  'JsonData':
      'The initial records, in JSON: a list of objects, e.g. [{"nome": "Ana"}, {"nome": "Rui"}]. '
      'In code: memTable1.setRows([...]).',
  'Active': 'Opens the data when the form is shown. When off, open it in code with open().',
  'TMemTable.FileName': 'The JSON file where the records are kept between runs of the app. A bare name '
      "(customers.json) goes in the app's data folder (on Windows, %APPDATA%\\<app title>); a full path also "
      'works. Opening reads the file; until it exists, the JsonData is the starting point. Empty = memory only. '
      'There are no files on the web.',
  'TMemTable.AutoSave': 'Saves the FileName after every Post and every Delete. When off, save in code with '
      'saveToFile(). It does not overwrite a file that could not be read (damaged, or still opening). A save '
      'error goes to OnError.',
  'DataSet': 'The dataset (TMemTable, TSupabaseTable…) the records come from.',
  'TRESTRequest.DataSet':
      'A dataset (TMemTable) that receives the records from the response. Empty = '
      'you read the response in code (json, content).',
  'DataSource': 'The TDataSource that links this control to the data.',
  'DataField': 'The field of the current record that this control shows (and saves, in TDBEdit).',
  'TitleField': 'The field that provides the title of each item.',
  'SubtitleField': 'The field that provides the second line of each item (empty = none).',
  'ImageField': "The field with the URL (http/https) of each item's image.",
  'TrailingField': 'The field shown at the right of each item (a date, a price…).',
  'VisibleButtons':
      'The buttons to show, one per line: first, prior, next, last, insert, delete, edit, post, '
      'cancel, refresh. Empty = all.',
  'ConfirmDelete': 'Asks before deleting the record.',
  'ItemTemplateName':
      'The name of another TItemList or TItemGrid on the form whose item template (its children) this list uses, '
      'without drawing it again. Empty, a name that does not exist or a cycle = this list\'s own template.',
  'FilterText':
      'Only shows the records that contain this text (ignoring case and accents). Empty = all. In code, setFilter '
      'changes the text and the fields searched.',
  'TItemList.ItemCount':
      'How many items, without a DataSource (with one, there is one per record and {field} in the children '
      "texts is replaced by the value). The TItemList's children are the template of one item; in the app it "
      'is repeated only for the visible items. In code, fill each item in onItem: itemList1.onItem = (item) => '
      "(item['LabelNome'] as TLabel).caption = names[item.index]. In the children's events, "
      'TItemView.of(sender) gives the item (index and record).',
  'TItemList.Separator':
      'What goes between the items: isNone (nothing), isGap (a SeparatorSize space) or isDivider (a line, in '
      'a SeparatorSize band).',
  'TItemList.SeparatorSize': 'Height of the separator between items, in pixels. By default, isGap takes 8 px; with Flutter-faithful sizing, isDivider centers a 1 px line in a 16 px strip.',
  'TItemList.DesignCount':
      'Only in the designer: how many faded copies of the template show below it. Linked to a TDataSource of '
      'a TMemTable, each copy shows one JsonData record (at most DesignCount); without records, the {field} '
      'placeholders stay visible. 0 = the template only. It does not count in the app, which has one item '
      'per record.',
  'TItemGrid.ItemCount':
      'How many cells, without a DataSource (with one, there is one per record and {field} in the children '
      "texts is replaced by the value). The TItemGrid's children are the template of one cell; in the app it "
      'is repeated only for the visible cells. In code, fill each cell in onItem, as in TItemList; in the '
      "children's events, TItemView.of(sender) gives the cell (index and record). Inside something that "
      'already scrolls (with no height of its own), the grid takes the height of all its cells and builds '
      'them all: for thousands, give it a height or put it in an ssList section of a TScrollBox.',
  'TItemGrid.Columns':
      'How many columns the grid has (when MinItemWidth is 0). In an ssGrid section of a TScrollBox, each '
      "item is a cell of the section and the section's columns count.",
  'TItemGrid.MinItemWidth':
      'The minimum width of each cell: as many columns as fit in the grid width (more columns on a wide '
      'screen). 0 = the Columns.',
  'TItemGrid.ItemHeight': 'The height of each cell, in pixels. 0 = square cells (the column width).',
  'TItemGrid.Spacing': 'The space between cells, on the same row and between rows, in pixels.',
  'TItemGrid.RunSpacing': 'The space between rows, in pixels (the GridView mainAxisSpacing), apart from Spacing, '
      'which goes between cells on the same row. -1 (the default) = Spacing.',
  'TItemGrid.ItemAspectRatio': "Each cell's width over its height (the GridView childAspectRatio): 2 = twice as "
      'wide as tall. 0 (the default) = square. ItemHeight, when set, wins. In the designer, a cell is never '
      'shorter than 48 (so the template can be edited).',
  'TItemGrid.MaxItemWidth': 'The maximum width of each cell (the GridView.extent maxCrossAxisExtent): the grid '
      'has as many columns as needed for none to exceed it. 0 (the default) = Columns or MinItemWidth; it '
      'wins over those. Like ItemAspectRatio and RunSpacing, it applies to a standalone grid or in an ssList '
      "section of a TScrollBox; in an ssGrid section, the cells are the section's (with its sizes).",
  'TItemGrid.DesignCount':
      'Only in the designer: how many faded copies of the template fill the cells after it. Linked to a '
      'TDataSource of a TMemTable, each copy shows one JsonData record (at most DesignCount); without records, '
      'the {field} placeholders stay visible. 0 = the template only. It does not count in the app.',
  'TScrollHeader.Kind':
      'The size of the header, like Flutter SliverAppBar: shSmall (56, the AppBar one, with the title in the '
      'bar), shMedium (opens at 112 and collapses to 64, SliverAppBar.medium) or shLarge (opens at 152 and '
      'collapses to 64, SliverAppBar.large); in medium and large the big title sits at the bottom.',
  'TScrollHeader.FlexibleTitle':
      'Places the Caption at the bottom of the header, aligned to the start (FlexibleSpaceBar). The title '
      'shrinks as the header collapses. With shSmall, set ExpandedHeight above 56 to allow room to '
      'collapse. Off by default, it keeps the title layout of the selected Kind.',
  'TScrollHeader.FlexibleColor': 'Background colour of the FlexibleSpaceBar. Fades as the header collapses to reveal the bar Color.',
  'TScrollHeader.FlexibleColor2': 'With FlexibleColor, draws a vertical gradient ending in this colour. On its own, gives a solid background.',
  'TScrollHeader.BackgroundPicture': 'Image covering the flexible space. Choose a project asset or an http(s) URL. The designer does not download remote images.',
  'TScrollHeader.CollapseMode': 'As the header collapses, the background moves up a quarter of the distance with cmParallax, the full distance with cmPin and stays still with cmNone. Pinned controls the bar.',
  'TScrollHeader.Pinned':
      'While scrolling, the header stays at the top (collapsed, in medium and large). Off (the default), it '
      'scrolls away with the content.',
  'TScrollHeader.Floating': 'The header comes back as soon as you scroll up, without going to the start.',
  'TScrollHeader.Snap':
      'With Floating: the header shows and hides all at once, never half-way (it also turns Floating on).',
  'TScrollHeader.ExpandedHeight':
      'The height of the open header, in pixels. 0 (the default) = the Kind one: 56, 112 or 152.',
  'TScrollHeader.BackButton':
      'The back arrow left of the title, like the system Back (it asks first if the form has OnCloseQuery). It only shows when there is a screen below to go back to. Off (the default): no arrow.',
  'TScrollSection.Kind':
      'How the section lays out its children: ssBox (the default) in a block, in a column, like a TFlowPanel '
      '(SliverToBoxAdapter); ssList in a lazy list, only the ones on screen (SliverList), and a TItemList '
      'inside gives its items to the same scroll; ssGrid in a lazy grid (SliverGrid: Columns or '
      'MinItemWidth, ItemHeight), where each child is a cell and a TItemList gives one cell per item; ssFill '
      'in the space left in the view (SliverFillRemaining), with an alClient child stretching in it.',
  'TScrollSection.Columns': 'With ssGrid: how many columns, when MinItemWidth is 0.',
  'TScrollSection.MinItemWidth':
      'With ssGrid: the minimum width of each cell; as many columns as fit in the width, like TGridPanel. '
      '0 (the default) = the Columns.',
  'TScrollSection.ItemHeight':
      'With ssGrid: the height of each cell, in pixels (the mainAxisExtent). 0 (the default) = square cells, '
      'like the Flutter grid.',
  'TDBGrid.Columns':
      'The columns, one per line: field=Title (e.g. nome=Name), or field=Title=width (cidade=City=120). '
      'Empty = one column per data field, with the field name in the header. The colour or icon of each '
      'cell is set in code, in cellStyle (e.g. in OnCreate).',
  'TDBGrid.DefaultColWidth': 'The width of the columns that do not set their own in Columns, in pixels.',
  'TDBGrid.RowHeight': 'The height of each row and of the header, in pixels.',
  'TDBGrid.ShowHeader': 'Shows the row with the column titles.',
  'BaseUrl': 'The base URL of the API (e.g. https://api.exemplo.pt/v1); requests append Resource to it.',
  'Headers':
      'HTTP headers, one per line, "Name: value" (e.g. Accept: application/json). Do not put '
      'secret keys here: they end up inside the app.',
  'Timeout': 'Seconds to wait for the response before giving up.',
  'Client': 'The TRESTClient with the base URL and the common headers.',
  'Method': 'The HTTP method: rmGET (read), rmPOST (create), rmPUT/rmPATCH (update), rmDELETE (delete).',
  'Resource':
      'The path appended to BaseUrl; {name} is replaced by the parameter with that name '
      '(e.g. livros/{id}).',
  'Params':
      'Parameters, one per line, "name=value": those that appear in Resource as {name} go into the '
      'path, the others go in the query (?name=value).',
  'Body': 'The request body (usually JSON), for POST, PUT, and PATCH.',
  'RootElement':
      'Where the records are in the response, dot-separated (e.g. data.items). '
      'Empty = the response itself.',
  'RaiseOnError': 'An error response (4xx/5xx) throws an exception. When off, you check statusCode and carry on.',
  'TSupabaseConnection.Url': 'The URL of the Supabase project (https://xxxx.supabase.co).',
  'AnonKey':
      "The project's public (anon) key: it is safe in an app only with RLS rules enabled on the "
      'tables. Never the service_role key.',
  'Connection': "The TSupabaseConnection with the project's URL and key.",
  'TableName': 'The name of the table (or view) in Supabase.',
  'Select': 'The columns to read: * for all, or e.g. id,titulo,autor(nome).',
  'TSupabaseTable.Filter': 'PostgREST filters separated by &, e.g. estado=eq.publicado&ano=gte.2020.',
  'OrderBy': 'The sort order, e.g. criado_em.desc or nome.asc,id.asc.',
  'Bucket': 'The Storage bucket where the files go (letters, digits, _ - and .).',
  'AllowedMimeTypes':
      'The accepted file types, one per line: image/png, or image/* for all images. Empty = any type.',
  'MaxBytes': 'The largest file size in bytes (10485760 = 10 MB; 0 = whatever the server accepts). Checked before the file is read.',
  'Limit': 'Maximum number of records to read (0 = no limit).',
  'Offset':
      'How many records to skip before reading (0 = from the start). With Limit it is where the page starts: in '
      'code, nextPage, prevPage and firstPage move through pages.',
  'PrimaryKey': 'The column that identifies each record, for saving and deleting (usually id).',
  // ---- Lista com rótulo, botões segmentados, abas, carrossel, gráfico e mapa
  'TComboBox.Label': 'Label above the field. With a label, the list uses DropdownMenu. Without Height, the field reserves 56 px with Flutter-faithful sizing and 25 px when it is off.',
  'Searchable': 'Typing in the field filters the list: good for long lists.',
  'Icons': 'One Material icon per option, in the order of Items (e.g. light_mode). Empty line = no icon.',
  'MultiSelect': 'Allows selecting several options (like filters); in code, selectedIndexes and selectedItems.',
  'TTabSheet.Icon': 'Tab icon. TabIconPosition controls its position relative to the caption.',
  'TCarousel.Items':
      'One slide per line: the image URL and, after |, the caption '
      '(https://exemplo.pt/foto.jpg | Retiro 2026).',
  'TCarousel.ImageField': "With DataSource: the field with the URL of each slide's image.",
  'TCarousel.TitleField': "With DataSource: the field with each slide's caption.",
  'ItemExtent':
      'Width of each slide in pixels. 0 = the full width; less than the full width lets the next '
      'one peek in.',
  'TCarousel.AutoPlay': 'Seconds before advancing to the next slide automatically (0 = swipe only).',
  'ShowIndicator': 'Shows the dots below, with the current slide highlighted.',
  'CornerRadius': 'Corner radius of each slide, in pixels.',
  'TCarousel.Fit': 'How the image fills the slide: ifCover crops to fill, ifContain shows all of it.',
  'TChart.Kind':
      'The chart type: bars (ckBar, ckHorizontalBar), line (ckLine), area (ckArea), or pie '
      '(ckPie, ckDonut).',
  'Values':
      'One value per line, label=value (e.g. Janeiro=12). With DataSource, LabelField and ValueField '
      'are used.',
  'TChart.Title': 'Title above the chart (empty = no title).',
  'LabelField': 'With DataSource: the field with the label of each value.',
  'ValueField': 'With DataSource: the field with the number for each bar, point, or slice.',
  'ShowValues': 'Writes the value next to each bar or point (in a pie chart, the percentage).',
  'TChart.MinValueLabelPercent': 'With ShowValues enabled, sets the minimum percentage for labelling a pie or donut slice. With 8, a 7% slice has no label and an 8% slice shows 8%. Accepts values from 0 to 100. The default keeps the original threshold of more than 0.3 radians (about 4.8%).',
  'ShowLegend': 'In a pie chart, shows the color and label of each slice alongside.',
  'SeriesColor':
      "Color of the bars and the line (clDefault = the theme's primary color). A pie chart uses "
      'shades around it.',
  'TChart.PointColors':
      'One color per bar or slice, one per line: the color (in point order) or label=color, for example '
      'Contract A=clRed or #2e7d32. Single series only.',
  'TChart.EmptyAsGap': 'Treats an empty field in Values as a gap. Lines and areas break at the gap. A missing bar has no segment or tooltip and adds zero to a stack. A written 0 remains a selectable point.',
  'TChart.Stacked': 'Stacks ckBar series in order from zero, separately for positive and negative values. Lines (ckLine) and areas (ckArea) keep their own values. ShowTooltips shows the signed total and the value of each bar series.',
  'TChart.ShowTooltips': 'Tapping a bar, a point or a slice shows its label and value.',
  'TChart.TooltipFormat': r'An empty format keeps the default ShowTooltips text. Use {serie} for the series name, {x} for the label, {valor} for the formatted tooltip value, and \n for a line break. On a stacked bar, {total} shows the signed sum in the same format. On other points it is empty. The inspector flags unknown markers, which appear as text.',
  'TChart.TooltipValueFormat': r'Currency for tooltip values and totals. Enter locale|symbol, for example pt_PT|€, pt_BR|R$ or en|$. Supported locales are pt_PT, pt_BR and en. Use a currency sign, one or two uppercase letters before $, or three uppercase letters such as EUR. An empty or invalid format uses YAxisFormat.',
  'TChart.Series':
      'One series per line: Title;field=field;kind=ckLine;dash;color=clGray. kind: ckBar, ckLine or ckArea (empty = the chart Kind); '
      'dash = dashed; field = the DataSource field (with Values, each line carries label=v1;v2 and the 1st series reads v1, the 2nd v2). '
      'Empty = a single series. Example: Planned;field=planned;kind=ckLine;dash;color=clGray',
  'XAxisKind': 'How the X labels are read: akCategory (in order), akNumber or akDate (spacing proportional to the value).',
  'XAxisFormat': 'The format of the X labels: dd/MM or MMM yyyy for dates; 0 or 0.0 for numbers. Empty = automatic.',
  'YAxisMin': 'The minimum of the Y axis (a number). Empty = automatic.',
  'YAxisMax': 'The maximum of the Y axis (a number). Empty = automatic.',
  'YAxisFormat': 'The format of the values on the Y axis and above the points: 0, 0.0, 0k (thousands), 0.0M (millions), \$ 0. Empty = automatic.',
  'TChart.YAxisWidth': 'Width of the Y axis in logical pixels for vertical bar, line and area charts. With 0, the chart measures its labels. Set both panels to the same width, such as 44, to align their grids even when their labels differ. Long labels are shortened to fit.',
  'ReferenceLines':
      'One reference line per line: h=value;Label;color=clRed;dash (horizontal, at a Y value) or v=value;Label (vertical, at an X value). '
      'On a date axis v= takes 2026-12-09 or now (today); on categories, the category label. Example: h=1250000;Contract;dash',
  'LegendPosition': 'Where the legend goes: lpAuto (right for pie charts, bottom with several series), lpTop, lpBottom or lpRight.',
  'Latitude':'Latitude of the map center when it opens (e.g. 38.7223 for Lisbon).',
  'Longitude': 'Longitude of the map center when it opens (e.g. -9.1393 for Lisbon).',
  'Zoom': 'Zoom level: 3 shows a country, 13 a city, 18 a street.',
  'Markers': 'One marker per line: latitude, longitude, title (e.g. 38.7223, -9.1393, Igreja).',
  'LatitudeField': 'With DataSource: the field with the latitude of each marker.',
  'LongitudeField': 'With DataSource: the field with the longitude of each marker.',
  'TMapView.TitleField': 'With DataSource: the field with the title of each marker.',
  'TileUrl':
      'The URL of the map tiles, with {z}, {x}, and {y}. OpenStreetMap only allows light use: for '
      'an app with many users, use a map provider with a key.',
  'Attribution': 'The attribution required by the tile provider (for OpenStreetMap, © OpenStreetMap).',
  'UserAgentPackageName':
      'The app id (e.g. pt.exemplo.app), sent to the tile server, as '
      'OpenStreetMap requires.',
  'Interactive': 'Allows dragging and pinch-zooming. When off, the map is fixed.',
  'TDBCheckBox.AutoSize':
      'In a flow container, the text wraps and the box grows with it. When off, Height is used '
      'and the text stays on one line with …',
  'TDBMemo.AutoSize':
      'In a flow container, the box grows with the text, from MinLines up to MaxLines lines '
      '(then it scrolls). When off, Height is used.',
  'TDBMemo.MaxLength': 'Maximum number of characters (0 = no limit).',
  'TDBMemo.LabelText':
      "The field's label: it sits inside the field while it is empty and moves up to the border when you "
      "type (Flutter's labelText). Empty = none.",
  'TDBMemo.Outlined': _m3Outlined,
  'TDBMemo.Filled': _m3Filled,
  'TDBMemo.BorderRadius': _m3Radius,
  'TDBMemo.ContentPadding': _m3Padding,
  'TDBMemo.ShowCounter': 'With MaxLength, shows the counter below the field, on the right ("0/200"), as in TEdit.',
  'TDBMemo.ContentPaddingLeft': _m3PaddingSide,
  'TDBMemo.ContentPaddingTop': _m3PaddingSide,
  'TDBMemo.ContentPaddingRight': _m3PaddingSide,
  'TDBMemo.ContentPaddingBottom': _m3PaddingSide,
  'TDBMemo.FlutterMetrics':
      "The measures of Flutter's TextField (Material 3), as in TEdit: not the dense field. With Outlined, Filled, "
      'BorderRadius and ContentPadding, the outline, fill, corners and padding of the original.',
  'TDBComboBox.Label': 'Label above the field (Material 3 style). With it, the list uses DropdownMenu.',
  'TDBLookupComboBox.Label': 'Label above the field (Material 3 style). With it, the list uses DropdownMenu.',
};

const eventHelpEn = <String, String>{
  'TMaskEdit.OnChange': 'The user changed the text.',
  'TMaskEdit.OnSuffixClick': 'Fires when the user taps the trailing icon.',
  'TMaskEdit.OnSubmit': 'The user submitted the text with Enter.',
  'TListView.OnSwipeLeft': 'On a left swipe, itemIndex and selectedItem identify the row. To remove it, update items or Lines in the handler. Otherwise the row slides back.',
  'TListView.OnSwipeRight': 'On a right swipe, read itemIndex and selectedItem. Each direction is independent. Only directions with a handler accept the gesture.',
  'TEdit.OnSuffixClick': 'Fires when the icon at the end of the field (SuffixIcon) is tapped, e.g. to clear it.',
  'TPaintBox.OnPaint': 'Draw here. The canvas is available only during this event.',
  'TListTile.OnTrailingClick':
      "With it, TrailingIcon becomes a button: tapping the button runs this event (e.g. mark as favourite) and not "
      "the row's OnClick.",
  'TListTile.OnChange': 'Happens after a tap changes Checked (in rows with a check box, switch or radio).',
  'OnClick': 'Fires when the component is clicked.',
  'TCheckGroup.OnClick': 'The user checked or unchecked an option. itemIndex already holds the changed position.',
  'TCheckBox.OnClick': 'Fires when the box is checked or unchecked (checked already has the new value).',
  'TRating.OnChange': 'Fires when the user changes the rating.',
  'TSwitch.OnClick': 'Fires when the switch is turned on or off.',
  'TCalendar.OnChange': 'The user chose a different day.',
  'TRadioGroup.OnClick': 'Fires when an option is selected (itemIndex already has the new one).',
  'TStatusBar.OnPanelClick': 'The user tapped a panel. Read itemIndex.',
  'TListBox.OnClick': 'Fires when an item is selected (itemIndex already has the new one).',
  'TActionList.OnExecute': 'Fires when a shortcut or execute invokes the action.',
  'TMenuItem.OnClick': 'Fires when the item is chosen from the menu or its shortcut is pressed.',
  'OnChange': 'Fires when the value changes (the user types, selects, or drags).',
  'TStepper.OnChange': 'The user changed steps.',
  'TStepper.OnFinish': 'The user confirmed the last step.',
  'TPageControl.OnChange': 'Fires when the page changes.',
  'THeaderControl.OnSectionClick': 'The user tapped section itemIndex.',
  'THeaderControl.OnSectionResize': 'The width of section itemIndex changed.',
  'TStringGrid.OnChange': 'Fires when a cell is edited.',
  'TDBGrid.OnCellClick':
      'Fires when a cell is tapped, after its record becomes the current one: selectedField tells which '
      'field was tapped.',
  'OnSelectCell': 'Fires when a cell is selected (col and row tell which one).',
  'OnTimer': 'Fires every Interval milliseconds, while Enabled is on.',
  'OnPopup':
      'Fires before the context menu opens (popupComponent tells which component it was): '
      'a good place to enable, disable or check items.',
  'OnCreate': 'Fires once, when the form is created: a good place for initial values.',
  'OnShow': 'Fires every time the form is shown.',
  'OnClose': 'Fires when the form closes.',
  'OnSubmit':
      'Fires when Enter or the "go" button on the phone keyboard is pressed (e.g. to search or sign in '
      'without tapping the button).',
  'OnError': 'Fires when the image from the internet fails to load (e.g. to hide it or show another one).',
  'OnCloseQuery':
      "Fires before the form closes (Close or the phone's Back button). Set "
      'canClose = false to prevent it (e.g. after asking "Leave without saving?" with confirmDlg). '
      'It can be async.',
  'TExpander.OnChange': 'Fires when the user opens or closes the panel (Expanded already has the new value).',
  'OnLocaleChange':
      "Fires when the app's language changes while the form is open: rebuild here the "
      'texts assembled in code (those with CaptionKey update by themselves).',
  'TSplitter.OnMoved': 'Dragging changed the size of the neighbour.',
  'TPanel.OnClick': 'Fires when the panel is tapped. In the app the panel responds like a card.',
  'OnItemClick': 'Fires when an item is tapped: itemIndex and selectedItem (with your data) tell which one.',
  'TNavigationBar.OnChange':
      'Fires when a destination is selected (itemIndex already has the new one): '
      "switch the TFormHost's form here.",
  'TNavItem.OnClick': 'Fires when this destination is selected in the bar.',
  'TChip.OnClick': 'Fires when the chip is tapped (on a filter, Checked already has the new value).',
  'TChip.OnDelete': 'Fires when the delete «x» of a ckInput is tapped (without it, the «x» is not shown).',
  'OnStateChange':
      'Fires when the state changes (playing, paused, finished, error): check state, position, '
      'and duration.',
  'OnLayout':
      'Happens when the box constraints change (the LayoutBuilder builder): read layoutMaxWidth and layoutMaxHeight '
      'and set sizes on the components (e.g. panel1.width = layoutBox1.layoutMaxWidth / 2). The first time it runs '
      'before the children are drawn; later, when the width or height changes.',
  'OnReorder':
      'Fires after the user changes the order: the items are already in the new order; reorderFrom and '
      'reorderTo tell what moved. Save the order to your data here.',
  'TRadioButton.OnChange': 'Fires when the button becomes checked or unchecked (also when another in the group unchecks it).',
  'TSearchBox.OnSearch': 'Fires after SearchDelay without keystrokes, on Enter, on picking a suggestion and on clearing: searchText holds the text.',
  'TSearchBox.OnClear': 'Fires when the user clears the search with the ×.',
  'TDialog.OnShow': 'Fires when the box opens (showModal or show).',
  'TDialog.OnClose': 'Fires when the box closes: result holds the button index (null if closed without choosing).',
  'TDialog.OnButtonClick': 'Fires when a button is tapped, before closing: buttonIndex holds the index.',
  'TBottomSheet.OnShow': 'Fires when the sheet opens.',
  'TBottomSheet.OnClose': 'Fires when the sheet closes: result holds what was passed to close (null if dismissed).',
  'TTreeView.OnChange': 'Fires when the selected node changes (selectedNode, selectedPath).',
  'TTreeView.OnExpanded': 'Fires when a node opens (node is the node).',
  'TTreeView.OnCollapsed': 'Fires when a node closes (node is the node).',
  'TTreeView.OnNodeClick': 'Fires when a node is tapped or Enter is pressed on it (node is the node).',
  'TTreeView.OnCheck': 'Fires when a node is checked or unchecked (node and node.checked).',
  'OnLinkClick':
      'Fires when the user taps a link (link=…): linkUrl holds the address. Always open it with TLinks.openUrl (which validates the scheme), never with a direct launchUrl or Process.',
  'OnTick': 'Fires about 4 times per second during recording: display elapsed and level.',
  'TAudioRecorder.OnStateChange': 'Fires when recording starts, pauses, resumes, or stops (check state).',
  'OnRefresh':
      'Fires when the area is pulled down from the top ("pull to refresh"). '
      'If the handler is async, the progress spinner stays until it finishes.',
  'OnAfterOpen': 'Fires after the data is opened (recordCount already tells how many records there are).',
  'OnAfterScroll': 'Fires when the current record changes (first, next, a tap on the list…).',
  'OnAfterPost': 'Fires after a record is saved (new or modified).',
  'OnAfterDelete': 'Fires after a record is deleted.',
  'TMemTable.OnError': 'Fires when an operation fails: lastError tells why.',
  'TSupabaseStorage.OnComplete': 'Fires when an upload succeeds: objectPath tells where the file went.',
  'TSupabaseStorage.OnError': 'Fires when an upload fails (path, type or size refused, no network, bucket rules…): lastError tells why.',
  'TEditableRows.OnValidateRow': 'Fires before a row is saved: rowIndex and rowValues tell which row and what changed. To reject it, put the reason in rowError; the row is then not saved.',
  'TEditableRows.OnCommit': 'Fires after a row is saved.',
  'TSecretEdit.OnReplace': 'Fires when the user replaces the secret (button or Enter) with a new value. Read it from secret, and only inside this event: it is empty after an await, and it is never stored or shown. It passes through Dart Strings, which stay in memory until garbage collection: fine for integration keys, not for high-assurance secrets.',
  'TSupabaseTable.OnError': 'Fires when a Supabase request fails (no network, RLS rules…): lastError tells why.',
  'TRESTRequest.OnError':
      'Fires when the request fails or the response is an error: statusCode and content '
      'tell why.',
  'OnAfterExecute': 'Fires when the response arrives: check statusCode, json, and content.',
  'TCarousel.OnItemClick': 'Fires when a slide is tapped: itemIndex and selectedItem tell which one.',
  'TCarousel.OnChange': 'Fires when the current slide changes (by swiping or with AutoPlay).',
  'TSegmentedButton.OnChange':
      'Fires when another option is selected (itemIndex, or selectedIndexes '
      'with MultiSelect).',
  'TChart.OnClick': 'Fires when the chart is tapped.',
  'TChart.OnPointClick': 'Fires when a bar, a point or a slice is tapped: pointSeries and pointIndex tell which one.',
  'OnMarkerClick': 'Fires when a marker is tapped: markerIndex and selectedMarker tell which one.',
  'OnMapClick': 'Fires when the map is tapped outside the markers: tapLatitude and tapLongitude tell where.',
  'TDBCheckBox.OnClick': 'Fires when the box is checked or unchecked (checked already has the new value).',
};
