// Inglês dos textos escritos à mão da referência dos componentes (help_reference.dart):
// as mesmas chaves, para a referência gerada em inglês. O teste test/help_test.dart falha se faltar alguma.

/// Títulos das páginas que não são só o nome do tipo.
const refTitlesEn = <String, String>{
  'indice': 'Component reference',
  'TForm': 'TForm (the form)',
  'Application': 'Application (the application)',
  'TStrings': 'TStrings (text lists)',
  'TAssets': 'TAssets (app files)',
  'rotinas': 'Global routines',
  'cores': 'Colors',
  'comuns': 'Common properties',
};

const refPageInfoEn = <String, String>{
  'Standard': 'the basic components: text, buttons, edit boxes, lists and panels',
  'Additional': 'the additional components: images, data-bound lists, grids, tabs, dates',
  'Layout': 'the containers that lay out their children in order (screens that adapt) and navigation',
  'Data': 'the data components bound to controls, as in Delphi: in-memory tables, REST APIs and Supabase',
  'System': 'the non-visual components: timer, sound, files, recording',
};

const refIntroEn = <String, String>{
  'TPaintBox': 'Use canvas and paintSize inside OnPaint. Drawing is clipped to the control. Call repaint() outside OnPaint when the data changes. The example uses dart:ui.',
  'TChart': '**Stacked** — Stacks ckBar series in order from zero, separately for positive and negative values. Lines (ckLine) and areas (ckArea) keep their own values. ShowTooltips shows the signed total and the value of each bar series.'
      '\n\nWith **EmptyAsGap** enabled, `Mar=` leaves a gap for March. In `Mar=12;`, the first series has value 12 and the second has a gap. The legend omits missing pie slices and series with no values.'
      '\n\n' r'With **ShowTooltips** enabled and **TooltipFormat** set to `{x}\n{valor} visits`, the point `Jan=42` shows `Jan` on the first line and `42 visits` on the second.',
  'TRating': 'Click a star to choose a rating. Enable ReadOnly to display a score without allowing edits.',
  'TForm':
      'Each screen of the application is a form: `lib/forms/form1.rform` (the design, like the .dfm), '
      '`form1.g.dart` (generated, do not edit) and `form1.dart` (your code, `class TForm1 extends TForm1Base`).',
  'Application':
      'The global `Application` object represents the whole application. Changing a property redraws '
      'the application. The usual place to configure it is the startup function (Project ▸ Project options ▸ '
      'Startup) or the settings screen.',
  'TStepper': 'Enter a title per line in Items and matching instructions in Descriptions. The arrow advances one step and the check mark completes the last one.',
  'TAssets':
      'TAssets reads, in code, the files the app carries (Project ▸ Add file to app): audio, data, fonts and '
      'documents. It is a class of static methods: it is not created and is not on the palette. Only files in the '
      'app list are served; any other path gives `Ficheiro não declarado na app.` (the runtime message is in Portuguese).',
  'TStrings':
      'The text lists of the components (`listBox1.items`, `memo1.lines`, `comboBox1.items`, '
      '`radioGroup1.items`) are TStrings, as in the VCL. Changing the list redraws the component.',
  'TStatusBar': 'When dropped from the palette, Align is already alBottom. Caption appears when there are no panels. Otherwise itemIndex reports the zero-based index of the last panel tapped.',
  'TLabel':
      'In a flow container, with AutoSize (the default) the height is that of the text; turn on WordWrap '
      'to wrap lines.',
  'TMaskEdit': r'''DartRAD syntax, a subset of Delphi masks. The mask applies when typing and pasting. Text includes the separators. Leave EditMask empty for free text.

| Character | Accepted input |
|---|---|
| 0 or # | Digit from 0 to 9 |
| L | ASCII letter |
| A | ASCII letter or digit |
| Other | Literal separator |''',
  'TEdit':
      'Read and change the typed text with `edit1.text`. To validate, put the message in `errorText` '
      '(shown in red underneath) and clear it once the value is right.',
  'TCalendar': 'The month remains visible on the form. Use YYYY-MM-DD for DateText, FirstDate and LastDate. The initial selection defaults to today and stays within the limits.',
  'TMemo': 'The text is in `memo1.lines` (TStrings) or, all at once, in `memo1.text`.',
  'THeaderControl': 'Enter one heading per line in Sections. Drag the divider at the end of a section to resize it. In OnSectionResize read widthOf(itemIndex) to adjust the corresponding column.',
  'TButton': 'Double-clicking the button in the designer creates the `OnClick` and opens the code.',
  'TCheckGroup': 'Enter one option per line in Items. CheckedIndices holds the zero-based checked positions. In OnClick read itemIndex to identify the changed row.',
  'TListView':
      'For lists that come from data (an API, a database): fill `items` in code with '
      '`TListItem` objects. In the Object Inspector, `Lines` gives fixed items (`Title;Subtitle`).',
  'TPageScroller': 'Place controls inside the strip. Arrow buttons move the content by Step and dragging allows finer control. Use Direction fdColumn to scroll a column.',
  'TScrollBox':
      'This is the typical phone screen: put a TScrollBox with Align = alClient on the form and the '
      'components inside it, one below the other.',
  'TSplitter': 'Place the panel and divider in the same container and align both to the same edge. When dropped from the palette, Align is already alLeft. Left determines order for alLeft and alRight. Use Top for alTop and alBottom. Dragging resizes the neighbour towards that edge.',
  'TScrollHeader':
      'Inside a TScrollBox, the header that collapses on scroll (Flutter SliverAppBar): the Caption is the '
      'title and the children are the actions, on the right. With it (or with a TScrollSection) the TScrollBox '
      'becomes a CustomScrollView, with the children in order; without them it stays as always.',
  'TActionList': 'Enter one action per line in Items, for example Save=Ctrl+S. Leave out the equals sign and key for an action without a shortcut. Read actionName and itemIndex in OnExecute. Menu shortcuts take precedence.',
  'TScrollSection':
      'A section of a TScrollBox (a sliver): ssBox puts the children in a block, ssList in a lazy list, only '
      'the ones on screen. A TItemList in an ssList gives its items to the TScrollBox scroll (ideal for a '
      'collapsing header over a long list).',
  'TToolBar': 'Place buttons or other controls inside the toolbar. Scroll to the last button when space runs out. When dropped from the palette, Align is already alTop.',
  'TFlowPanel': 'With Direction = fdRow it is a row (icon + text, buttons side by side); with fdColumn, a column.',
  'TAnimatedPanel':
      'Change Width, Height, Color, Padding, Opacity or Visible in code to animate the panel. Alignment still '
      'controls dimensions that fill the available space. To change the content, hide one child and show '
      'another. Flutter’s AnimatedSwitcher fades one out while the other fades in.',
  'TLayerPanel':
      "Flutter's Stack: the children sit on top of each other, the first one at the bottom (a background "
      'picture with text over it, a badge in a corner). A layer with LayerLeft, LayerTop, LayerRight or '
      'LayerBottom is pinned to those edges (the Positioned); with all at -1 it sits at the panel Alignment, '
      'or at its own LayerAlign.',
  'TLayoutBox':
      "Flutter's LayoutBuilder: the children go in a column and are chosen by the width of the box, not of "
      'the window. Give the wide branch VisibleFromWidth 600 and the narrow one VisibleUntilWidth 600: in a '
      'side panel or a narrow dialog the narrow one shows, even in a wide window. In the designer you see the '
      'branch for the current width; the others are in the Structure tree.',
  'TGridPanel': 'Good for cards: the number of columns changes by itself with the width of the screen.',
  'TDBImage': 'Shows the current record image without editing it. Link DataSource and set DataField to a binary field containing a PNG or JPEG.',
  'TDBRadioGroup': 'Use Items for the labels and Values for the stored codes. The choice updates the field before OnClick. Post saves the edit and Cancel restores the old selection.',
  'TDBDateEdit': 'Pick a date for the current record. Changing the date starts an edit. Post saves it and Cancel restores the previous date.',
  'TListTile':
      "A Material 3 list row, like Flutter's `ListTile`: title, subtitle, an icon on the left and an icon "
      'or text on the right. With `Control` it becomes a row with a check box, switch or radio (the '
      '`CheckboxListTile`, `SwitchListTile` and `RadioListTile`): tapping the row changes `Checked`. It has '
      "Flutter's heights (56, 72 or 88 px on a phone; 8 px less on a computer) and is for settings screens "
      'and fixed lists; for lists bound to data use TListView.',
  'TNavigationRail': 'Side navigation with at least two visible TNavItem destinations. Right-click the rail and choose New destination. Set Align to alLeft and Width to 256 for extended labels.',
  'TNavigationBar':
      'The destination bar of an app (at the bottom on a phone, at the top with text on wide screens). '
      'Use it with a TFormHost: in the OnChange of the bar, switch the form of the host.',
  'TFormHost':
      'Shows another form inside this one. Forms that were already shown stay alive (OnCreate runs '
      'once; coming back runs OnShow).',
  'TWidgetHost':
      'The door to Flutter: whatever does not exist as a component (a PDF viewer, a map, a widget '
      'you had already written) goes in a TWidgetHost, in code (`builder`) or in the Object Inspector '
      '(`WidgetCode` + `Imports`). It can hold components: the widget receives them as `child` (all of them, '
      'in a column) and `children` (the list) and places them wherever it wants, e.g. `MyCard(child: child)`. '
      'In the designer, a host with children shows a strip with its name and code and the children below; '
      'the outer widget only shows with the app running.',
  'TListSection': 'Group rows with iOS dividers. Add one TListTile per row and set Style to lsCupertino for the iOS appearance. Each row keeps its own OnClick.',
  'TExpander': 'A collapsible panel: the header with the Caption opens and closes the content (e.g. "More options").',
  'TSegmentedButton':
      'While they fit in the width of the component, all segments are as wide as the widest one. When they do '
      'not fit, each one takes the width of its own text and only the longest shrink: their text wraps to two '
      'lines and, at the limit, is cut with an ellipsis. To give them more room, increase Width (or Height, for '
      'the two lines).',
  'TLinks':
      'It is not visible in the app: drop one on the form so the project takes the links unit (the url_launcher and '
      'share_plus packages and the Android `<queries>` are added on save). In code, `openUrl` opens an address '
      'outside the app (browser, phone, email or map) and `share` opens the system share sheet. The accepted schemes '
      'are in `Application.urlSchemes` (https, mailto, tel and geo by default; http is unencrypted and only fits the '
      'local network); the ones that run code or open files (javascript, file, data, intent…) never open. Nothing '
      'throws: `openUrl` returns false if the address is not allowed or did not open, and `share` returns a '
      'TShareResult (srShared, srDismissed when the sheet is closed without choosing, srOpened when the platform '
      'does not say what happened, srFailed when it did not open). openUrl only checks the scheme: if the address '
      'comes from outside, check the host too. Only share text the user can see.',
  'TColorDialog':
      'Open it in code with `execute()`, which returns true if the user chose a colour (it is then in **Color**) '
      'and false if they cancelled. The dialog has swatches, three sliders (R, G, B) and the hexadecimal value; '
      'it opens on the colour that is in Color. It lives in the main runtime: it adds no packages to the project.',
  'TWindowTitle':
      'Put it on the main form. While the form is open, the title of the Windows window stays equal to its '
      '**Caption**: it changes when the code changes the Caption and when the language changes (with CaptionKey). '
      'With **Title** filled in, that text is used instead. If another form that also has a TWindowTitle opens, '
      'that one rules until it closes. On the web it changes the title of the browser tab; on Android, the name '
      'in the recent apps list; on macOS and Linux it does nothing. On Windows it looks for the window created by '
      '`flutter create` (class FLUTTER_RUNNER_WIN32_WINDOW); in a project with its own runner it may not find it.',
  'TPopupMenu':
      'The items are made in the menu editor (double-click the icon), as with TMainMenu. Then choose the menu in '
      'the **PopupMenu** property of each control that should open it: right-click on a computer, long press on '
      'a phone. An item with sub-items opens them in the same place. The shortcuts (ShortCut) of the items work '
      'across the whole form. Text boxes (TEdit, TMemo) keep the system menu (copy, paste).',
};

