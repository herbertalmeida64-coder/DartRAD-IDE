// Prova do zero (história m3-lancamento-5): constrói a app Clientes com as mesmas funções
// do núcleo que o IDE usa por trás de cada ação do utilizador, e condu-la com --dartrad-drive.
//
//   dart run tool/prova_do_zero.dart [<pasta-mãe>] [--sem-criar]
//
// Sem pasta, a pasta-mãe é C:\DartRAD-Exemplos (a app que o utilizador abre). Se a app já lá
// estiver, refaz-se por cima (como com --sem-criar): o .rform, o código e os .g.dart.
//
// Correspondência com o IDE (decisão A do Coordenador, 07/12):
//   Ficheiro ▸ Novo projeto          → ProjectIO.createProject (o mesmo flutter create)
//   paleta + inspetor + eventos      → os CompModel de cada formulário (o que o .rform guarda)
//   editor de código                 → o texto de cada unidade e os ficheiros de lib/app/
//   Ficheiro ▸ Gravar tudo           → ProjectIO.saveProject (gera os .g.dart)
//   F9                               → flutter build windows --debug (o mesmo .exe de Debug)
// A app fica em <pasta-mãe>/Clientes; as capturas e os .log em <pasta-mãe>/Clientes/guioes.
// Os dados ficam sem código (m4-importador-1-1-7): dois TMemTable da FormLista com FileName
// (clientes.json e definicoes.json, em %APPDATA%\Clientes); os guiões correm com um APPDATA temporário.
// As línguas também ficam sem código próprio (m4-importador-1-1-8): os textos fixos levam a versão
// inglesa no desenho ("Caption@en") e os do código vêm do TTextos da FormLista (TTextos.tr/trf).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart' show lowerFirst;
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

const _name = 'Clientes';

/// A pasta-mãe por omissão: a dos exemplos, a que o utilizador abre no IDE.
const _pastaExemplos = r'C:\DartRAD-Exemplos';

CompModel _c(
  String type,
  String name,
  Map<String, Object?> props, {
  List<CompModel> kids = const [],
  Map<String, String> on = const {},
}) => CompModel(type: type, name: name, props: Map.of(props), events: Map.of(on), children: List.of(kids));

/// O texto em português e a versão inglesa no .rform (o inspetor: "Caption" e "Caption@en").
Map<String, Object?> _texto(String prop, String? pt, String? en) => {prop: ?pt, '$prop@en': ?en};

CompModel _form(
  String name,
  List<CompModel> kids, {
  Map<String, String> on = const {},
  List<CompModel> naoVisuais = const [],
  String? pt,
  String? en,
}) => _c(
  'TForm',
  name,
  {'Caption': name, ..._texto('Caption', pt, en), 'Width': 480, 'Height': 760, 'AutoScroll': false},
  kids: [
    _c('TScrollBox', 'Scroll$name', {
      'Align': 'alClient',
      'Width': 480,
      'Height': 760,
      'Padding': 16,
      'Gap': 12,
      'MaxContentWidth': 640,
    }, kids: kids),
    ...naoVisuais,
  ],
  on: on,
);

/// O OnCreate e o OnLocaleChange de um formulário que mostra dados (os textos com dados mudam de língua).
const _criaEMudaLingua = {'OnCreate': 'formCreate', 'OnLocaleChange': 'formLocaleChange'};

CompModel _label(String name, {bool bold = false, num? size, String? pt, String? en}) => _c('TLabel', name, {
  'Caption': name,
  ..._texto('Caption', pt, en),
  'Width': 300,
  'Height': 20,
  'WordWrap': true,
  if (bold) 'Font.Bold': true,
  'Font.Size': ?size,
});

CompModel _edit(String name, {String? keyboard}) =>
    _c('TEdit', name, {'Width': 300, 'KeyboardType': ?keyboard});

CompModel _button(String name, {String? icon, bool filled = false, String? pt, String? en}) => _c(
  'TButton',
  name,
  {
    'Caption': name,
    ..._texto('Caption', pt, en),
    'Icon': ?icon,
    'Style': filled ? 'bsFilled' : 'bsOutlined',
    'AutoSize': true,
    'Height': 44,
  },
  on: {'OnClick': '${lowerFirst(name)}Click'},
);

