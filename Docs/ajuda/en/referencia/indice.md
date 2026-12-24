# Component reference

Keywords: palette, components, component list, properties, events, reference, API.

Each page says what the component is for, its Object Inspector properties (with the name used in code), its events and the methods you use in code. In the IDE, select a component and press **F1** to open its page.

## Standard page

On the palette, the Standard page has the basic components: text, buttons, edit boxes, lists and panels.

- [TMainMenu](TMainMenu.md): Main menu (double-click: menu editor)
- [TPopupMenu](TPopupMenu.md): Context menu: right-click or long press (double-click: menu editor)
- [TLabel](TLabel.md): Static text
- [TButton](TButton.md): Button
- [TIcon](TIcon.md): Material icon (by name)
- [TIconButton](TIconButton.md): Icon-only button (Hint = tooltip and name for screen readers)
- [TEdit](TEdit.md): Single-line text box
- [TMemo](TMemo.md): Multi-line text
- [TDateEdit](TDateEdit.md): Date (opens the calendar)
- [TTimeEdit](TTimeEdit.md): Time (opens the clock)
- [TCheckBox](TCheckBox.md): Check box
- [TListTile](TListTile.md): Material 3 list row (title, subtitle, icons; with a check box, switch or radio)
- [TComboBox](TComboBox.md): Drop-down list
- [TListBox](TListBox.md): List of items
- [TPanel](TPanel.md): Panel (container)
- [TRadioGroup](TRadioGroup.md): Group of options (only one selected)
- [TGroupBox](TGroupBox.md): Titled box (container)
- [TRichLabel](TRichLabel.md): Text with bold, color, underline and link spans (optional unit, no packages)
- [TRadioButton](TRadioButton.md): Radio button: those in the same group are exclusive (optional unit, no packages)
- [TCheckGroup](TCheckGroup.md): Group of checkboxes
- [TMaskEdit](TMaskEdit.md): Text field with an input mask

## Additional page

On the palette, the Additional page has the additional components: images, data-bound lists, grids, tabs, dates.

- [TSwitch](TSwitch.md): Switch
- [TProgressBar](TProgressBar.md): Progress bar
- [TActivityIndicator](TActivityIndicator.md): Spinner or percentage circle (optional unit, no packages)
- [TDivider](TDivider.md): Horizontal or vertical dividing line, optional caption (optional unit, no packages)
- [TNumberBox](TNumberBox.md): Number box with limits and − and + buttons (optional unit, no packages)
- [TSearchBox](TSearchBox.md): Search box with delay, suggestions and data filter (optional unit, no packages)
- [TRichEdit](TRichEdit.md): Markdown editor with a formatting toolbar and a preview (optional unit, no packages)
- [TSecretEdit](TSecretEdit.md): Write-only field for a secret: it shows whether one is set, never the value (optional unit, no packages)
- [TBlocksEditor](TBlocksEditor.md): Block editor for content (paragraphs, headings, quotes, lists, images), each block with a stable ID (optional unit, no packages)
- [TTrackBar](TTrackBar.md): Slider
- [TImage](TImage.md): Image
- [TPageControl](TPageControl.md): Tabs with pages (right-click: new page)
- [TStringGrid](TStringGrid.md): Text grid (Rows: one line per row, cells separated by ;)
- [TChip](TChip.md): Chip: label, action, or filter (the width is that of the text)
- [TSegmentedButton](TSegmentedButton.md): Segmented buttons: one option out of a few (e.g. the theme)
- [TCarousel](TCarousel.md): Image carousel (banners, photos), with or without data
- [TChart](TChart.md): Grouped or stacked bar, line, area, or pie chart with optional gaps in Values and customizable tooltips (no packages)
- [TMapView](TMapView.md): Map with markers (optional unit: flutter_map, OpenStreetMap)
- [TAudioPlayer](TAudioPlayer.md): Audio player (optional unit: adds just_audio to the project)
- [TListView](TListView.md): Data-bound list (TListItem items in code, or Lines in the Object Inspector)
- [TBlocksView](TBlocksView.md): Rich content in blocks (paragraph, heading, quote, list, image)
- [TWidgetHost](TWidgetHost.md): Shows a Flutter widget (written in WidgetCode or set in code in the builder)
- [TTreeView](TTreeView.md): Tree of nodes from indented text or from code (optional unit, no packages)
- [TPaintBox](TPaintBox.md): Custom drawing surface with OnPaint
- [TRating](TRating.md): Star rating
- [TCalendar](TCalendar.md): Monthly calendar on the form

## Layout page

On the palette, the Layout page has the containers that lay out their children in order (screens that adapt) and navigation.

