# Do Delphi para o DartRAD

Palavras-chave: Delphi, VCL, Pascal, Object Pascal, Lazarus, migrar, equivalente, TStringList, ShowMessage, IntToStr, Format, begin end, procedure, var, nil, Self, Sender, uses, unit, dfm, Free, try finally.

Se já programas em Delphi, quase tudo te vai parecer familiar. As diferenças estão na **linguagem** (Dart em
vez de Pascal) e no facto de a app ser Flutter (corre em Windows, Android e Web).

## O IDE

| Delphi | DartRAD |
|---|---|
| Tool Palette | Paleta (páginas Standard, Additional, Layout, System) |
| Object Inspector (Properties / Events) | Inspetor de objetos, igual (F11) |
| Structure | Estrutura |
| `.dfm` | `.rform` (JSON) |
| `.pas` da unidade | `form1.dart` (o teu código) + `form1.g.dart` (gerado) |
| `.dpr` / `.dproj` | `.radproj` + `lib/main.dart` (gerado) |
| F9 / Ctrl+F9 / Ctrl+F2 / F12 | iguais |
| `uses Unit2;` | `import 'form2.dart';` (acrescentado sozinho para formulários) |
| Duplo clique num botão → `Button1Click` | igual: `void button1Click(TComponent sender)` |

## A linguagem

| Object Pascal | Dart |
|---|---|
| `procedure TForm1.Button1Click(Sender: TObject);` | `void button1Click(TComponent sender) { ... }` |
| `begin ... end;` | `{ ... }` |
| `var i: Integer;` | `var i = 0;` ou `int i = 0;` |
| `Label1.Caption := 'Olá';` | `label1.caption = 'Olá';` |
| `if A = B then ... else ...;` | `if (a == b) { ... } else { ... }` |
| `for i := 0 to N - 1 do` | `for (var i = 0; i < n; i++)` |
| `for S in Lista do` | `for (final s in lista)` |
| `while ... do` / `repeat ... until` | `while (...) {}` / `do {} while (...);` |
| `case X of 1: ...; end;` | `switch (x) { case 1: ... }` ou a expressão `switch` |
| `nil` | `null` (tipos com `?` aceitam null: `String?`) |
| `Self` | `this` (quase sempre implícito) |
| `Sender as TButton` | `sender as TButton` |
| `'Texto ' + IntToStr(N)` | `'Texto $n'` ou `'Texto ${obj.valor}'` |
| `Format('%d itens', [N])` | `'$n itens'` |
| `try ... finally ... end;` | `try { ... } finally { ... }` |
| `try ... except on E: Exception do ... end;` | `try { ... } catch (e) { ... }` |
| `Obj.Free;` | não é preciso (há recolha de lixo) |
| `const MAX = 10;` | `const max = 10;` |
| `TList<T>` / `TDictionary<K,V>` | `List<T>` / `Map<K, V>` |
| `Application.ProcessMessages` | `await` (o código assíncrono não bloqueia o ecrã) |

## Componentes e rotinas

| VCL | DartRAD |
|---|---|
| `TStringList`, `Items`, `Lines` | `TStrings`: `add`, `insert`, `delete`, `indexOf`, `count`, `text`, `beginUpdate`/`endUpdate` |
| `ShowMessage('x')` | `showMessage('x')` (`await` para esperar que feche) |
| `MessageDlg(..., mtConfirmation, [mbYes, mbNo], 0) = mrYes` | `await confirmDlg('Título', 'Pergunta')` |
| `InputBox` | `await inputBox('Título', 'Pergunta')` |
| `IntToStr`, `StrToInt`, `StrToIntDef`, `FloatToStr`, `StrToFloat` | iguais, com minúscula: `intToStr`… |
| `Now`, `DateToStr`, `TimeToStr` | `now()`, `dateToStr(d)`, `timeToStr(d)` |
| `Form2.Show` / `Form2.ShowModal` | `TForm2().show()` / `await TForm2().showModal()` |
| `ModalResult := mrOk` | `close(resultado)` |
| `OnCloseQuery` + `CanClose := False` | igual: `canClose = false` |
| `Application.Terminate` | `Application.terminate()` |
| `Tag` | `tag` (aceita qualquer objeto) |
| `Cells[c, r]` (TStringGrid) | `cell(c, r)` / `setCell(c, r, v)` |
| `TTimer.Interval` / `OnTimer` | iguais |
| `TPageControl.ActivePageIndex` | `activePageIndex` |
| `TCategoryPanel` | `TExpander` |
| `TFlowPanel` / `TGridPanel` | iguais na ideia, mas adaptam-se ao ecrã (ver [Layout que flui](05-layout-que-flui.md)) |
| `Align`, `Anchors` | iguais |

## O que é diferente

- **Assíncrono**: chamadas à internet, à base de dados e aos diálogos devolvem `Future`; usa `async`/`await`.
  O ecrã nunca fica bloqueado.
- **Sem Invalidate/Repaint**: mudar uma propriedade redesenha o componente.
- **Ecrãs que mudam de tamanho**: no telemóvel a largura muda e a letra pode estar maior; prefere os
  contentores da página Layout a posições fixas.
- **Pacotes**: em vez de componentes de terceiros instalados no IDE, usam-se pacotes do pub.dev
  (`pubspec.yaml`) e, para os visuais, o TWidgetHost.
- **Base de dados**: não há TDataSet/TDBGrid. Usa um pacote (sqflite, drift, supabase…) num serviço em
  `lib/app/` e mostra os dados num TListView ou TStringGrid.
