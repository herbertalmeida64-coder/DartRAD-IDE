# Receitas

Palavras-chave: exemplo, como fazer, receita, tutorial, guardar preferências, lista de tarefas, temporizador, cronómetro, contador, calculadora, modo escuro, pesquisa, apagar com confirmação, carregar dados, aguarde.

Pequenos exemplos completos. Os nomes dos componentes estão no início de cada receita.

## Contador

Componentes: `LabelValor` (TLabel), `BtnMais` e `BtnZerar` (TButton).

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

## Lista de tarefas

Componentes: `EditTarefa` (TEdit), `BtnJuntar` (TButton), `ListTarefas` (TListBox), `BtnApagar` (TButton).

```dart
void btnJuntarClick(TComponent sender) {
  final t = editTarefa.text.trim();
  if (t.isEmpty) {
    editTarefa.errorText = 'Escreve uma tarefa';
    return;
  }
  editTarefa.errorText = '';
  listTarefas.items.add(t);
  editTarefa.clear();
}

Future<void> btnApagarClick(TComponent sender) async {
  final i = listTarefas.itemIndex;
  if (i < 0) return;
  if (await confirmDlg('Apagar a tarefa?', listTarefas.items[i], confirm: 'Apagar', destructive: true)) {
    listTarefas.items.delete(i);
  }
}
```

## Cronómetro

Componentes: `LabelTempo` (TLabel), `Timer1` (TTimer, Interval = 1000, Enabled = False), `BtnIniciar`.

```dart
int _segundos = 0;

void btnIniciarClick(TComponent sender) {
  timer1.enabled = !timer1.enabled;
  btnIniciar.caption = timer1.enabled ? 'Parar' : 'Continuar';
}

void timer1Timer(TComponent sender) {
  _segundos++;
  final m = (_segundos ~/ 60).toString().padLeft(2, '0');
  final s = (_segundos % 60).toString().padLeft(2, '0');
  labelTempo.caption = '$m:$s';
}
```

## Calculadora de IMC

Componentes: `EditPeso`, `EditAltura` (TEdit, KeyboardType = ktDecimal), `BtnCalcular`, `LabelResultado`.

```dart
void btnCalcularClick(TComponent sender) {
  final peso = strToFloatDef(editPeso.text, 0);
  final altura = strToFloatDef(editAltura.text, 0);
  editPeso.errorText = peso <= 0 ? 'Peso em kg' : '';
  editAltura.errorText = altura <= 0 ? 'Altura em metros (1,75)' : '';
  if (peso <= 0 || altura <= 0) return;
  final imc = peso / (altura * altura);
  labelResultado.caption = 'IMC: ${imc.toStringAsFixed(1)}';
}
```

## Modo escuro com um interruptor

Componente: `SwitchEscuro` (TSwitch).

```dart
void switchEscuroClick(TComponent sender) {
  Application.themeMode = switchEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}
```

## Guardar preferências

Acrescenta `shared_preferences` ao `pubspec.yaml` (Projeto ▸ Obter pacotes).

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
  showSnackBar('Guardado');
}
```

## Carregar dados com "Aguarde…"

Componentes: `ProgressBar1` (TProgressBar, Style = pbMarquee, Visible = False), `ListView1`.

```dart
Future<void> formCreate(TComponent sender) async {
  progressBar1.visible = true;
  try {
    final itens = await api.buscarItens();
    if (!mounted) return;
    listView1.items = [for (final i in itens) TListItem(title: i.nome, subtitle: i.descricao, data: i)];
  } catch (e) {
    if (mounted) await showMessage('Sem ligação: $e');
  } finally {
    if (mounted) progressBar1.visible = false;
  }
}
```

## Escolher uma foto e mostrá-la

Componentes: `OpenDialog1` (TOpenDialog, Filter = `jpg;png`), `Image1` (TImage), `BtnFoto`.

```dart
Future<void> btnFotoClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    image1.bytes = await openDialog1.files.first.readBytes();
  }
}
```

## Abrir um ecrã de detalhes com dados

```dart
// No formulário da lista:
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