CompModel _row(String name, List<CompModel> kids) =>
    _c('TFlowPanel', name, {'Direction': 'fdRow', 'Padding': 0, 'Gap': 8, 'Wrap': true, 'Width': 300, 'Height': 48}, kids: kids);

/// Os textos do código em inglês (o Items do TTextos da FormLista: "texto=tradução"). Os textos fixos
/// estão no desenho, com a versão inglesa ao lado ("Caption@en").
const _textosEn = [
  '{0} clientes={0} customers',
  '1 cliente=1 customer',
  'Problema com os dados: {0}=Problem with the data: {0}',
  'Email=Email',
  'Telefone=Phone',
  'Cidade=City',
  'Cliente desde=Customer since',
  'inativo=inactive',
  'Apagar cliente=Delete customer',
  'Apagar "{0}"? Não se pode desfazer.=Delete "{0}"? This cannot be undone.',
  'Apagar=Delete',
  'Cliente apagado.=Customer deleted.',
  'Novo cliente=New customer',
  'Editar cliente=Edit customer',
  'Escreve o nome.=Enter the name.',
  'O email não parece válido.=The email does not look valid.',
  'O telefone tem de ter 9 a 15 algarismos.=The phone must have 9 to 15 digits.',
  'Cliente gravado.=Customer saved.',
];

