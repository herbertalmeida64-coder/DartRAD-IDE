// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: CONTROLOS DE DADOS (TDBImage, TDBRadioGroup, TDBDateEdit, TDBCheckBox, TDBMemo, TDBComboBox,
// TDBLookupComboBox, TEditableRows). Só entra nos projetos que usam um destes componentes: ao gravar,
// o DartRAD copia este ficheiro para lib/rad/. Não precisa de nenhum pacote.
//
// Seguem o TDBEdit: um TDataLink (DataSource + DataField); o valor vem do registo atual e,
// ao mudar, escreve no registo (que passa o conjunto a Edit sozinho).
// =============================================================================
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'dartrad.dart';

/// O campo segue o registo atual, mesmo quando se troca a origem dos dados.
mixin _BoundField on TControl {
  late final _fieldLink = TDataLink(_recordChanged);

  TDataSource? get dataSource => _fieldLink.dataSource;
  set dataSource(TDataSource? v) => _fieldLink.dataSource = v;

  String get dataField => getProp('dataField', '');
  set dataField(String v) {
    putProp('dataField', v);
    _recordChanged();
  }

  TDataSet? get _table => dataField.isEmpty ? null : _fieldLink.dataSet;
  Object? get _field => _table?[dataField];
  void _recordChanged() => changed();

  void _write(Object? value) {
    final table = _table;
    if (table != null && table.current != null && table[dataField] != value) {
      table[dataField] = value;
    }
  }

  @override
  void dispose() {
    _fieldLink.dataSource = null;
    super.dispose();
  }
}

/// Mostra os bytes de um campo BLOB sem interpretar texto como caminho ou endereço.
class TDBImage extends TImage with _BoundField {
  @override
  String get className => 'TDBImage';

  @override
  void _recordChanged() {
    final value = _field;
    if (value is Uint8List) {
      bytes = value;
    } else if (value is List && value.isNotEmpty && value.every((b) => b is int && b >= 0 && b <= 255)) {
      bytes = Uint8List.fromList(value.cast<int>());
    } else {
      bytes = null;
    }
  }
}

/// Mostra Items e guarda Values. Sem valor próprio usa o texto da opção.
class TDBRadioGroup extends TRadioGroup with _BoundField {
  @override
  String get className => 'TDBRadioGroup';

  TStrings get values => getStrings('values');
  String _valueAt(int index) => index < values.count ? values[index] : items[index];

  @override
  int get itemIndex {
    final current = _field;
    if (current == null) return -1;
    for (var i = 0; i < items.count; i++) {
      final value = _valueAt(i);
      if (current is num ? num.tryParse(value) == current : value == '$current') return i;
    }
    return -1;
  }

  @override
  set itemIndex(int v) {
    if (v < 0 || v >= items.count) return;
    final text = _valueAt(v);
    final value = switch (_field) {
      int() => int.tryParse(text),
      double() => double.tryParse(text),
      bool() => bool.tryParse(text),
      _ => text,
    };
    if (value != null) _write(value);
  }
}

/// O calendário edita uma data ISO ou um campo DateTime. Limpar grava null.
class TDBDateEdit extends TDateEdit with _BoundField {
  @override
  String get className => 'TDBDateEdit';

  @override
  String get dateText {
    final value = _field;
    return value is DateTime ? value.toIso8601String().split('T').first : (value?.toString() ?? '');
  }

  @override
  set dateText(String v) {
    if (v.isEmpty) {
      _write(null);
      return;
    }
    final date = DateTime.tryParse(v);
    if (date == null) return;
    _write(_field is DateTime ? date : date.toIso8601String().split('T').first);
  }
}

/// O máximo de registos que um TDBLookupComboBox lê da lista (uma lista maior fica cortada).
const _maxLookup = 2000;

/// Os caracteres de controlo, de direção e invisíveis (que fariam duas entradas parecerem iguais); o ZWJ e o ZWNJ ficam.
final _hidden = RegExp(
  r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F\x85\xAD\u061C\u180E\u200B\u200E\u200F\u2028\u2029\u202A-\u202E\u2060-\u2064\u2066-\u206F\uFEFF\uFFF9-\uFFFB]|[\u{E0000}-\u{E007F}]',
  unicode: true,
);

// ---------------------------------------------------------------------------
// TDBCheckBox
// ---------------------------------------------------------------------------