const refKeywordsEn = <String, String>{
  'TChart': 'stacked bars, grouped bars, series, gaps, missing values, tooltips, TooltipFormat, TooltipValueFormat',
  'TStatusBar': 'status bar panels footer',
  'TLabel': 'text, label, caption, Text, title',
  'TButton': 'button, ElevatedButton, FilledButton, click, tap, press',
  'TMaskEdit': 'masked edit input format digits',
  'TEdit': 'edit box, text box, text field, field, input, TextField, entry, type, password, keyboard',
  'TMemo': 'long text, several lines, multiline, text area, TextField multiline, notes',
  'TCheckGroup': 'checkbox list multiple choice',
  'TCheckBox': 'check box, checkbox, tick, check, mark',
  'TListTile': 'list row, list tile, ListTile, CheckboxListTile, SwitchListTile, RadioListTile, settings, radio',
  'TComboBox': 'combo box, drop-down list, dropdown, DropdownButton, choose, select',
  'TListBox': 'simple list, list box, items, choose from the list',
  'TRadioGroup': 'options, radio, radio buttons, single choice, Radio',
  'TSplitter': 'splitter drag resize panels',
  'TPanel': 'panel, box, card, Container, Card, background',
  'TAnimatedPanel': 'animated panel, transition, AnimatedContainer, AnimatedOpacity, AnimatedSwitcher',
  'TGroupBox': 'group, group box, frame, box with a title',
  'TPaintBox': 'drawing, canvas, paint, CustomPaint',
  'TImage': 'image, picture, photo, Image.network, Image.asset, logo, avatar, CircleAvatar, zoom, InteractiveViewer',
  'TListView': 'data list, list view, ListView, ListTile, items, reorder, swipe, Dismissible',
  'TStepper': 'wizard steps progress',
  'TPageControl': 'tabs, tab control, tabbed pages, TabBar, pages',
  'THeaderControl': 'column header drag resize sections',
  'TStringGrid': 'grid, table, cells, Cells, sheet, spreadsheet',
  'TSwitch': 'switch, on/off, Switch, toggle',
  'TRating': 'rating stars score',
  'TTrackBar': 'slider, track bar, Slider, value, volume, range, RangeSlider',
  'TProgressBar': 'progress, progress bar, loading, please wait, LinearProgressIndicator, CircularProgressIndicator, indeterminate',
  'TActionList': 'action list shortcuts keyboard commands',
  'TTimer': 'timer, interval, Timer, repeat, clock',
  'TPageScroller': 'scrolling control strip arrows page horizontal vertical',
  'TScrollBox': 'scroll, scrolling, SingleChildScrollView, ListView, phone screen, pull to refresh',
  'TScrollHeader': 'header, collapse, SliverAppBar, CustomScrollView, sliver, pinned, floating, snap',
  'TScrollSection': 'section, sliver, SliverList, SliverToBoxAdapter, CustomScrollView, lazy list',
  'TToolBar': 'toolbar buttons actions horizontal vertical',
  'TFlowPanel': 'column, row, Column, Row, Wrap, layout, responsive, footer, persistentFooterButtons, OverflowBar',
  'TLayerPanel': 'layers, Stack, Positioned, Align, overlay, on top, badge, background image',
  'TLayoutBox': 'LayoutBuilder, breakpoint, responsive, width, constraints, maxWidth, wide and narrow',
  'TGridPanel': 'responsive grid, GridView, columns, cards',
  'TNavigationRail': 'navigation rail, NavigationRail, destinations, selected indicator',
  'TNavigationBar': 'navigation bar, NavigationBar, BottomNavigationBar, bottom tabs, destinations',
  'TFormHost': 'form inside a form, nested form, shell, IndexedStack',
  'TWidgetHost': 'Flutter widget, Flutter code, builder, escape hatch, embed, integrate',
  'TListSection': 'list section, iOS, CupertinoListSection, insetGrouped, TListTile',
  'TExpander': 'collapsible, expand, collapse, ExpansionTile, accordion, TCategoryPanel, more options',
  'TChip': 'chip, pill, tag, filter, Chip, FilterChip',
  'TSegmentedButton': 'segmented buttons, SegmentedButton, choice, theme',
  'TCalendar': 'calendar month day year date',
  'TDateEdit': 'date, calendar, date picker, showDatePicker, day, date range, showDateRangePicker',
  'TTimeEdit': 'time, clock, time picker, showTimePicker',
  'TAudioPlayer': 'sound, audio, music, podcast, just_audio, play',
  'TOpenDialog': 'open file, choose file, pick file, file_picker, upload, attach',
  'TAudioRecorder': 'record, microphone, recording, voice',
  'TBlocksView': 'rich content, blocks, article, paragraphs, JSON',
  'TIcon': 'icon, Icon, Material Icons',
  'TIconButton': 'icon button, IconButton',
  'TMainMenu': 'menu, menu bar, MenuBar, shortcuts',
  'TPopupMenu': 'context menu, right-click, right button, long press, showMenu, PopupMenuButton',
  'TLinks': 'open link, open address, url, browser, share, phone, email, map, url_launcher, share_plus',
  'TColorDialog': 'choose colour, color, palette, colour picker, color picker, hexadecimal, RGB',
  'TWindowTitle': 'window title, title bar, Windows, SetWindowText, browser tab, language',
  'TForm': 'form, screen, page, window, open, close, show, OnCreate, Scaffold',
  'Application': 'application, app, theme, dark mode, language, translation, routes, terminate, quit',
  'TStrings': 'text list, string list, TStringList, Items, Lines, add',
  'TAssets': 'app files, assets, text, bytes, json, audio, fonts, add file to app',
};