- [TNavigationRail](TNavigationRail.md): Side navigation rail with icons, labels and selection indicator
- [TNavigationBar](TNavigationBar.md): Navigation bar (at the bottom on phones, at the top on wide screens)
- [TFormHost](TFormHost.md): Shows another form inside this one (chosen in code)
- [TFlowPanel](TFlowPanel.md): Panel that lays out its children in a column, row or Material footer
- [TGridPanel](TGridPanel.md): Grid that changes its number of columns with the screen width
- [TScrollBox](TScrollBox.md): Area that scrolls vertically, with its children in a column
- [TScrollHeader](TScrollHeader.md): Header that collapses, inside a TScrollBox (SliverAppBar); its children are the actions
- [TScrollSection](TScrollSection.md): Section of a TScrollBox: a block or a lazy list (slivers)
- [TLayoutBox](TLayoutBox.md): The LayoutBuilder: the children are chosen by the width of the box (VisibleFromWidth/UntilWidth)
- [TLayerPanel](TLayerPanel.md): Layer panel (the Stack): the children on top of each other, the first one at the bottom
- [TDrawer](TDrawer.md): Side drawer: opens from the title bar menu button (like Flutter's Drawer)
- [TDialog](TDialog.md): Dialog box: the children are the content; opens with showModal (optional unit, no packages)
- [TBottomSheet](TBottomSheet.md): Sheet that rises from the bottom: the children are the content; opens with showModal (optional unit, no packages)
- [TListSection](TListSection.md): iOS list section with a header, rows and footer
- [TExpander](TExpander.md): Collapsible panel: tapping the header opens or closes the content
- [TStepper](TStepper.md): Step-by-step wizard
- [THeaderControl](THeaderControl.md): Header with resizable sections
- [TSplitter](TSplitter.md): Adjustable divider between panels
- [TToolBar](TToolBar.md): Scrollable toolbar
- [TStatusBar](TStatusBar.md): Status bar with text or panels
- [TPageScroller](TPageScroller.md): Scrolling control strip with arrow buttons
- [TAnimatedPanel](TAnimatedPanel.md): Panel with size, colour, opacity and content transitions

## Data page

On the palette, the Data page has the data components bound to controls, as in Delphi: in-memory tables, REST APIs and Supabase.

- [TMemTable](TMemTable.md): In-memory table (records in JSON or set in code), kept in a file with FileName
- [TDataSource](TDataSource.md): Links a dataset to the controls
- [TDBText](TDBText.md): Text bound to a field
- [TDBEdit](TDBEdit.md): Text box bound to a field
- [TDBImage](TDBImage.md): Image from a binary field in the current record
- [TDBRadioGroup](TDBRadioGroup.md): Radio group bound to a field in the current record
- [TDBDateEdit](TDBDateEdit.md): Date picker bound to a date field in the current record
- [TDBCheckBox](TDBCheckBox.md): Check box bound to a field (optional unit, no packages)
- [TEditableRows](TEditableRows.md): Editable rows bound to a dataset, with per-row validation (optional unit, no packages)
- [TDBMemo](TDBMemo.md): Memo bound to a text field (optional unit, no packages)
- [TDBComboBox](TDBComboBox.md): Drop-down list bound to a text field (optional unit, no packages)
- [TDBLookupComboBox](TDBLookupComboBox.md): Drop-down that shows another table and stores its key (optional unit, no packages)
- [TDBListView](TDBListView.md): Data-bound list: one item per record
- [TDBGrid](TDBGrid.md): Data-bound grid: one row per record, with a colour or icon per cell
- [TItemList](TItemList.md): List with an item template: its children are one item, repeated per record (or in code)
- [TItemGrid](TItemGrid.md): Grid with an item template: its children are one cell, repeated per record (or in code)
- [TDBNavigator](TDBNavigator.md): Buttons to navigate and edit the data
- [TRESTClient](TRESTClient.md): REST API server (optional unit: http)
- [TRESTRequest](TRESTRequest.md): Request to a REST API; the response can fill a dataset
- [TSupabaseConnection](TSupabaseConnection.md): Connection to a Supabase project (URL and public key)
- [TSupabaseStorage](TSupabaseStorage.md): Upload files to Supabase storage (path, type and size checked)
- [TSupabaseTable](TSupabaseTable.md): Supabase table as a dataset (read, save, delete)

## System page

On the palette, the System page has the non-visual components: timer, sound, files, recording.

- [TTimer](TTimer.md): Timer (non-visual)
- [TTextos](TTextos.md): The texts used in code in one language (text=translation), for TTextos.tr() and TTextos.trf()
- [TOpenDialog](TOpenDialog.md): Open file dialog (optional unit: file_picker)
- [TSaveDialog](TSaveDialog.md): Save file dialog: saves the bytes the app gives it (optional unit: file_picker)
- [TSelectDirectoryDialog](TSelectDirectoryDialog.md): Choose folder dialog (optional unit: file_picker; not on the web)
- [TLinks](TLinks.md): Open links and share (optional unit: url_launcher and share_plus)
- [TColorDialog](TColorDialog.md): Colour picker dialog (non-visual)
- [TWindowTitle](TWindowTitle.md): The window title follows the form Caption (optional unit: ffi)
- [TAudioRecorder](TAudioRecorder.md): Microphone audio recorder (optional unit: record)
- [TActionList](TActionList.md): Form actions and keyboard shortcuts

## Components that live inside others

They are not on the palette: you create them from the component that contains them (right-click).

- [TMenuItem](TMenuItem.md): 
- [TNavItem](TNavItem.md): 
- [TTabSheet](TTabSheet.md): 

## Other pages

- [TForm](TForm.md): the form (screen), its events and how to open and close forms.
- [Application](Application.md): the whole application (theme, languages, routes, images).
- [TStrings](TStrings.md): the text lists (Items, Lines).
- [TAssets](TAssets.md): the files the app carries, read in code (text and bytes).
- [Global routines](rotinas.md): showMessage, confirmDlg, intToStr and friends.
- [Colors](cores.md): clRed, clPrimary and the other colors you write in code.
- [Common properties](comuns.md): position, size, Align, Anchors, Visible, Font… (the same in every component).
