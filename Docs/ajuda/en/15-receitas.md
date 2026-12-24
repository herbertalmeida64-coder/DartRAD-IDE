# Recipes

Keywords: example, how to, recipe, tutorial, save preferences, settings, to-do list, task list, timer, stopwatch, counter, calculator, dark mode, search, delete with confirmation, load data, loading, please wait.

Small complete examples. The component names are at the start of each recipe.

## Counter

Components: `LabelValor` (TLabel), `BtnMais` and `BtnZerar` (TButton).

```dart
class TForm1 extends TForm1Base {
  int _n = 0;

  void btnMaisClick(TComponent sender) {
    _n++;
    labelValor.caption = intToStr(_n);
  }

  void btnZerarClick(TComponent sender) {
    _n = 0;
    labelValor.caption = '0';
  }
}
```

## To-do list

Components: `EditTarefa` (TEdit), `BtnJuntar` (TButton), `ListTarefas` (TListBox), `BtnApagar` (TButton).

```dart
void btnJuntarClick(TComponent sender) {
  final t = editTarefa.text.trim();
  if (t.isEmpty) {
    editTarefa.errorText = 'Enter a task';
    return;
  }
  editTarefa.errorText = '';
  listTarefas.items.add(t);
  editTarefa.clear();
}

Future<void> btnApagarClick(TComponent sender) async {
  final i = listTarefas.itemIndex;
  if (i < 0) return;
  if (await confirmDlg('Delete the task?', listTarefas.items[i], confirm: 'Delete', destructive: true)) {
    listTarefas.items.delete(i);
  }
}
```

## Stopwatch

Components: `LabelTempo` (TLabel), `Timer1` (TTimer, Interval = 1000, Enabled = False), `BtnIniciar`.

```dart
int _segundos = 0;

void btnIniciarClick(TComponent sender) {
  timer1.enabled = !timer1.enabled;
  btnIniciar.caption = timer1.enabled ? 'Stop' : 'Resume';
}

void timer1Timer(TComponent sender) {
  _segundos++;
  final m = (_segundos ~/ 60).toString().padLeft(2, '0');
  final s = (_segundos % 60).toString().padLeft(2, '0');
  labelTempo.caption = '$m:$s';
}
```

## BMI calculator

Components: `EditPeso`, `EditAltura` (TEdit, KeyboardType = ktDecimal), `BtnCalcular`, `LabelResultado`.

```dart
void btnCalcularClick(TComponent sender) {
  final peso = strToFloatDef(editPeso.text, 0);
  final altura = strToFloatDef(editAltura.text, 0);
  editPeso.errorText = peso <= 0 ? 'Weight in kg' : '';
  editAltura.errorText = altura <= 0 ? 'Height in meters (1.75)' : '';
  if (peso <= 0 || altura <= 0) return;
  final imc = peso / (altura * altura);
  labelResultado.caption = 'BMI: ${imc.toStringAsFixed(1)}';
}
```

## Dark mode with a switch

Component: `SwitchEscuro` (TSwitch).

```dart
void switchEscuroClick(TComponent sender) {
  Application.themeMode = switchEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}
```

## Saving preferences

Add `shared_preferences` to the `pubspec.yaml` (Project ▸ Get packages).

```dart
import 'package:shared_preferences/shared_preferences.dart';

Future<void> formCreate(TComponent sender) async {
  final p = await SharedPreferences.getInstance();
  editNome.text = p.getString('nome') ?? '';
  switchEscuro.checked = p.getBool('escuro') ?? false;
}

Future<void> btnGuardarClick(TComponent sender) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('nome', editNome.text);
  await p.setBool('escuro', switchEscuro.checked);
  showSnackBar('Saved');
}
```

## Loading data with "Please wait…"

Components: `ProgressBar1` (TProgressBar, Style = pbMarquee, Visible = False), `ListView1`.

```dart
Future<void> formCreate(TComponent sender) async {
  progressBar1.visible = true;
  try {
    final itens = await api.buscarItens();
    if (!mounted) return;
    listView1.items = [for (final i in itens) TListItem(title: i.nome, subtitle: i.descricao, data: i)];
  } catch (e) {
    if (mounted) await showMessage('No connection: $e');
  } finally {
    if (mounted) progressBar1.visible = false;
  }
}
```

## Choosing a photo and showing it

Components: `OpenDialog1` (TOpenDialog, Filter = `jpg;png`), `Image1` (TImage), `BtnFoto`.

```dart
Future<void> btnFotoClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    image1.bytes = await openDialog1.files.first.readBytes();
  }
}
```

## Opening a details screen with data

```dart
// In the list form:
void listView1ItemClick(TComponent sender) {
  TFormDetalhes(listView1.selectedItem!.data as Produto).show();
}

// form_detalhes.dart
class TFormDetalhes extends TFormDetalhesBase {
  TFormDetalhes(this.produto);
  final Produto produto;

  void formCreate(TComponent sender) {
    caption = produto.nome;
    labelPreco.caption = '${produto.preco.toStringAsFixed(2)} €';
  }
}
```