const refNotesEn = <String, String>{
  'text': 'The text (read and change).',
  'clear': 'Clears the content.',
  'selectAll': 'Selects all the text.',
  'controller': 'The underlying Flutter TextEditingController (for advanced uses).',
  'click': 'Does the same as tapping the component (runs OnClick).',
  'show': 'Shows the component (visible = true). On a TForm: opens the form on top of the current one.',
  'hide': 'Hides the component (visible = false).',
  'setBounds': 'Changes position and size in one call.',
  'name': 'The name given in the Object Inspector.',
  'tag': 'A free value to store whatever you like (like Tag in Delphi).',
  'parent': 'The container it is in.',
  'className': 'The name of the class (TButton…).',
  'TForm.show': 'Opens the form on top of the current one (the Back button of the phone closes it).',
  'TTreeView.nodes': 'The top-level nodes (read-only). Each TTreeNode has text, data, expanded, checked, parent, children (read-only), level, addChild(text), add(node), remove(node).',
  'TTreeView.visibleNodes': 'The nodes that show, in screen order (the children of a closed node do not count).',
  'TTreeView.selectedNode': 'The selected node (null = none).',
  'TTreeView.selectedPath': 'The chain of texts down to the selected node, like "Fruit/Apples" (empty with no selection).',
  'TTreeView.checkedNodes': 'The nodes with the box checked.',
  'TTreeView.node': 'The node of the last event (inside OnExpanded, OnCollapsed, OnNodeClick and OnCheck).',
  'TTreeView.addNode': 'Adds a top-level node and returns it. Children are added with node.addChild(text). Changing Items rebuilds the tree and loses the nodes added in code.',
  'TTreeView.removeNode': 'Removes a top-level node (and the selection, if it was in it).',
  'TTreeView.findNode': 'Finds the first node with this text (case-insensitive); null if none.',
  'TTreeView.select': 'Selects the node (opens its parents so it shows) and runs OnChange; null clears the selection.',
  'TTreeView.toggle': 'Opens the node if closed and closes it if open (a node without children does not change).',
  'TTreeView.setChecked': 'Checks or unchecks the node and all its children; parents end up checked only if all their children are.',
  'TTreeView.expandAll': 'Opens every node.',
  'TTreeView.collapseAll': 'Closes every node.',
  'TTreeView.nodesChanged': 'Tells the tree its nodes changed in code (after changing the children of a node).',
  'TTreeView.itemsProblems': 'The warnings from the last text read from Items (too many nodes or levels).',
  'TDialog.showModal': 'Opens the box and waits until it closes; returns the index of the button tapped (null if closed without choosing).',
  'TDialog.show': 'Opens the box without waiting for the result.',
  'TDialog.hide': 'Closes the open box (the pair of show).',
  'TDialog.close': 'Closes the box with this result (the button index; null = no choice). Closes only this box, and only once.',
  'TDialog.isOpen': 'Whether the box is open.',
  'TDialog.buttonIndex': 'The button tapped (inside OnButtonClick).',
  'TDialog.result': 'How the box closed (inside OnClose): the button index, or null.',
  'TBottomSheet.showModal': 'Opens the sheet and waits until it closes; returns what was passed to close (null if dismissed).',
  'TBottomSheet.show': 'Opens the sheet without waiting for the result.',
  'TBottomSheet.hide': 'Closes the open sheet (the pair of show).',
  'TBottomSheet.close': 'Closes the sheet with this result (any value). Closes only this sheet, and only once.',
  'TBottomSheet.isOpen': 'Whether the sheet is open.',
  'TBottomSheet.result': 'What was passed to close (inside OnClose).',
  'TForm.showModal': 'Opens it and waits until it closes; returns the value passed to close(value).',
  'TForm.close': 'Closes the form (goes through OnCloseQuery, if there is one). In a TFormHost it does nothing.',
  'TForm.replaceWith': 'Replaces this form with another (Back does not return to this one). Good after a login.',
  'TForm.findComponent': 'Finds a component by name.',
  'TForm.canClose': 'In OnCloseQuery, set it to false to prevent the form from closing.',
  'TForm.modalResult': 'The value passed to close().',
  'TForm.context': 'The Flutter BuildContext, for calling Flutter APIs (Navigator, Theme…).',
  'TForm.mounted': 'Whether the form is still on screen (check it after an await).',
  'TForm.widget': 'The form as a Flutter widget, to show it in a regular Flutter app.',
  'add': 'Appends and returns the position.',
  'TAssets.text': 'The text (utf-8) of a file in the app list, up to 5 MB. Invalid utf-8 raises FormatException.',
  'TAssets.bytes':
      'The bytes of a file in the app list: up to 25 MB for audio and fonts (ttf, otf, mp3, wav, ogg, m4a), 5 MB for the rest.',
  'TAssets.isDeclared': 'Tells whether the key is a file in the app list. A key looks like `assets/folder/file`, with the folder audio, data, fonts or docs, up to 3 levels.',
  'TAssets.declare': 'Replaces the file list; the generated startup calls it with the project list. Whoever calls it in their own code widens the list at their own risk.',
  'insert': 'Inserts at a position.',
  'postAndMove': 'Saves the edit in progress and only then goes to the record (from 0); returns false, and stays where it is, if saving failed. moveTo, with an edit in progress, cancels it.',
  'delete': 'Deletes the line at that position.',
  'indexOf': 'Position of the text, or -1.',
  'count': 'Number of lines.',
  'assign': 'Replaces all the lines with those of another list.',
  'beginUpdate': 'Groups several changes into a single redraw (close with endUpdate).',
  'showMessage': 'Shows a message with OK and waits until it is closed.',
  'showSnackBar': 'A short message at the bottom that goes away by itself (with an optional button, e.g. Undo).',
  'confirmDlg': 'Asks Yes/No with a title; `destructive: true` paints the button red. Returns true if confirmed.',
  'messageDlg': 'Asks with OK/Cancel; returns true on OK.',
  'inputBox': 'Asks the user for a text; returns the text (or the initial value, if canceled).',
  'pickDlg':
      'Asks to pick from a list: one tap picks and closes. Returns the item, or null if canceled (button, Esc or tapping outside). `label` gives each row\'s text, `selected` gets a check mark and `search` turns the search box on (by default, with more than 12 items).',
  'showLicenses':
      'Opens the app\'s licenses page (Flutter, Dart, packages and the DartRAD runtime); `name`, `version` and `legalese` are optional (the name is the app\'s).',
  'now': 'The current date and time.',
  'timeToStr': 'The time as text (HH:MM:SS).',
  'dateToStr': 'The date as text (DD/MM/YYYY).',
  'formatDateTime':
      'The date by a pattern (Delphi\'s FormatDateTime): `d`, `MM`, `MMM` (short month), `MMMM` (full month), `E`, `EEEE` (weekday), `y`, `yy`, `HH`, `mm`, `ss`; text in single quotes comes out as is. The ready names are `TDateFormats.long` ("November 8, 2026"), `TDateFormats.weekday` ("Wednesday, December 9") and `TDateFormats.short` ("8 NOV"); with no pattern, the long date. The language is the application\'s (Application.locale: pt, en, es, fr; with no language chosen, Portuguese) or the one given as `Locale(\'en\')`.',
  'intToStr': 'Integer to text.',
  'strToInt': 'Text to integer (error if it is not a number).',
  'strToIntDef': 'Text to integer, or the default value if it is not a number.',
  'floatToStr': 'Decimal number to text.',
  'strToFloat': 'Text to decimal number (accepts a comma).',
  'strToFloatDef': 'Text to decimal number, or the default value.',
  'terminate': 'Closes the application.',
  'refresh': 'Redraws the whole application.',
  'TItemList.refresh': 'Rebuilds the items on screen (runs the template and onItem again): for when the data in '
      'code changes without the itemCount changing. With a DataSource it is not needed.',
  'TItemGrid.refresh': 'Rebuilds the cells on screen (runs the template and onItem again): for when the data in '
      'code changes without the itemCount changing. With a DataSource it is not needed.',
  'openRoute': 'Opens an internal link: with an onRoute, it decides; without one, it opens the form of the '
      'route map (routes) entry that matches. Returns whether anything handled the path.',
  'routes': "The project's route map (rotas.json, wired in the generated main): which form opens each path, such "
      'as "/books/:id". It applies when the app has no onRoute of its own.',
  'TForm.routeParams': 'The parameters of the route that opened the form (the :name segments of the path and '
      "the query ones, as in routeParams['id']). Empty if it did not open through a route.",
};