/// Uma caixa de verificação ligada a um campo. Um campo `bool` marca e desmarca; num campo de texto, o
/// [valueChecked] marca e o [valueUnchecked] desmarca (qualquer outro valor mostra desmarcada). Tocar escreve
/// no registo: um bool como bool, um texto como o [valueChecked] ou o [valueUnchecked].
class TDBCheckBox extends TCheckBox {
  TDBCheckBox() {
    _link = TDataLink(_fromData);
  }

  late final TDataLink _link;
  bool _syncing = false;

  @override
  String get className => 'TDBCheckBox';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get dataField => getProp('dataField', '');
  set dataField(String v) {
    putProp('dataField', v);
    _fromData();
  }

  /// O valor do campo (de texto) que marca a caixa.
  String get valueChecked => getProp('valueChecked', 'true');
  set valueChecked(String v) {
    putProp('valueChecked', v);
    _fromData();
  }

  /// O valor do campo (de texto) que desmarca a caixa.
  String get valueUnchecked => getProp('valueUnchecked', 'false');
  set valueUnchecked(String v) {
    putProp('valueUnchecked', v);
    _fromData();
  }

  void _fromData() {
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty) return;
    final cur = ds.current?[dataField];
    final num? alvo = num.tryParse(valueChecked);
    final on = cur is bool
        ? cur
        : cur is num
        ? (alvo != null ? cur == alvo : cur != 0)
        : cur != null && '$cur'.toLowerCase() == valueChecked.toLowerCase();
    if (on != checked) {
      _syncing = true;
      checked = on;
      _syncing = false;
    }
    changed();
  }

  /// O toque da caixa chama o click() depois de alternar: é aí que se escreve no registo.
  @override
  void click() {
    _toData(); // primeiro o registo, depois o OnClick: o evento já vê o valor novo
    super.click();
  }

  void _toData() {
    if (_syncing) return;
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty || ds.current == null) return;
    final cur = ds.current![dataField];
    final asBool = cur is bool || (cur == null && valueChecked == 'true' && valueUnchecked == 'false');
    final text = checked ? valueChecked : valueUnchecked;
    // Um campo inteiro ou decimal fica do mesmo tipo (1/0, ou o número dos Value…).
    final asNum = cur is num ? (num.tryParse(text) ?? (checked ? 1 : 0)) : null;
    ds[dataField] = asBool ? checked : (asNum ?? text);
  }
}

// ---------------------------------------------------------------------------
// TDBMemo
// ---------------------------------------------------------------------------

/// Um memo ligado a um campo de texto: as linhas são o texto do campo; escrever escreve no registo.
class TDBMemo extends TMemo {
  TDBMemo() {
    _link = TDataLink(_fromData);
    controller.addListener(_toData);
  }

  late final TDataLink _link;
  bool _syncing = false;

  @override
  String get className => 'TDBMemo';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get dataField => getProp('dataField', '');
  set dataField(String v) {
    putProp('dataField', v);
    _fromData();
  }

  /// Um campo que já é mais comprido que o MaxLength não se corta à primeira tecla (o limite do TextField trunca o
  /// valor inteiro e o corte ia para o registo): o limite só vale a partir de um texto que já cabe.
  @override
  int get maxLength {
    final m = super.maxLength;
    if (m <= 0) return m;
    final ds = _link.dataSet;
    final cur = ds == null || dataField.isEmpty ? '' : ds.fieldText(dataField);
    return cur.length > m ? 0 : m;
  }

  void _fromData() {
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty) return;
    final v = ds.fieldText(dataField);
    if (controller.text != v) {
      _syncing = true;
      text = v;
      _syncing = false;
    }
    changed();
  }

  void _toData() {
    if (_syncing) return;
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty || ds.current == null) return;
    if (ds.fieldText(dataField) == controller.text) return;
    ds[dataField] = controller.text;
  }
}

// ---------------------------------------------------------------------------
// TDBComboBox
// ---------------------------------------------------------------------------

/// Uma lista pendente ligada a um campo de texto: o item escolhido é o texto do campo, e escolher outro
/// escreve-o. Só lista (um texto que não está na lista deixa a caixa sem escolha). Mudar o [itemIndex] em código
/// também escreve no registo.
class TDBComboBox extends TComboBox {
  TDBComboBox() {
    _link = TDataLink(_fromData);
  }

