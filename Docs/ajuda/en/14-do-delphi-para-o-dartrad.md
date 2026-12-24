# From Delphi to DartRAD

Keywords: Delphi, VCL, Pascal, Object Pascal, Lazarus, migrate, equivalent, TStringList, ShowMessage, IntToStr, Format, begin end, procedure, var, nil, Self, Sender, uses, unit, dfm, Free, try finally.

If you already program in Delphi, almost everything will look familiar. The differences are in the **language**
(Dart instead of Pascal) and in the fact that the app is Flutter (it runs on Windows, Android and the Web).

## The IDE

| Delphi | DartRAD |
|---|---|
| Tool Palette | Palette (Standard, Additional, Layout, System pages) |
| Object Inspector (Properties / Events) | Object Inspector, the same (F11) |
| Structure | Structure |
| `.dfm` | `.rform` (JSON) |
| the unit's `.pas` | `form1.dart` (your code) + `form1.g.dart` (generated) |
| `.dpr` / `.dproj` | `.radproj` + `lib/main.dart` (generated) |
| F9 / Ctrl+F9 / Ctrl+F2 / F12 | the same |
| `uses Unit2;` | `import 'form2.dart';` (added automatically for forms) |
| Double-click a button → `Button1Click` | the same: `void button1Click(TComponent sender)` |

## The language

| Object Pascal | Dart |
|---|---|
| `procedure TForm1.Button1Click(Sender: TObject);` | `void button1Click(TComponent sender) { ... }` |
| `begin ... end;` | `{ ... }` |
| `var i: Integer;` | `var i = 0;` or `int i = 0;` |
| `Label1.Caption := 'Hello';` | `label1.caption = 'Hello';` |
| `if A = B then ... else ...;` | `if (a == b) { ... } else { ... }` |
| `for i := 0 to N - 1 do` | `for (var i = 0; i < n; i++)` |
| `for S in Lista do` | `for (final s in lista)` |
| `while ... do` / `repeat ... until` | `while (...) {}` / `do {} while (...);` |
| `case X of 1: ...; end;` | `switch (x) { case 1: ... }` or the `switch` expression |
| `nil` | `null` (types with `?` accept null: `String?`) |
| `Self` | `this` (almost always implicit) |
| `Sender as TButton` | `sender as TButton` |
| `'Text ' + IntToStr(N)` | `'Text $n'` or `'Text ${obj.valor}'` |
| `Format('%d items', [N])` | `'$n items'` |
| `try ... finally ... end;` | `try { ... } finally { ... }` |
| `try ... except on E: Exception do ... end;` | `try { ... } catch (e) { ... }` |
| `Obj.Free;` | not needed (there is garbage collection) |
| `const MAX = 10;` | `const max = 10;` |
| `TList<T>` / `TDictionary<K,V>` | `List<T>` / `Map<K, V>` |
| `Application.ProcessMessages` | `await` (asynchronous code does not block the screen) |

## Components and routines

| VCL | DartRAD |
|---|---|
| `TStringList`, `Items`, `Lines` | `TStrings`: `add`, `insert`, `delete`, `indexOf`, `count`, `text`, `beginUpdate`/`endUpdate` |
| `ShowMessage('x')` | `showMessage('x')` (`await` to wait until it closes) |
| `MessageDlg(..., mtConfirmation, [mbYes, mbNo], 0) = mrYes` | `await confirmDlg('Title', 'Question')` |
| `InputBox` | `await inputBox('Title', 'Question')` |
| `IntToStr`, `StrToInt`, `StrToIntDef`, `FloatToStr`, `StrToFloat` | the same, with a lowercase initial: `intToStr`… |
| `Now`, `DateToStr`, `TimeToStr` | `now()`, `dateToStr(d)`, `timeToStr(d)` |
| `Form2.Show` / `Form2.ShowModal` | `TForm2().show()` / `await TForm2().showModal()` |
| `ModalResult := mrOk` | `close(resultado)` |
| `OnCloseQuery` + `CanClose := False` | the same: `canClose = false` |
| `Application.Terminate` | `Application.terminate()` |
| `Tag` | `tag` (accepts any object) |
| `Cells[c, r]` (TStringGrid) | `cell(c, r)` / `setCell(c, r, v)` |
| `TTimer.Interval` / `OnTimer` | the same |
| `TPageControl.ActivePageIndex` | `activePageIndex` |
| `TCategoryPanel` | `TExpander` |
| `TFlowPanel` / `TGridPanel` | the same idea, but they adapt to the screen (see [Flowing layout](05-layout-que-flui.md)) |
| `Align`, `Anchors` | the same |

## What is different

- **Asynchronous**: calls to the internet, to the database and to dialogs return a `Future`; use `async`/`await`.
  The screen never freezes.
- **No Invalidate/Repaint**: changing a property redraws the component.
- **Screens that change size**: on a phone the width changes and the text may be larger; prefer the
  containers of the Layout page to fixed positions.
- **Packages**: instead of third-party components installed in the IDE, you use packages from pub.dev
  (`pubspec.yaml`) and, for the visual ones, TWidgetHost.
- **Database**: there is no TDataSet/TDBGrid. Use a package (sqflite, drift, supabase…) in a service in
  `lib/app/` and show the data in a TListView or TStringGrid.