const refSeeAlsoEn = <String, String>{
  'TScrollBox':
      '[TFlowPanel](TFlowPanel.md), [TGridPanel](TGridPanel.md) and the "Flowing layout" chapter of the manual.',
  'TFlowPanel': '[TScrollBox](TScrollBox.md), [TGridPanel](TGridPanel.md).',
  'TNavigationRail': '[TNavigationBar](TNavigationBar.md) and [TFormHost](TFormHost.md).',
  'TNavigationBar': '[TFormHost](TFormHost.md) and the "Forms and navigation" chapter of the manual.',
  'TFormHost': '[TNavigationBar](TNavigationBar.md).',
  'TForm': '[Application](Application.md), [Global routines](rotinas.md).',
  'TEdit': '[TMemo](TMemo.md), [TDateEdit](TDateEdit.md).',
  'TListView': '[TBlocksView](TBlocksView.md), [TStringGrid](TStringGrid.md).',
  'TListSection': '[TListTile](TListTile.md), [TScrollBox](TScrollBox.md).',
  'TDBImage': '[TImage](TImage.md), [TDataSource](TDataSource.md).',
  'TDBRadioGroup': '[TRadioGroup](TRadioGroup.md), [TDataSource](TDataSource.md).',
  'TDBDateEdit': '[TDateEdit](TDateEdit.md), [TDataSource](TDataSource.md).',
  'TListTile': '[TListView](TListView.md), [TCheckBox](TCheckBox.md), [TSwitch](TSwitch.md).',
};