  late final TDataLink _link;
  bool _syncing = false;

  @override
  String get className => 'TDBComboBox';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get dataField => getProp('dataField', '');
  set dataField(String v) {
    putProp('dataField', v);
    _fromData();
  }

  @override
  set itemIndex(int v) {
    super.itemIndex = v;
    _toData();
  }

  void _fromData() {
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty) return;
    final i = items.items.indexOf(ds.fieldText(dataField));
    if (i != itemIndex) {
      _syncing = true;
      itemIndex = i;
      _syncing = false;
    }
    changed();
  }

  void _toData() {
    if (_syncing) return;
    final ds = _link.dataSet;
    final i = itemIndex;
    if (ds == null || dataField.isEmpty || ds.current == null || i < 0 || i >= items.count) return;
    if (ds.fieldText(dataField) == items[i]) return;
    ds[dataField] = items[i];
  }
}

// ---------------------------------------------------------------------------
// TDBLookupComboBox
// ---------------------------------------------------------------------------

/// Uma lista pendente que mostra o texto de outro conjunto de dados e guarda a chave dele: o campo [dataField] tem
/// a chave; a lista vem do [listSource] ([listField] é o que se mostra, [keyField] o que se guarda; sem ele, o
/// próprio listField). É a «chave estrangeira» do Delphi. A chave compara-se pelo texto (1 e "1") e escreve-se como
/// está no conjunto da lista. A lista lê até 2000 registos.
class TDBLookupComboBox extends TComboBox {
  TDBLookupComboBox() {
    _link = TDataLink(_fromData);
    _listLink = TDataLink(_rebuildList);
  }

  late final TDataLink _link;
  late final TDataLink _listLink;
  final List<Object?> _keys = [];
  bool _syncing = false;

  @override
  String get className => 'TDBLookupComboBox';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get dataField => getProp('dataField', '');
  set dataField(String v) {
    putProp('dataField', v);
    _fromData();
  }

  /// De onde vem a lista.
  TDataSource? get listSource => _listLink.dataSource;
  set listSource(TDataSource? v) => _listLink.dataSource = v;

  /// O campo da lista que se mostra.
  String get listField => getProp('listField', '');
  set listField(String v) {
    putProp('listField', v);
    _rebuildList();
  }

  /// O campo da lista que se guarda em [dataField] (vazio = o [listField]).
  String get keyField => getProp('keyField', '');
  set keyField(String v) {
    putProp('keyField', v);
    _rebuildList();
  }

  @override
  set itemIndex(int v) {
    super.itemIndex = v;
    _toData();
  }

  void _rebuildList() {
    final ls = _listLink.dataSet;
    final show = listField;
    final key = keyField.isEmpty ? listField : keyField;
    final keys = <Object?>[];
    final texts = <String>[];
    if (ls != null && show.isNotEmpty) {
      for (final r in ls.rows) {
        if (texts.length >= _maxLookup) break;
        final k = r[key];
        if (k == null) continue; // sem chave não se pode escolher (escreveria null)
        final t = r[show];
        texts.add(t == null ? '' : '$t'.replaceAll(_hidden, ''));
        keys.add(k);
      }
    }
    // Só se refaz a lista se mudou (o dataset da lista navegado por outro controlo avisa a cada passo).
    final same = items.count == texts.length &&
        keys.length == _keys.length &&
        [for (var i = 0; i < keys.length; i++) '${keys[i]}' == '${_keys[i]}'].every((b) => b) &&
        [for (var i = 0; i < texts.length; i++) texts[i] == items[i]].every((b) => b);
    if (!same) {
      _keys
        ..clear()
        ..addAll(keys);
      _syncing = true;
      items.assign(texts);
      _syncing = false;
    }
    _fromData();
  }

  void _fromData() {
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty) return;
    final cur = ds.current?[dataField];
    var i = -1;
    if (cur != null) {
      i = _keys.indexWhere((k) => k == cur);
      if (i < 0) {
        final text = '$cur';
        i = _keys.indexWhere((k) => '$k' == text);
      }
    }
    if (i != itemIndex) {
      _syncing = true;
      itemIndex = i;
      _syncing = false;
    }
    changed();
  }

  void _toData() {
    if (_syncing) return;
    final ds = _link.dataSet;
    final i = itemIndex;
    if (ds == null || dataField.isEmpty || ds.current == null || i < 0 || i >= _keys.length) return;
    final key = _keys[i];
    if ('${ds.current![dataField]}' == '$key') return;
    ds[dataField] = key;
  }
}