/// O que o designer guarda: os cinco formulários.
List<CompModel> provaDesigns() => [
  _form('FormLista', pt: 'Clientes', en: 'Customers', [
    _row('LinhaPesquisa', [
      _c('TEdit', 'EditPesquisa', {
        'Align': 'alClient',
        'Width': 300,
        ..._texto('TextHint', 'Pesquisar por nome ou cidade', 'Search by name or city'),
      }, on: {'OnChange': 'editPesquisaChange'}),
      _button('BtnNovo', icon: 'add', filled: true, pt: 'Novo', en: 'New'),
    ]),
    _label('LabelTotal', size: 12),
    _c('TListView', 'ListaClientes', {
      'Width': 448,
      'Height': 420,
      ..._texto('EmptyText', 'Nenhum cliente encontrado.', 'No customers found.'),
    }, on: {'OnItemClick': 'listaClientesItemClick'}),
    _row('LinhaMenu', [
      _button('BtnDefinicoes', icon: 'settings', pt: 'Definições', en: 'Settings'),
      _button('BtnSobre', icon: 'info_outline', pt: 'Sobre', en: 'About'),
    ]),
  ], on: _criaEMudaLingua, naoVisuais: [
    // Os textos do código em inglês: TTextos.tr() e TTextos.trf() procuram aqui.
    _c('TTextos', 'TextosEn', {'Lang': 'en', 'Items': _textosEn, 'Left': 112, 'Top': 16}),
    // Os dados no disco, sem código: o inspetor dá o FileName e o JsonData (o começo, sem ficheiro).
    _c('TMemTable', 'TabClientes', {
      'FileName': 'clientes.json',
      'JsonData': _clientesDeExemplo,
      'Left': 16,
      'Top': 16,
    }, on: {'OnAfterOpen': 'tabClientesAfterOpen', 'OnError': 'tabelaError'}),
    _c('TMemTable', 'TabDefinicoes', {
      'FileName': 'definicoes.json',
      'JsonData': '[{"escuro": false, "lingua": "pt"}]',
      'Left': 64,
      'Top': 16,
    }, on: {'OnAfterOpen': 'tabDefinicoesAfterOpen', 'OnError': 'tabelaError'}),
  ]),
  _form('FormDetalhe', pt: 'Cliente', en: 'Customer', [
    _label('LabelNomeDetalhe', bold: true, size: 22),
    _label('LabelEmailDetalhe'),
    _label('LabelTelefoneDetalhe'),
    _label('LabelCidadeDetalhe'),
    _label('LabelDesdeDetalhe'),
    _label('LabelNotasDetalhe'),
    _row('LinhaDetalhe', [
      _button('BtnVoltarDetalhe', icon: 'arrow_back', pt: 'Voltar', en: 'Back'),
      _button('BtnApagar', icon: 'delete_outline', pt: 'Apagar', en: 'Delete'),
      _button('BtnEditar', icon: 'edit', filled: true, pt: 'Editar', en: 'Edit'),
    ]),
  ], on: _criaEMudaLingua),
  _form('FormFicha', [
    _label('LabelNome', bold: true, pt: 'Nome *', en: 'Name *'),
    _edit('EditNome'),
    _label('LabelEmail', bold: true, pt: 'Email', en: 'Email'),
    _edit('EditEmail', keyboard: 'ktEmail'),
    _label('LabelTelefone', bold: true, pt: 'Telefone', en: 'Phone'),
    _edit('EditTelefone', keyboard: 'ktPhone'),
    _label('LabelCidade', bold: true, pt: 'Cidade', en: 'City'),
    _edit('EditCidade'),
    _label('LabelDesde', bold: true, pt: 'Cliente desde', en: 'Customer since'),
    _c('TDateEdit', 'DateDesde', {'Width': 300}),
    _label('LabelNotas', bold: true, pt: 'Notas', en: 'Notes'),
    _c('TMemo', 'MemoNotas', {'Width': 300, 'Height': 100}),
    _c('TCheckBox', 'ChkAtivo', {'Width': 300, 'Height': 32, ..._texto('Caption', 'Ativo', 'Active'), 'Checked': true}),
    _row('LinhaFicha', [
      _button('BtnCancelar', pt: 'Cancelar', en: 'Cancel'),
      _button('BtnGravar', icon: 'save', filled: true, pt: 'Gravar', en: 'Save'),
    ]),
  ], on: _criaEMudaLingua),
  _form('FormDefinicoes', pt: 'Definições', en: 'Settings', [
    _label('LabelTituloDefinicoes', bold: true, size: 22, pt: 'Definições', en: 'Settings'),
    _row('LinhaEscuro', [
      _c('TSwitch', 'SwEscuro', {'Width': 56, 'Height': 32}, on: {'OnClick': 'swEscuroClick'}),
      _label('LabelEscuro', pt: 'Tema escuro', en: 'Dark theme'),
    ]),
    _label('LabelLingua', bold: true, pt: 'Língua', en: 'Language'),
    // O nome de cada língua na própria língua: não se traduz.
    _row('LinhaLingua', [_button('BtnPortugues', pt: 'Português'), _button('BtnIngles', pt: 'English')]),
    _button('BtnVoltarDefinicoes', icon: 'arrow_back', pt: 'Voltar', en: 'Back'),
  ], on: {'OnCreate': 'formCreate'}),
  _form('FormSobre', pt: 'Sobre', en: 'About', [
    _c('TIcon', 'IconSobre', {'Width': 64, 'Height': 64, 'Icon': 'people_alt', 'IconSize': 56}),
    _label('LabelTituloSobre', bold: true, size: 22, pt: 'Clientes', en: 'Customers'),
    _label('LabelVersao', pt: 'Versão 1.0.0', en: 'Version 1.0.0'),
    _label(
      'LabelTextoSobre',
      pt: 'Gestão de clientes feita do zero no DartRAD IDE.',
      en: 'Customer management built from scratch in DartRAD IDE.',
    ),
    _label('LabelAutor', pt: 'Herbert Junior'),
    _button('BtnFecharSobre', filled: true, pt: 'Fechar', en: 'Close'),
  ]),
];

String _unit(String form, List<String> imports, String body) {
  final unit = unitName(form);
  final b = StringBuffer()
    ..writeln('// Unidade do formulário $form (app Clientes, prova do zero).')
    ..writeln('// ignore_for_file: unused_import, annotate_overrides')
    ..writeln()
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln("import '../rad/dartrad.dart';");
  for (final i in imports) {
    b.writeln("import '$i';");
  }
  b
    ..writeln("import '$unit.g.dart';")
    ..writeln()
    ..write(body.trimLeft());
  return b.toString();
}

/// Os três clientes da primeira vez (o JsonData da TabClientes: vale enquanto não há clientes.json).
const _clientesDeExemplo = '[\n'
    '  {"nome": "Ana Ribeiro", "email": "ana@exemplo.pt", "telefone": "912345678", "cidade": "Lisboa", '
    '"desde": "12/03/2021", "notas": "", "ativo": true},\n'
    '  {"nome": "Bruno Costa", "email": "bruno@exemplo.pt", "telefone": "", "cidade": "Porto", '
    '"desde": "02/11/2022", "notas": "", "ativo": true},\n'
    '  {"nome": "Carla Mendes", "email": "", "telefone": "914555010", "cidade": "Coimbra", '
    '"desde": "", "notas": "", "ativo": false}\n'
    ']';

