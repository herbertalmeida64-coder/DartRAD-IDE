# Form fields and validation

Keywords: data entry form, field, input, TEdit, TMemo, validate, validation, error, ErrorText, HelperText, required, email, number, keyboard, KeyboardType, password, date, time, TDateEdit, TTimeEdit, confirm, confirmDlg, login, TComboBox, drop-down list, dropdown, search, TSegmentedButton, multiple choice, multi-select.

## Text boxes

- **TEdit** (single line): `Text`, `TextHint` (faded text while empty), `Password` (hides it),
  `ReadOnly`, `MaxLength`, **`KeyboardType`** (`ktText`, `ktNumber`, `ktDecimal`, `ktEmail`, `ktUrl`,
  `ktPhone`: the phone's keyboard).
- **TMemo** (multiple lines): `Lines` / `text`. With **`AutoSize = True`** in a flowing container, the box
  grows with the text from `MinLines` up to `MaxLines` lines and then scrolls.
- **TDateEdit** and **TTimeEdit**: date and time with a calendar/clock, in the language's format, and × to
  clear. In code: `dateEdit1.date` (DateTime?) and `timeEdit1.time` (TimeOfDay?). `FirstDate`/`LastDate` limit
  the calendar.
- Others: TCheckBox, TSwitch, TComboBox, TRadioGroup, TSegmentedButton, TTrackBar.

## Drop-down lists and choices

- **TComboBox**: with `Label` (a label on top, as in Material 3 forms) or `Searchable`
  (typing filters the list), the list becomes a DropdownMenu. Good for long lists
  (countries, churches). `itemIndex` and `text` tell you what was chosen.
- **TSegmentedButton**: `Icons` puts an icon on each option, in the order of the Items (`light_mode`,
  `dark_mode`…). With `MultiSelect` several options can be chosen, like filters: in code,
  `selectedIndexes` and `selectedItems`.

## Error and helper messages

TEdit, TMemo, TDateEdit and TTimeEdit have **ErrorText** (in red, underneath) and **HelperText** (help,
underneath). In a flowing container, the field grows to show them. To validate, set the message and clear it
when the value is right:

```dart
bool _validar() {
  var ok = true;
  editNome.errorText = editNome.text.trim().isEmpty ? 'Required' : '';
  if (editNome.errorText.isNotEmpty) ok = false;
  final email = editEmail.text.trim();
  editEmail.errorText = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) ? '' : 'Invalid email';
  if (editEmail.errorText.isNotEmpty) ok = false;
  final idade = strToIntDef(editIdade.text, -1);
  editIdade.errorText = idade < 0 ? 'Enter a number' : '';
  if (idade < 0) ok = false;
  return ok;
}

Future<void> btnGuardarClick(TComponent sender) async {
  if (!_validar()) return;
  await guardar();
  showSnackBar('Saved');
}
```

Validating while typing: use the field's OnChange (`editEmail.errorText = '';` clears the error as soon as the
person fixes it).

## Asking and notifying

- `await showMessage('Text')`: a message with OK.
- `await confirmDlg('Delete?', 'This cannot be undone.', confirm: 'Delete', destructive: true)`: returns
  `true` if confirmed.
- `await inputBox('Name', 'What is your name?')`: asks for a text.
- `showSnackBar('Saved', action: 'Undo', onAction: () => desfazer())`: a short notice at the bottom.

## Waiting (working…)

`progressBar1.style = TProgressStyle.pbMarquee` shows a running bar when you do not know how much is left; with
`pbNormal` it shows `Position` between `Min` and `Max`.

## Hidden optional fields

Put the less used fields in a **TExpander** (`Caption = 'Optional fields'`, `Expanded = False`).

## Recipe: login screen

```
ScrollLogin  TScrollBox  Align=alClient, Padding=24, Gap=12, MaxContentWidth=420
├─ LabelTitulo  TLabel   Caption='Sign in', Font.Size=24, Font.Bold=True
├─ EditEmail    TEdit    TextHint='Email', KeyboardType=ktEmail
├─ EditSenha    TEdit    TextHint='Password', Password=True
├─ BtnEntrar    TButton  Caption='Sign in', Style=bsFilled
└─ ProgressBar1 TProgressBar Style=pbMarquee, Visible=False
```

```dart
Future<void> btnEntrarClick(TComponent sender) async {
  editEmail.errorText = editEmail.text.contains('@') ? '' : 'Invalid email';
  if (editEmail.errorText.isNotEmpty) return;
  btnEntrar.enabled = false;
  progressBar1.visible = true;
  try {
    final ok = await auth.entrar(editEmail.text, editSenha.text);
    if (!mounted) return;
    if (ok) {
      await replaceWith(TFormInicio());
    } else {
      editSenha.errorText = 'Wrong email or password';
    }
  } finally {
    if (mounted) {
      btnEntrar.enabled = true;
      progressBar1.visible = false;
    }
  }
}
```

(`auth` is your authentication service, in `lib/app/`.)
