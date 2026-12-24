# Campos de formulário e validação

Palavras-chave: formulário de dados, campo, TEdit, TMemo, validar, erro, ErrorText, HelperText, obrigatório, email, número, teclado, KeyboardType, senha, data, hora, TDateEdit, TTimeEdit, confirmar, confirmDlg, login, TComboBox, lista pendente, dropdown, pesquisa, TSegmentedButton, escolha múltipla.

## Caixas de texto

- **TEdit** (uma linha): `Text`, `TextHint` (texto esbatido enquanto vazio), `Password` (esconde),
  `ReadOnly`, `MaxLength`, **`KeyboardType`** (`ktText`, `ktNumber`, `ktDecimal`, `ktEmail`, `ktUrl`,
  `ktPhone`: o teclado do telemóvel).
- **TMemo** (várias linhas): `Lines` / `text`. Com **`AutoSize = True`** num contentor que flui, a caixa cresce
  com o texto de `MinLines` até `MaxLines` linhas e depois desliza.
- **TDateEdit** e **TTimeEdit**: data e hora com calendário/relógio, no formato da língua, e × para apagar.
  Em código: `dateEdit1.date` (DateTime?) e `timeEdit1.time` (TimeOfDay?). `FirstDate`/`LastDate` limitam o
  calendário.
- Outros: TCheckBox, TSwitch, TComboBox, TRadioGroup, TSegmentedButton, TTrackBar.

## Listas pendentes e escolhas

- **TComboBox**: com `Label` (um rótulo por cima, como nos formulários Material 3) ou `Searchable`
  (escrever filtra a lista), a lista passa a ser um DropdownMenu. Bom para listas compridas
  (países, igrejas). `itemIndex` e `text` dizem o que foi escolhido.
- **TSegmentedButton**: `Icons` põe um ícone em cada opção, pela ordem dos Items (`light_mode`,
  `dark_mode`…). Com `MultiSelect` escolhem-se várias opções, como filtros: em código,
  `selectedIndexes` e `selectedItems`.

## Mensagens de erro e de ajuda

TEdit, TMemo, TDateEdit e TTimeEdit têm **ErrorText** (a vermelho, por baixo) e **HelperText** (ajuda, por
baixo). Num contentor que flui, o campo cresce para as mostrar. Para validar, põe a mensagem e limpa-a quando
estiver certo:

```dart
bool _validar() {
  var ok = true;
  editNome.errorText = editNome.text.trim().isEmpty ? 'Obrigatório' : '';
  if (editNome.errorText.isNotEmpty) ok = false;
  final email = editEmail.text.trim();
  editEmail.errorText = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) ? '' : 'Email inválido';
  if (editEmail.errorText.isNotEmpty) ok = false;
  final idade = strToIntDef(editIdade.text, -1);
  editIdade.errorText = idade < 0 ? 'Escreve um número' : '';
  if (idade < 0) ok = false;
  return ok;
}

Future<void> btnGuardarClick(TComponent sender) async {
  if (!_validar()) return;
  await guardar();
  showSnackBar('Guardado');
}
```

Validar enquanto se escreve: usa o OnChange do campo (`editEmail.errorText = '';` limpa o erro logo que a
pessoa corrige).

## Perguntar e avisar

- `await showMessage('Texto')`: mensagem com OK.
- `await confirmDlg('Apagar?', 'Não dá para desfazer.', confirm: 'Apagar', destructive: true)`: devolve
  `true` se confirmar.
- `await inputBox('Nome', 'Como te chamas?')`: pede um texto.
- `showSnackBar('Guardado', action: 'Desfazer', onAction: () => desfazer())`: aviso curto em baixo.

## Esperar (a trabalhar…)

`progressBar1.style = TProgressStyle.pbMarquee` mostra uma barra a correr quando não se sabe quanto falta; com
`pbNormal` mostra `Position` entre `Min` e `Max`.

## Campos opcionais escondidos

Põe os campos menos usados num **TExpander** (`Caption = 'Campos opcionais'`, `Expanded = False`).

## Receita: ecrã de login

```
ScrollLogin  TScrollBox  Align=alClient, Padding=24, Gap=12, MaxContentWidth=420
├─ LabelTitulo  TLabel   Caption='Entrar', Font.Size=24, Font.Bold=True
├─ EditEmail    TEdit    TextHint='Email', KeyboardType=ktEmail
├─ EditSenha    TEdit    TextHint='Palavra-passe', Password=True
├─ BtnEntrar    TButton  Caption='Entrar', Style=bsFilled
└─ ProgressBar1 TProgressBar Style=pbMarquee, Visible=False
```

```dart
Future<void> btnEntrarClick(TComponent sender) async {
  editEmail.errorText = editEmail.text.contains('@') ? '' : 'Email inválido';
  if (editEmail.errorText.isNotEmpty) return;
  btnEntrar.enabled = false;
  progressBar1.visible = true;
  try {
    final ok = await auth.entrar(editEmail.text, editSenha.text);
    if (!mounted) return;
    if (ok) {
      await replaceWith(TFormInicio());
    } else {
      editSenha.errorText = 'Email ou palavra-passe errados';
    }
  } finally {
    if (mounted) {
      btnEntrar.enabled = true;
      progressBar1.visible = false;
    }
  }
}
```

(`auth` é o teu serviço de autenticação, em `lib/app/`.)