/// Os ficheiros de lib/app/ que o editor de código guarda além das unidades: nenhum. Os textos em
/// inglês estão no desenho ("Caption@en") e no TTextos da FormLista (m4-importador-1-1-8).
Map<String, String> provaFicheirosApp() => const {};

/// Tira de `<dir>/lib/forms` os ficheiros de formulários que não são de nenhum dos [forms] do
/// projeto (como o form1 de quando o projeto foi criado): o .rform, o .dart e o .g.dart, para a
/// pasta ficar igual ao .radproj. Os outros ficheiros e o que está fora de lib/forms ficam.
/// Devolve os nomes apagados, por ordem.
List<String> provaRemoverFormsForaDoProjeto(String dir, List<String> forms) {
  final pasta = Directory(p.join(dir, 'lib', 'forms'));
  if (!pasta.existsSync()) return const [];
  final doProjeto = {for (final f in forms) unitName(f)};
  final apagados = <String>[];
  for (final f in pasta.listSync().whereType<File>()) {
    final nome = p.basename(f.path);
    final unidade = switch (nome) {
      _ when nome.endsWith('.g.dart') => nome.substring(0, nome.length - '.g.dart'.length),
      _ when nome.endsWith('.dart') => nome.substring(0, nome.length - '.dart'.length),
      _ when nome.endsWith('.rform') => nome.substring(0, nome.length - '.rform'.length),
      _ => null,
    };
    if (unidade == null || doProjeto.contains(unidade)) continue;
    f.deleteSync();
    apagados.add(nome);
  }
  return apagados..sort();
}

