# Global routines

Runtime functions (`lib/rad/dartrad.dart`) that you can use in any form, like the VCL ones (ShowMessage, IntToStr…). In the editor, **Ctrl+Space** lists them.

Keywords: showMessage, ShowMessage, message, dialog, confirm, MessageDlg, InputBox, convert number, IntToStr, StrToInt, date, time, Now.

| Routine | Returns | What it is for |
|---|---|---|
| `showMessage(mensagem)` | `Future<void>` | Shows a message with OK and waits until it is closed. |
| `showSnackBar(mensagem, {action, onAction})` | `void` | A short message at the bottom that goes away by itself (with an optional button, e.g. Undo). |
| `confirmDlg(titulo, mensagem, {confirm, cancel, destructive})` | `Future<bool>` | Asks Yes/No with a title; `destructive: true` paints the button red. Returns true if confirmed. |
| `messageDlg(mensagem)` | `Future<bool>` | Asks with OK/Cancel; returns true on OK. |
| `inputBox(titulo, pergunta, [valor])` | `Future<String>` | Asks the user for a text; returns the text (or the initial value, if canceled). |
| `pickDlg(titulo, itens, {label, selected, cancel, emptyText, search})` | `Future<T?>` | Asks to pick from a list: one tap picks and closes. Returns the item, or null if canceled (button, Esc or tapping outside). `label` gives each row's text, `selected` gets a check mark and `search` turns the search box on (by default, with more than 12 items). |
| `showLicenses({name, version, legalese})` | `Future<void>` | Opens the app's licenses page (Flutter, Dart, packages and the DartRAD runtime); `name`, `version` and `legalese` are optional (the name is the app's). |
| `now()` | `DateTime` | The current date and time. |
| `timeToStr(data)` | `String` | The time as text (HH:MM:SS). |
| `dateToStr(data)` | `String` | The date as text (DD/MM/YYYY). |
| `formatDateTime(data, [padrao, lingua])` | `String` | The date by a pattern (Delphi's FormatDateTime): `d`, `MM`, `MMM` (short month), `MMMM` (full month), `E`, `EEEE` (weekday), `y`, `yy`, `HH`, `mm`, `ss`; text in single quotes comes out as is. The ready names are `TDateFormats.long` ("November 8, 2026"), `TDateFormats.weekday` ("Wednesday, December 9") and `TDateFormats.short` ("8 NOV"); with no pattern, the long date. The language is the application's (Application.locale: pt, en, es, fr; with no language chosen, Portuguese) or the one given as `Locale('en')`. |
| `intToStr(i)` | `String` | Integer to text. |
| `strToInt(s)` | `int` | Text to integer (error if it is not a number). |
| `strToIntDef(s, padrao)` | `int` | Text to integer, or the default value if it is not a number. |
| `floatToStr(x)` | `String` | Decimal number to text. |
| `strToFloat(s)` | `double` | Text to decimal number (accepts a comma). |
| `strToFloatDef(s, padrao)` | `double` | Text to decimal number, or the default value. |

## Example

```dart
Future<void> btnApagarClick(TComponent sender) async {
  final idade = strToIntDef(editIdade.text, 0);
  if (idade < 18) {
    await showMessage('Adults only.');
    return;
  }
  if (await confirmDlg('Delete the record?', 'This cannot be undone.', confirm: 'Delete', destructive: true)) {
    showSnackBar('Deleted at ${timeToStr(now())}');
  }
}
```