// ---------------------------------------------------------------------------
// TEditableRows
// ---------------------------------------------------------------------------

/// O máximo de linhas que o [TEditableRows] desenha (uma tabela maior fica cortada: usa páginas).
const _maxEditableRows = 500;

/// Linhas editáveis ligadas a um conjunto de dados: uma caixa de texto por célula, nas colunas de [columns]. Cada
/// linha tem ✓ e ✗ quando muda: ✓ grava a linha (ou Enter numa célula), ✗ desfaz. Antes de gravar corre o
/// [onValidateRow]: o programa olha para [rowValues] (só os campos que mudaram) e, se a linha não serve, escreve a
/// razão em [rowError]; a linha fica por gravar e a razão aparece por baixo dela. Depois de gravar corre o
/// [onCommit]. A chave do registo convém ficar fora das [columns]: editá-la muda a chave.
///
/// ```dart
/// editableRows1.onValidateRow = (_) {
///   if ((editableRows1.rowValues['nome'] ?? '').trim().isEmpty) editableRows1.rowError = 'O nome é obrigatório';
/// };
/// ```
class TEditableRows extends TControl {
  TEditableRows() {
    _link = TDataLink(changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TEditableRows';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  /// As colunas, uma por linha: `campo` ou `campo=Título`. Vazio = todos os campos do conjunto.
  TStrings get columns => getStrings('columns');

  bool get readOnly => getProp('readOnly', false);
  set readOnly(bool v) => putProp('readOnly', v);

  /// Acontece antes de gravar uma linha: [rowIndex], [rowValues] e, para a recusar, [rowError].
  TNotifyEvent? onValidateRow;

  /// Acontece depois de uma linha gravada.
  TNotifyEvent? onCommit;

  /// A linha em validação ou gravada por último (a contar de 0; -1 = nenhuma).
  int rowIndex = -1;

  /// Os valores novos da linha em validação (campo → texto).
  Map<String, String> rowValues = const {};

  /// A razão por que o [onValidateRow] recusa a linha: escreve-se lá, e vazio = a linha serve.
  String rowError = '';

  /// O que falhou ao gravar a linha [i] (para mostrar por baixo dela).
  final Map<int, String> _errors = {};

  /// As colunas que se usam: as de [columns] (`campo` ou `campo=Título`) ou, vazio, os campos do conjunto.
  List<(String, String)> get columnList {
    final named = <(String, String)>[];
    for (final l in columns.items) {
      final t = l.trim();
      if (t.isEmpty) continue;
      final eq = t.indexOf('=');
      final field = (eq < 0 ? t : t.substring(0, eq)).trim();
      if (field.isEmpty) continue;
      named.add((field, eq < 0 ? field : t.substring(eq + 1).trim()));
    }
    if (named.isNotEmpty) return named;
    return [for (final f in _link.dataSet?.fieldNames ?? const <String>[]) (f, f)];
  }

  /// O valor de [text] com o tipo do que lá estava: um número continua número, um booleano continua booleano.
  static Object? _typed(Object? before, String text) => switch (before) {
    num() => num.tryParse(text.trim().replaceAll(',', '.')) ?? text,
    bool() => text.trim().toLowerCase() == 'true' ? true : (text.trim().toLowerCase() == 'false' ? false : text),
    _ => text,
  };

  /// Se o texto [text] é o que o campo já tem (um NULL é o texto vazio; um objeto ou uma lista, o texto deles).
  static bool _unchanged(Object? before, String text) => before == null ? text.isEmpty : '$before' == text;

  /// Grava a linha [index] com [values] (campo → texto): só os campos cujo texto mudou entram ([rowValues] e a
  /// gravação); os outros ficam como estavam (um NULL não passa a texto vazio, nem um objeto a texto). Valida (o
  /// [onValidateRow]), grava e corre o [onCommit]. Sem nada a mudar devolve true e não grava. Devolve false (e a
  /// linha fica por gravar) se foi recusada ou se a gravação falhou.
  Future<bool> commitRow(int index, Map<String, String> values) async {
    final ds = _link.dataSet;
    if (ds == null || readOnly || index < 0 || index >= ds.recordCount) return false;
    final old = ds.rows[index];
    final mudados = {
      for (final e in values.entries)
        if (!_unchanged(old[e.key], e.value)) e.key: e.value,
    };
    if (mudados.isEmpty) return true;
    values = mudados;
    rowIndex = index;
    rowValues = Map.unmodifiable(values);
    rowError = '';
    onValidateRow?.call(this);
    if (rowError.isNotEmpty) {
      _errors[index] = rowError;
      changed();
      return false;
    }
    ds.moveTo(index);
    ds.edit();
    for (final e in values.entries) {
      ds[e.key] = _typed(ds.current?[e.key], e.value);
    }
    await ds.post();
    if (ds.lastError != null) {
      ds.cancel();
      _errors[index] = 'A gravação falhou';
      changed();
      return false;
    }
    _errors.remove(index);
    onCommit?.call(this);
    return true;
  }

  @override
  Widget createWidget(BuildContext context) {
    final ds = _link.dataSet;
    final cols = columnList;
    final rows = ds == null ? const <TRecord>[] : ds.rows.take(_maxEditableRows).toList();
    if (ds == null || cols.isEmpty) {
      return const Center(child: Text('Liga um DataSource e escolhe as colunas'));
    }
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 88, 4),
          child: Row(
            children: [
              for (final c in cols)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Text(c.$2, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) => _EditableRow(
              key: ValueKey('linha-$i-${identityHashCode(rows[i])}'),
              record: rows[i],
              columns: cols,
              editable: !readOnly && enabled,
              error: _errors[i],
              errorColor: cs.error,
              onCommit: (values) => commitRow(i, values),
            ),
          ),
        ),
      ],
    );
  }
}