/// O que o editor de código guarda: uma unidade por formulário. Os clientes são os registos da
/// TabClientes (TMemTable da FormLista), que os outros formulários recebem com a posição do registo.
Map<String, String> provaUnits() => {
  'FormLista': _unit('FormLista', ['form_detalhe.dart', 'form_ficha.dart', 'form_definicoes.dart', 'form_sobre.dart'], r'''
String _s(TRecord r, String campo) => '${r[campo] ?? ''}';

class TFormLista extends TFormListaBase {
  void formCreate(TComponent sender) => _mostrar();

  /// Os textos fixos mudam sozinhos ("Caption@en"); o total tem dados e volta a escrever-se.
  void formLocaleChange(TComponent sender) => _mostrar();

  /// As definições gravadas (ou as do JsonData, da primeira vez): o tema e a língua.
  void tabDefinicoesAfterOpen(TComponent sender) {
    Application.themeMode = tabDefinicoes['escuro'] == true ? TThemeMode.tmDark : TThemeMode.tmLight;
    Application.locale = Locale(tabDefinicoes['lingua'] == 'en' ? 'en' : 'pt');
  }

  void tabClientesAfterOpen(TComponent sender) => _mostrar();

  void tabelaError(TComponent sender) =>
      showSnackBar(TTextos.trf('Problema com os dados: {0}', [(sender as TDataSet).lastError ?? '']));

  void _mostrar() {
    final q = editPesquisa.text.trim().toLowerCase();
    final linhas = [
      for (final (i, c) in tabClientes.rows.indexed)
        if (q.isEmpty || _s(c, 'nome').toLowerCase().contains(q) || _s(c, 'cidade').toLowerCase().contains(q))
          (i, c),
    ]..sort((a, b) => _s(a.$2, 'nome').toLowerCase().compareTo(_s(b.$2, 'nome').toLowerCase()));
    listaClientes.items = [
      for (final (i, c) in linhas)
        TListItem(
          title: _s(c, 'nome'),
          subtitle: [_s(c, 'email'), _s(c, 'telefone')].where((s) => s.isNotEmpty).join(' · '),
          icon: c['ativo'] == false ? Icons.person_off_outlined : Icons.person_outline,
          trailing: _s(c, 'cidade'),
          data: i,
        ),
    ];
    labelTotal.caption =
        linhas.length == 1 ? TTextos.tr('1 cliente') : TTextos.trf('{0} clientes', [linhas.length]);
  }

  void editPesquisaChange(TComponent sender) => _mostrar();

  Future<void> btnNovoClick(TComponent sender) async {
    final ficha = TFormFicha(tabClientes, null);
    await ficha.show();
    final novo = ficha.gravado;
    if (novo != null && mounted) await TFormDetalhe(tabClientes, novo).show();
    if (mounted) _mostrar();
  }

  Future<void> listaClientesItemClick(TComponent sender) async {
    final i = listaClientes.selectedItem?.data as int?;
    if (i == null) return;
    await TFormDetalhe(tabClientes, i).show();
    if (mounted) _mostrar();
  }

  Future<void> btnDefinicoesClick(TComponent sender) async {
    await TFormDefinicoes(tabDefinicoes).show();
    if (mounted) _mostrar();
  }

  Future<void> btnSobreClick(TComponent sender) => TFormSobre().show();
}
'''),
  'FormDetalhe': _unit('FormDetalhe', ['form_ficha.dart'], r'''
String _s(TRecord r, String campo) => '${r[campo] ?? ''}';

class TFormDetalhe extends TFormDetalheBase {
  TFormDetalhe(this.tabela, this.indice);

  /// A TabClientes da FormLista e a posição do cliente nela.
  final TMemTable tabela;
  final int indice;

  void formCreate(TComponent sender) => _mostrar();

  void formLocaleChange(TComponent sender) => _mostrar();

  String _ou(String v) => v.isEmpty ? '—' : v;

  /// Os textos com dados (os fixos, como o Caption e os botões, estão no desenho).
  void _mostrar() {
    if (indice >= tabela.recordCount) return;
    final c = tabela.rows[indice];
    labelNomeDetalhe.caption = _s(c, 'nome');
    labelEmailDetalhe.caption = '${TTextos.tr('Email')}: ${_ou(_s(c, 'email'))}';
    labelTelefoneDetalhe.caption = '${TTextos.tr('Telefone')}: ${_ou(_s(c, 'telefone'))}';
    labelCidadeDetalhe.caption = '${TTextos.tr('Cidade')}: ${_ou(_s(c, 'cidade'))}';
    labelDesdeDetalhe.caption = '${TTextos.tr('Cliente desde')}: ${_ou(_s(c, 'desde'))}'
        '${c['ativo'] == false ? ' (${TTextos.tr('inativo')})' : ''}';
    labelNotasDetalhe.caption = _s(c, 'notas');
  }

  void btnVoltarDetalheClick(TComponent sender) => close();

  Future<void> btnEditarClick(TComponent sender) async {
    await TFormFicha(tabela, indice).show();
    if (mounted) _mostrar();
  }

  Future<void> btnApagarClick(TComponent sender) async {
    final nome = _s(tabela.rows[indice], 'nome');
    final ok = await confirmDlg(
      TTextos.tr('Apagar cliente'),
      TTextos.trf('Apagar "{0}"? Não se pode desfazer.', [nome]),
      confirm: TTextos.tr('Apagar'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    tabela.moveTo(indice);
    await tabela.delete();
    // Saiu da tabela mesmo que o ficheiro não se tenha gravado (o OnError avisou): o detalhe fecha,
    // para a posição não passar a ser a do cliente seguinte.
    if (tabela.lastError == null) showSnackBar(TTextos.tr('Cliente apagado.'));
    if (mounted) close();
  }
}
'''),
  'FormFicha': _unit('FormFicha', const [], r'''
String _s(TRecord r, String campo) => '${r[campo] ?? ''}';

class TFormFicha extends TFormFichaBase {
  TFormFicha(this.tabela, this.indice);

  /// A TabClientes da FormLista e a posição do cliente a editar (null = um cliente novo).
  final TMemTable tabela;
  final int? indice;

  /// A posição do cliente gravado ao fechar (null = cancelado).
  int? gravado;

  void formCreate(TComponent sender) {
    _titulo();
    final i = indice;
    if (i == null || i >= tabela.recordCount) return;
    final c = tabela.rows[i];
    editNome.text = _s(c, 'nome');
    editEmail.text = _s(c, 'email');
    editTelefone.text = _s(c, 'telefone');
    editCidade.text = _s(c, 'cidade');
    dateDesde.dateText = _s(c, 'desde');
    memoNotas.text = _s(c, 'notas');
    chkAtivo.checked = c['ativo'] != false;
  }

  void formLocaleChange(TComponent sender) => _titulo();

  /// O título depende de ser um cliente novo ou não (os outros textos estão no desenho).
  void _titulo() => caption = indice == null ? TTextos.tr('Novo cliente') : TTextos.tr('Editar cliente');

  /// Valida os campos e mostra o erro por baixo de cada um.
  bool _validar() {
    var ok = true;
    editNome.errorText = '';
    editEmail.errorText = '';
    editTelefone.errorText = '';
    if (editNome.text.trim().isEmpty) {
      editNome.errorText = TTextos.tr('Escreve o nome.');
      ok = false;
    }
    final email = editEmail.text.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      editEmail.errorText = TTextos.tr('O email não parece válido.');
      ok = false;
    }
    final tel = editTelefone.text.replaceAll(' ', '');
    if (tel.isNotEmpty && !RegExp(r'^\+?\d{9,15}$').hasMatch(tel)) {
      editTelefone.errorText = TTextos.tr('O telefone tem de ter 9 a 15 algarismos.');
      ok = false;
    }
    return ok;
  }

  void btnCancelarClick(TComponent sender) => close();

  /// Grava na TabClientes: o AutoSave escreve o clientes.json.
  Future<void> btnGravarClick(TComponent sender) async {
    if (!_validar()) return;
    final valores = <String, Object?>{
      'nome': editNome.text.trim(),
      'email': editEmail.text.trim(),
      'telefone': editTelefone.text.trim(),
      'cidade': editCidade.text.trim(),
      'desde': dateDesde.dateText,
      'notas': memoNotas.text.trim(),
      'ativo': chkAtivo.checked,
    };
    final i = indice;
    if (i == null) {
      tabela.insert(valores);
    } else {
      tabela.moveTo(i);
      for (final e in valores.entries) {
        tabela[e.key] = e.value;
      }
    }
    await tabela.post();
    if (!mounted) return;
    // O registo já está na tabela, mesmo que o ficheiro não se tenha gravado (o OnError avisou):
    // fecha-se na mesma, para gravar outra vez não o duplicar.
    gravado = i ?? tabela.recordCount - 1;
    if (tabela.lastError == null) showSnackBar(TTextos.tr('Cliente gravado.'));
    close();
  }
}
'''),
  'FormDefinicoes': _unit('FormDefinicoes', const [], r'''
class TFormDefinicoes extends TFormDefinicoesBase {
  TFormDefinicoes(this.definicoes);

  /// A TabDefinicoes da FormLista: um registo com o tema e a língua.
  final TMemTable definicoes;

  void formCreate(TComponent sender) => swEscuro.checked = definicoes['escuro'] == true;

  Future<void> swEscuroClick(TComponent sender) async {
    Application.themeMode = swEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
    definicoes['escuro'] = swEscuro.checked;
    await definicoes.post();
  }

  Future<void> _lingua(String l) async {
    Application.locale = Locale(l);
    definicoes['lingua'] = l;
    await definicoes.post();
  }

  Future<void> btnPortuguesClick(TComponent sender) => _lingua('pt');

  Future<void> btnInglesClick(TComponent sender) => _lingua('en');

  void btnVoltarDefinicoesClick(TComponent sender) => close();
}
'''),
  'FormSobre': _unit('FormSobre', const [], r'''
class TFormSobre extends TFormSobreBase {
  void btnFecharSobreClick(TComponent sender) => close();
}
'''),
};

