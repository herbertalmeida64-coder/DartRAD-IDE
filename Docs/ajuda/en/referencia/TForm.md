# TForm (the form)


Each screen of the application is a form: `lib/forms/form1.rform` (the design, like the .dfm), `form1.g.dart` (generated, do not edit) and `form1.dart` (your code, `class TForm1 extends TForm1Base`).


Keywords: TForm, Form, form, screen, page, window, open, close, show, OnCreate, Scaffold.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Caption | `caption` | text | '' | Title of the window and of the app's title bar. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| Width | `width` | integer | 480 | Width of the form area, excluding the window borders. |
| Height | `height` | integer | 360 | Height of the form area, excluding the title bar and the menu. |
| Color | `color` | color | clDefault | Background color of the form. clDefault uses the color of the project's style. |
| TitleBar | `titleBar` | True/False | True | Shows the bar with the Caption at the top of the app. |
| TitleBarHeight | `titleBarHeight` | integer | 44 | Title bar height in pixels. When unset, the compact Material bar is 44 px high, or 56 px with Flutter sizing enabled in the project. Large titles and the iOS bar keep their own heights. |
| LargeTitle | `largeTitle` | TLargeTitle | ltNone | Material 3 large title: the bar is 64 px tall and the Caption shows large at the top of the content; on scrolling, the large title leaves the screen and the one in the bar appears. ltMedium opens at 112 px, ltLarge at 152 (Flutter's SliverAppBar.medium and .large). It scrolls with the TScrollBox that fills the form (Align = alClient), also inside an alClient TPanel (a frame around the list), or with the form itself; with no content that scrolls it stays open. With it, TitleBarHeight does not count. It does not show in the designer. |
| PageStyle | `pageStyle` | TPageStyle | psMaterial | The page style: psMaterial (the default), with the Material bar, or psCupertino, the iOS page (the CupertinoPageScaffold with the CupertinoNavigationBar): the Caption in the middle of the bar, the left button (TitleBarSide = tsLeading) and the bar actions (InTitleBar) on the sides, and the iOS "back" when the form was opened on top of another (a tsLeading button takes its place). The body, the main menu and the shortcuts stay the same. The iOS bar is always 44 high (TitleBarHeight does not apply) and there is no large title (LargeTitle) or classic theme. A TDrawer opens with open() (e.g. from a tsLeading button) or with the edge swipe: the iOS bar does not add the menu button. |
| IosLargeTitle | `iosLargeTitle` | True/False | False | With PageStyle = psCupertino, the iOS bar with a large title (Flutter's CupertinoNavigationBar.large): 96 px high, the 44 of the bar and the 52 of the title, which does not collapse on scroll. Without it the bar is 44 px. |
| AutoScroll | `autoScroll` | True/False | True | If the screen is shorter than the form (phones), allows scrolling. |
| DialogAutoHeight | `dialogAutoHeight` | True/False | False | Counts when the form opens with showModal, and in widget() (in a Flutter app made outside DartRAD), which returns the same window, centred. On, the dialog is as tall as its content (like a Flutter AlertDialog) and the Caption is shown as a dialog title. alTop children go at the top and alBottom ones at the bottom; the alClient child (a TFlowPanel or a TScrollBox) goes in the middle and scrolls if the dialog does not fit on the screen. Off, showModal uses the design Width and Height. The designer always shows the design Height. |
| DialogContentWidth | `dialogContentWidth` | True/False | False | Only with DialogAutoHeight. On, the dialog is as wide as its content (like a Flutter AlertDialog), between 280 and 560 px (the Material 3 maximum), instead of the designed Width: a long text widens it until it fits on one line (and, with WordWrap, wraps from 560 on). The width comes from texts, buttons and fields; controls that adapt to the width (TMemo, TCheckBox, TRadioGroup, lists) do not widen it. With children at fixed positions, the middle measures the Width. |

Values of `TLargeTitle`: `ltNone`, `ltMedium`, `ltLarge` (in code: `TLargeTitle.ltNone`).
Values of `TPageStyle`: `psMaterial`, `psCupertino` (in code: `TPageStyle.psMaterial`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void form1Create(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnCreate | `onCreate` | Fires once, when the form is created: a good place for initial values. |
| OnShow | `onShow` | Fires every time the form is shown. |
| OnClose | `onClose` | Fires when the form closes. |
| OnCloseQuery | `onCloseQuery` | Fires before the form closes (Close or the phone's Back button). Set canClose = false to prevent it (e.g. after asking "Leave without saving?" with confirmDlg). It can be async. |
| OnLocaleChange | `onLocaleChange` | Fires when the app's language changes while the form is open: rebuild here the texts assembled in code (those with CaptionKey update by themselves). |

## In code

Besides the properties above (with the name used in code), the component has:

- `canClose`: property, `bool`. In OnCloseQuery, set it to false to prevent the form from closing.
- `className`: property, `String`. The name of the class (TButton…).
- `close([resultado])`: method, `void`. Closes the form (goes through OnCloseQuery, if there is one). In a TFormHost it does nothing.
- `context`: property, `BuildContext?`. The Flutter BuildContext, for calling Flutter APIs (Navigator, Theme…).
- `findComponent(nome)`: method, `TComponent?`. Finds a component by name.
- `mainMenu`: property, `TMainMenu?`.
- `modalResult`: property, `Object?`. The value passed to close().
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `replaceWith(outroForm)`: method, `Future<void>`. Replaces this form with another (Back does not return to this one). Good after a login.
- `routeParams`: property, `Map<String, String>`. The parameters of the route that opened the form (the :name segments of the path and the query ones, as in routeParams['id']). Empty if it did not open through a route.
- `show()`: method, `Future<void>`. Opens the form on top of the current one (the Back button of the phone closes it).
- `showModal()`: method, `Future<Object?>`. Opens it and waits until it closes; returns the value passed to close(value).
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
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
}
```

See also: [Application](Application.md), [Global routines](rotinas.md).