const refExamplesEn = <String, String>{
  'TStatusBar': r'''
statusBar1.panels.assign(['Ready', 'Line 1']);
statusBar1.panels[1] = 'Line 2';''',
  'TLabel': r'''
void formCreate(TComponent sender) {
  label1.caption = 'Hello, ${Application.title}!';
  label1.fontSize = 20;
  label1.fontBold = true;
  label1.fontColor = clPrimary;
}''',
  'TRating': r'''
rating1.starCount = 5;
rating1.value = 4;
rating1.readOnly = true;''',
  'TButton': r'''
void button1Click(TComponent sender) {
  button1.enabled = false;           // avoids a double tap
  label1.caption = 'Thank you, ${edit1.text}!';
  button1.enabled = true;
}''',
  'TMaskEdit': r'''
maskEdit1.labelText = 'Postcode';
maskEdit1.editMask = '0000-000';''',
  'TEdit': r'''
void btnEntrarClick(TComponent sender) {
  if (!editEmail.text.contains('@')) {
    editEmail.errorText = 'Enter a valid email';
    return;
  }
  editEmail.errorText = '';
  showMessage('Welcome, ${editEmail.text}');
}''',
  'TSplitter': r'''
splitter1.minSize = 80;
splitter1.maxSize = 300;
splitter1.onMoved = (_) => label1.caption = panel1.width.toString();''',
  'TMemo': r'''
void btnGuardarClick(TComponent sender) {
  memo1.lines.add('New line at ${timeToStr(now())}');
  final todas = memo1.text;          // the whole text
  showSnackBar('${memo1.lines.count} lines');
}''',
  'TCheckGroup': r'''
checkGroup1.caption = 'Contacts';
checkGroup1.items.assign(['Email', 'SMS', 'Phone']);
checkGroup1.columns = 2;
checkGroup1.checkedIndices = '0,2';''',
  'TCheckBox': r'''
void checkBox1Click(TComponent sender) {
  btnContinuar.enabled = checkBox1.checked;
}''',
  'TToolBar': r'''
toolBar1.gap = 4;
toolBar1.add(TButton()..caption = 'Open');
toolBar1.add(TButton()..caption = 'Save');''',
  'TDBImage': r'''
dbImage1
  ..dataSource = dataSource1
  ..dataField = 'foto'
  ..fit = TImageFit.ifCover;''',
  'TDBRadioGroup': r'''
dbRadioGroup1
  ..items.assign(['Open', 'Closed'])
  ..values.assign(['1', '2'])
  ..dataSource = dataSource1
  ..dataField = 'estado';''',
  'TDBDateEdit': r'''
dbDateEdit1
  ..dataSource = dataSource1
  ..dataField = 'dia'
  ..allowClear = true;''',
  'TListTile': r'''
// tileEscuro: Control = tcSwitch, Caption = 'Dark mode'
void tileEscuroChange(TComponent sender) {
  Application.themeMode = tileEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}

// tilePt and tileEn: Control = tcRadio, GroupName = 'language' (checking one unchecks the other)
void tileEnChange(TComponent sender) => Application.locale = const Locale('en');''',
  'TComboBox': r'''
void formCreate(TComponent sender) {
  comboBox1.items.assign(['Lisboa', 'Porto', 'Faro']);
  comboBox1.itemIndex = 0;
}

void comboBox1Change(TComponent sender) {
  label1.caption = 'You chose ${comboBox1.text}';
}''',
  'TListBox': r'''
void btnJuntarClick(TComponent sender) {
  if (edit1.text.isNotEmpty) listBox1.items.add(edit1.text);
  edit1.clear();
}''',
  'TRadioGroup': r'''
void radioGroup1Click(TComponent sender) {
  label1.caption = 'Option: ${radioGroup1.text} (position ${radioGroup1.itemIndex})';
}''',
  'TActionList': r'''
actionList1.items.assign(['Save=Ctrl+S', 'Close']);
actionList1.onExecute = (_) => label1.caption = actionList1.actionName;
actionList1.execute(0);''',
  'TTimer': r'''
void timer1Timer(TComponent sender) {
  labelHora.caption = timeToStr(now());   // Interval = 1000 → every second
}''',
  'TListView': r'''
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
}''',
  'THeaderControl': r'''
headerControl1.sections.assign(['Name', 'City']);
headerControl1.onSectionResize = (_) {
  final i = headerControl1.itemIndex;
  label1.caption = headerControl1.widthOf(i).toString();
};''',
  'TStringGrid': r'''
void formCreate(TComponent sender) {
  stringGrid1.setCell(0, 0, 'Name');
  stringGrid1.setCell(1, 0, 'Age');
  stringGrid1.setCell(0, 1, 'Ana');
  stringGrid1.setCell(1, 1, '31');
}''',
  'TStepper': r'''
stepper1.items.assign(['Account', 'Summary']);
stepper1.itemIndex = 0;
stepper1.onFinish = (_) => label1.caption = 'Done';''',
  'TPageControl': r'''
void btnSeguinteClick(TComponent sender) {
  pageControl1.activePageIndex = 1;   // or tabSheet2.activate();
}''',
  'TPageScroller': r'''
pageScroller1.direction = TFlowDirection.fdColumn;
pageScroller1.step = 80;''',
  'TScrollBox': r'''
// Pull to refresh: if the event is async, the spinner stays until it finishes.
Future<void> scrollBox1Refresh(TComponent sender) async {
  await carregarAvisos();
}''',
  'TNavigationRail': r'''
void formCreate(TComponent sender) {
  navigationRail1.leading = button1;
  navigationRail1.trailing = label1;
}

void navigationRail1Change(TComponent sender) {
  hostMain.form = navigationRail1.itemIndex == 0 ? TFormInicio() : TFormAgenda();
}''',
  'TNavigationBar': r'''
void navBar1Change(TComponent sender) {
  hostMain.form = switch (navBar1.itemIndex) {
    0 => TFormInicio(),
    1 => TFormAgenda(),
    _ => TFormDefinicoes(),
  };
}''',
  'TWidgetHost': r'''
// import 'package:flutter/material.dart'; at the top of the unit
void formCreate(TComponent sender) {
  widgetHost1.builder = (context) => const Center(child: FlutterLogo(size: 96));
  // With components inside the host: buildChild gives them in a column, buildChildren gives the list.
  hostCartao.builder = (context) => Card(child: hostCartao.buildChild(context));
}''',
  'TListSection': r'''
listSection1
  ..insetGrouped = true
  ..header = 'Account'
  ..footer = 'Tap to edit your details.';
listSection1.add(TListTile()
  ..style = TListTileStyle.lsCupertino
  ..caption = 'Profile'
  ..chevron = true);''',
  'TExpander': r'''
void expander1Change(TComponent sender) {
  label1.caption = expander1.expanded ? 'Open' : 'Closed';
}''',
  'TSwitch': r'''
void switchEscuroClick(TComponent sender) {
  Application.themeMode = switchEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}''',
  'TPaintBox': r'''
// import 'dart:ui';
void paintBox1Paint(TComponent sender) {
  final box = sender as TPaintBox;
  box.canvas!.drawCircle(box.paintSize.center(Offset.zero), 12, Paint());
}''',
  'TImage': r'''
void formCreate(TComponent sender) {
  image1.picture = 'https://picsum.photos/400/200';   // assets/… or http…; loading and error already drawn
  image1.fit = TImageFit.ifCover;
}''',
  'TCalendar': r'''
calendar1.firstDate = '2026-01-01';
calendar1.lastDate = '2026-12-31';
calendar1.date = DateTime(2026, 4, 16);''',
  'TAnimatedPanel': r'''
void showSummary() {
  animatedPanel1.width = 320;
  animatedPanel1.padding = 16;
  titulo1.visible = false;
  resumo1.visible = true;
}''',
  'TDateEdit': r'''
void dateEdit1Change(TComponent sender) {
  final d = dateEdit1.date;            // DateTime? (null = empty)
  final end = dateEdit1.range ? dateEdit1.endDate : null;
  label1.caption = d == null ? 'No date' : dateToStr(d);
  if (d != null && end != null) label1.caption += ' – ${dateToStr(end)}';
}''',
  'TMenuItem': r'''
// In the context menu OnPopup handler, before showing the history.
mnuGuardar
  ..caption = 'Save'
  ..subtitle = 'Watch later'
  ..itemHeight = 48
  ..iconSize = 16
  ..iconGap = 6
  ..fontSize = 13;''',
  'TPopupMenu': r'''
// In the inspector: ListView1.PopupMenu = PopupMenu1. Before it opens, adjust the items:
void popupMenu1Popup(TComponent sender) {
  mnuApagar.enabled = listView1.itemIndex >= 0;
}

void mnuApagarClick(TComponent sender) {
  showMessage('Delete item ${listView1.itemIndex}');
}

// Open it in code, at a point of the screen:
void buttonMaisClick(TComponent sender) {
  popupMenu1.popup(200, 120);
}''',
  'TColorDialog': r'''
Future<void> btnCorClick(TComponent sender) async {
  colorDialog1.color = panel1.color ?? clWhite;   // opens on the current colour
  if (await colorDialog1.execute()) {
    panel1.color = colorDialog1.color;
  }
}''',
  'TWindowTitle': r'''
// Just put the component on the main form. The title follows the Caption:
void listView1Change(TComponent sender) {
  caption = 'Customers (${listView1.items.length})';   // the window now says the same
}''',
  'TLinks': r'''
Future<void> btnSiteClick(TComponent sender) async {
  if (!await links1.openUrl('https://example.org/times')) {
    showSnackBar('Could not open the address.');
  }
}

Future<void> btnShareClick(TComponent sender) async {
  final r = await links1.share('Sunday service at 10:30', subject: 'Church');
  if (!r.opened) showSnackBar('Could not share.');
}''',
  'TOpenDialog': r'''
Future<void> btnAnexarClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    final bytes = await openDialog1.files.first.readBytes();
    showSnackBar('${openDialog1.files.first.name}: ${bytes.length} bytes');
  }
}''',
  'TAudioPlayer': r'''
void formCreate(TComponent sender) {
  audioPlayer1.url = 'https://exemplo.org/hino.mp3';
  audioPlayer1.title = 'Entrance hymn';
}''',
  'TForm': r'''
// Open another form (import 'form2.dart'; is added automatically on save):
void btnAbrirClick(TComponent sender) {
  TForm2().show();
}

// Open and wait for the answer:
Future<void> btnEscolherClick(TComponent sender) async {
  final r = await TFormEscolha().showModal();   // in the other one: close('blue');
  if (r != null) label1.caption = 'You chose $r';
}

// Ask before closing (also on the Back button of the phone):
Future<void> formCloseQuery(TComponent sender) async {
  if (alterado) canClose = await confirmDlg('Leave without saving?', 'Your changes will be lost.');
}''',
  'Application': r'''
// lib/app/arranque.dart (Project ▸ Project options ▸ Startup: app/arranque.dart#arrancar)
Future<void> arrancar() async {
  Application.title = 'My app';
  Application.seedColor = const Color(0xFF6C217E);
  Application.themeMode = TThemeMode.tmSystem;
}''',
  'TStrings': r'''
listBox1.items.beginUpdate();
listBox1.items.clear();
for (final nome in ['Ana', 'Bruno', 'Carla']) {
  listBox1.items.add(nome);
}
listBox1.items.endUpdate();
final i = listBox1.items.indexOf('Bruno');   // 1''',
  'TAssets': r'''
Future<void> btnCarregarClick(TComponent sender) async {
  // Files in the app list (Project ▸ Add file to app)
  final texto = await TAssets.text('assets/data/horarios.json');
  final hino = await TAssets.bytes('assets/audio/hino.mp3');
  memo1.text = '${texto.length} characters, ${hino.length} bytes';
}''',
  'rotinas': r'''
Future<void> btnApagarClick(TComponent sender) async {
  final idade = strToIntDef(editIdade.text, 0);
  if (idade < 18) {
    await showMessage('Adults only.');
    return;
  }
  if (await confirmDlg('Delete the record?', 'This cannot be undone.', confirm: 'Delete', destructive: true)) {
    showSnackBar('Deleted at ${timeToStr(now())}');
  }
}''',
};