/// Guião 1: os 5 ecrãs, a validação, gravar, a pesquisa, o tema e a língua.
const _guiao1 = <Object>[
  {'waitFor': 'EditPesquisa'},
  {'expect': {'ListaClientes.count': 3, 'BtnNovo.caption': 'Novo'}, 'timeout': 5000},
  {'screenshot': 'capturas/01-lista.png'},
  {'type': {'EditPesquisa': 'porto'}},
  {'expect': {'ListaClientes.count': 1}},
  {'screenshot': 'capturas/02-pesquisa.png'},
  {'type': {'EditPesquisa': ''}},
  {'click': 'BtnNovo'},
  {'waitFor': 'BtnGravar'},
  {'type': {'EditEmail': 'teresa'}},
  {'click': 'BtnGravar'},
  {'expect': {'EditNome.errorText': 'Escreve o nome.', 'EditEmail.errorText': 'O email não parece válido.'}},
  {'screenshot': 'capturas/03-ficha-validacao.png'},
  {'type': {'EditNome': 'Teresa Lima', 'EditEmail': 'teresa@exemplo.pt', 'EditTelefone': '913 000 111', 'EditCidade': 'Faro'}},
  {'click': 'BtnGravar'},
  {'waitFor': 'LabelNomeDetalhe'},
  {'expect': {'LabelNomeDetalhe.caption': 'Teresa Lima'}},
  {'screenshot': 'capturas/04-detalhe.png'},
  {'click': 'BtnVoltarDetalhe'},
  {'waitFor': 'EditPesquisa'},
  {'expect': {'ListaClientes.count': 4, 'LabelTotal.caption': '4 clientes'}},
  {'click': 'BtnDefinicoes'},
  {'waitFor': 'SwEscuro'},
  {'click': 'SwEscuro'},
  {'click': 'BtnIngles'},
  {'expect': {'LabelTituloDefinicoes.caption': 'Settings', 'SwEscuro.checked': true}},
  {'screenshot': 'capturas/05-definicoes-en-escuro.png'},
  {'click': 'BtnVoltarDefinicoes'},
  {'waitFor': 'EditPesquisa'},
  {'expect': {'BtnNovo.caption': 'New', 'LabelTotal.caption': '4 customers'}},
  {'screenshot': 'capturas/06-lista-en.png'},
  {'click': 'BtnSobre'},
  {'waitFor': 'BtnFecharSobre'},
  {'expect': {'LabelTituloSobre.caption': 'Customers'}},
  {'screenshot': 'capturas/07-sobre-en.png'},
  {'click': 'BtnFecharSobre'},
  {'waitFor': 'EditPesquisa'},
  {'close': true},
];