/// Uma linha do [TEditableRows]: as caixas de texto, e ✓ e ✗ quando algo mudou.
class _EditableRow extends StatefulWidget {
  const _EditableRow({
    super.key,
    required this.record,
    required this.columns,
    required this.editable,
    required this.error,
    required this.errorColor,
    required this.onCommit,
  });

  final TRecord record;
  final List<(String, String)> columns;
  final bool editable;
  final String? error;
  final Color errorColor;
  final Future<bool> Function(Map<String, String> values) onCommit;

  @override
  State<_EditableRow> createState() => _EditableRowState();
}

class _EditableRowState extends State<_EditableRow> {
  late final Map<String, TextEditingController> _c = {
    for (final col in widget.columns) col.$1: TextEditingController(text: _text(col.$1)),
  };
  var _dirty = false;
  var _busy = false;

  String _text(String field) {
    final v = widget.record[field];
    return v == null ? '' : '$v';
  }

  /// Só as células que mudaram (as outras não se mexem: um NULL, um número ou um objeto não passam a texto).
  Map<String, String> get _values => {
    for (final e in _c.entries)
      if (e.value.text != _text(e.key)) e.key: e.value.text,
  };

  void _touch() {
    final changed = _c.entries.any((e) => e.value.text != _text(e.key));
    if (changed != _dirty) setState(() => _dirty = changed);
  }

  void _undo() {
    for (final e in _c.entries) {
      e.value.text = _text(e.key);
    }
    setState(() => _dirty = false);
  }

  Future<void> _commit() async {
    if (!_dirty || _busy) return;
    setState(() => _busy = true);
    final ok = await widget.onCommit(_values);
    if (mounted) setState(() => _busy = false);
    // Gravada, o conjunto avisa e a linha refaz-se com o registo novo (a chave muda).
    if (ok && mounted) setState(() => _dirty = false);
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            children: [
              for (final col in widget.columns)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: TextField(
                      controller: _c[col.$1],
                      readOnly: !widget.editable,
                      decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                      onChanged: (_) => _touch(),
                      onSubmitted: (_) => _commit(),
                    ),
                  ),
                ),
              SizedBox(
                width: 84,
                child: _dirty && widget.editable
                    ? Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check, size: 18),
                            tooltip: 'Gravar a linha',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: _busy ? null : _commit,
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            tooltip: 'Desfazer a linha',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            onPressed: _busy ? null : _undo,
                          ),
                        ],
                      )
                    : null,
              ),
            ],
          ),
        ),
        if (widget.error != null && widget.error!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
            child: Text(widget.error!, style: TextStyle(color: widget.errorColor, fontSize: 12)),
          ),
      ],
    );
  }
}