/// Guião 2: reabre a app e confirma que os dados e as definições ficaram no disco.
const _guiao2 = <Object>[
  {'waitFor': 'EditPesquisa'},
  {'expect': {'ListaClientes.count': 4, 'BtnNovo.caption': 'New'}, 'timeout': 5000},
  {'screenshot': 'capturas/08-reaberta.png'},
  {'click': 'BtnDefinicoes'},
  {'waitFor': 'BtnPortugues'},
  {'click': 'SwEscuro'},
  {'click': 'BtnPortugues'},
  {'expect': {'LabelTituloDefinicoes.caption': 'Definições'}},
  {'click': 'BtnVoltarDefinicoes'},
  {'waitFor': 'EditPesquisa'},
  {'expect': {'BtnNovo.caption': 'Novo'}},
  {'screenshot': 'capturas/09-lista-pt.png'},
  {'close': true},
];

Future<void> main(List<String> args) async {
  final pastas = [for (final a in args) if (!a.startsWith('--')) a];
  if (pastas.length > 1 || args.any((a) => a.startsWith('--') && a != '--sem-criar')) {
    stderr.writeln('Uso: dart run tool/prova_do_zero.dart [<pasta-mãe>] [--sem-criar]');
    stderr.writeln('  Sem pasta, a app fica em $_pastaExemplos\\$_name (a pasta que o utilizador abre).');
    exit(64);
  }
  final parent = Directory(pastas.isEmpty ? _pastaExemplos : pastas.single)..createSync(recursive: true);
  // Com a app já lá (o .radproj), refaz-se por cima sem criar o projeto de novo.
  final reuse = args.contains('--sem-criar') || File(p.join(parent.path, _name, '$_name.radproj')).existsSync();
  final dartrad = Directory.current.path;
  final runtimeFile = File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart'));
  if (!runtimeFile.existsSync()) {
    stderr.writeln('Corre a partir da pasta do DartRAD (falta lib/runtime/dartrad.dart).');
    exit(64);
  }
  final tool = FlutterTool(FlutterTool.detect(null));
  final io = ProjectIO(tool, runtimeFile.readAsStringSync(), unitSources: ProjectIO.unitSourcesFrom(dartrad));
  final dir = p.join(parent.path, _name);
  final clock = Stopwatch()..start();
  void step(String s) => stdout.writeln('[${(clock.elapsed.inSeconds / 60).toStringAsFixed(1)} min] $s');

  // Ficheiro ▸ Novo projeto.
  if (!reuse) {
    step('Novo projeto $_name em ${parent.path}');
    await io.createProject(name: _name, parentDir: parent.path, log: (l, _) => stdout.writeln('  $l'));
  }

  // Desenho, inspetor, editor de código e Gravar tudo.
  step('Os 5 formulários, os eventos, o código e Gravar tudo');
  for (final e in provaFicheirosApp().entries) {
    final f = File(p.joinAll([dir, ...e.key.split('/')]));
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(e.value.trimLeft());
  }
  // Os ficheiros de versões anteriores da prova (com --sem-criar): a tabela de textos já não existe.
  for (final antigo in ['clientes.dart', 'textos.dart']) {
    final f = File(p.join(dir, 'lib', 'app', antigo));
    if (f.existsSync()) f.deleteSync();
  }
  final units = provaUnits();
  final designs = provaDesigns();
  final proj = RadProject(
    dir: dir,
    name: _name,
    forms: [for (final d in designs) d.name],
    mainForm: 'FormLista',
    title: 'Clientes',
  );
  await io.saveProject(proj, [for (final d in designs) (root: d, code: units[d.name]!)]);
  for (final nome in provaRemoverFormsForaDoProjeto(dir, proj.forms)) {
    stdout.writeln('  apagado lib/forms/$nome (não está no $_name.radproj)');
  }

  Future<int> flutter(List<String> a) async {
    step('flutter ${a.join(' ')}');
    final sb = StringBuffer();
    final code = await tool.exec(a, dir, (l, _) => sb.writeln(l));
    stdout.writeln(sb.toString().trimRight().split('\n').map((l) => '  $l').join('\n'));
    return code;
  }

  if (await flutter(['pub', 'get', '--offline']) != 0) exit(1);
  final analyze = await flutter(['analyze', '--no-pub']);
  // F9: o IDE corre flutter run -d windows, que compila este mesmo .exe de Debug.
  if (await flutter(['build', 'windows', '--debug', '--no-pub']) != 0) exit(1);

  final exeDir = p.join(dir, 'build', 'windows', 'x64', 'runner', 'Debug');
  final exe = Directory(exeDir).listSync().whereType<File>().firstWhere((f) => f.path.toLowerCase().endsWith('.exe'));
  final guioes = Directory(p.join(dir, 'guioes'))..createSync(recursive: true);
  final appData = Directory.systemTemp.createTempSync('clientes_appdata_');
  Future<int> drive(String name, List<Object> script) async {
    final file = File(p.join(guioes.path, '$name.json'))
      ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(script));
    step('guião $name');
    final proc = await Process.start(
      exe.path,
      ['--dartrad-drive', file.path],
      workingDirectory: exeDir,
      environment: {'APPDATA': appData.path},
    );
    proc.stdout.drain<void>();
    proc.stderr.drain<void>();
    final code = await proc.exitCode.timeout(
      const Duration(seconds: 120),
      onTimeout: () {
        proc.kill();
        return -1;
      },
    );
    final log = File(p.join(guioes.path, '$name.log'));
    stdout.writeln('  código $code');
    if (log.existsSync()) stdout.writeln(log.readAsStringSync().trimRight().split('\n').map((l) => '    $l').join('\n'));
    return code;
  }

  final g1 = await drive('1-cinco-ecras', _guiao1);
  final g2 = g1 == 0 ? await drive('2-reabrir', _guiao2) : -2;
  try {
    appData.deleteSync(recursive: true);
  } on FileSystemException {
    // fica no temporário do sistema
  }
  step('analyze $analyze, guião 1 $g1, guião 2 $g2');
  final ok = analyze == 0 && g1 == 0 && g2 == 0;
  stdout.writeln(ok ? 'PROVA DO ZERO: passou.' : 'PROVA DO ZERO: FALHOU.');
  exit(ok ? 0 : 1);
}
