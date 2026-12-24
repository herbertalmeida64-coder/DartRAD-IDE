// Modelos de projeto (Ficheiro ▸ Novo projeto a partir de modelo…).
//
// Cada modelo é uma app pequena e completa, que corre sem rede: os dados de
// exemplo estão escritos em código (lib/app/). O projeto criado é um projeto
// DartRAD normal: os formulários (.rform + unidade .dart) e os ficheiros extra.
// Dart puro (sem Flutter), para servir também às ferramentas de linha de comandos.
import 'model.dart';

/// Um modelo de projeto.
class ProjectTemplate {
  const ProjectTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.defaultName,
    required this.title,
    required this.mainForm,
    required this.build,
    this.files = const {},
    this.seedColor = '',
  });

  /// Identificador estável (para testes e ferramentas).
  final String id;

  /// Nome e descrição de uma linha, em português (traduzidos no IDE com tr).
  final String name;
  final String description;

  /// Ícone Material (pelo nome, como na propriedade Icon).
  final String icon;

  /// Nome sugerido para o projeto.
  final String defaultName;

  /// Título da aplicação (Projeto ▸ Opções).
  final String title;

  /// O formulário que abre primeiro.
  final String mainForm;

  /// Os formulários (desenho e unidade), feitos de novo a cada chamada.
  final List<({CompModel root, String code})> Function() build;

  /// Ficheiros extra (caminho relativo à pasta do projeto → conteúdo), por ex.
  /// os dados de exemplo em lib/app/.
  final Map<String, String> files;

  /// Cor principal do tema ('' = a do DartRAD).
  final String seedColor;

  /// Os nomes dos formulários, com o principal em primeiro.
  List<String> formNames(List<({CompModel root, String code})> forms) {
    final names = [for (final f in forms) f.root.name];
    names
      ..remove(mainForm)
      ..insert(0, mainForm);
    return names;
  }
}

/// Os modelos disponíveis, pela ordem em que aparecem no diálogo.
const projectTemplates = <ProjectTemplate>[
  ProjectTemplate(
    id: 'lista-detalhe',
    name: 'Lista com detalhe',
    description: 'Contactos com pesquisa e uma ficha para criar, editar e apagar.',
    icon: 'list_alt',
    defaultName: 'Contactos',
    title: 'Contactos',
    mainForm: 'FormLista',
    build: _listaDetalhe,
    files: {'lib/app/contactos.dart': _contactosDart},
  ),
  ProjectTemplate(
    id: 'login',
    name: 'Login e área reservada',
    description: 'Entrar com email e palavra-passe (validados) e uma página inicial com mensagens.',
    icon: 'lock_outline',
    defaultName: 'AreaReservada',
    title: 'Área reservada',
    mainForm: 'FormLogin',
    build: _login,
    files: {'lib/app/sessao.dart': _sessaoDart},
    seedColor: '#FF00796B',
  ),
  ProjectTemplate(
    id: 'loja',
    name: 'Loja',
    description: 'Catálogo em grelha com filtros, ficha do produto e carrinho com o total.',
    icon: 'storefront',
    defaultName: 'Loja',
    title: 'Loja',
    mainForm: 'FormCatalogo',
    build: _loja,
    files: {'lib/app/loja.dart': _lojaDart},
    seedColor: '#FFEF6C00',
  ),
  ProjectTemplate(
    id: 'painel',
    name: 'Painel de administração',
    description: 'Barra de navegação com resumo em cartões, tabela de encomendas, clientes e definições.',
    icon: 'dashboard_outlined',
    defaultName: 'Painel',
    title: 'Painel de administração',
    mainForm: 'FormPainel',
    build: _painel,
    files: {'lib/app/painel.dart': _painelDart},
    seedColor: '#FF3949AB',
  ),
];

/// O modelo com o identificador [id] (null se não existir).
ProjectTemplate? templateById(String id) {
  for (final t in projectTemplates) {
    if (t.id == id) return t;
  }
  return null;
}

// -----------------------------------------------------------------------------
// Ajudas para escrever os formulários
// -----------------------------------------------------------------------------

/// Um componente. Os mapas e a lista são copiados: o designer pode alterá-los.
CompModel _c(
  String type,
  String name,
  Map<String, Object?> props, {
  List<CompModel> kids = const [],
  Map<String, String> on = const {},
}) => CompModel(type: type, name: name, props: Map.of(props), events: Map.of(on), children: List.of(kids));

/// Um formulário com o conteúdo num TScrollBox que ocupa tudo (o ecrã típico que se
/// adapta ao telemóvel e ao computador).
CompModel _form(
  String name,
  String caption,
  int w,
  int h,
  List<CompModel> kids, {
  bool titleBar = true,
  Map<String, String> on = const {},
}) => _c(
  'TForm',
  name,
  {'Caption': caption, 'Width': w, 'Height': h, if (!titleBar) 'TitleBar': false, 'AutoScroll': false},
  kids: kids,
  on: on,
);

CompModel _scroll(String name, int w, int h, int maxWidth, List<CompModel> kids, {int padding = 16, int gap = 12}) =>
    _c('TScrollBox', name, {
      'Align': 'alClient',
      'Width': w,
      'Height': h,
      'Padding': padding,
      'Gap': gap,
      'MaxContentWidth': maxWidth,
    }, kids: kids);

CompModel _label(
  String name,
  String caption, {
  num? size,
  bool bold = false,
  String? color,
  bool wrap = true,
  String? align,
  Map<String, Object?> more = const {},
}) => _c('TLabel', name, {
  'Caption': caption,
  'Width': 300,
  'Height': 20,
  'Font.Size': ?size,
  if (bold) 'Font.Bold': true,
  'Font.Color': ?color,
  if (wrap) 'WordWrap': true,
  'Alignment': ?align,
  ...more,
});

CompModel _row(
  String name,
  List<CompModel> kids, {
  int gap = 8,
  bool wrap = false,
  Map<String, Object?> more = const {},
}) => _c('TFlowPanel', name, {
  'Direction': 'fdRow',
  'Padding': 0,
  'Gap': gap,
  if (wrap) 'Wrap': true,
  'Width': 300,
  'Height': 48,
  ...more,
}, kids: kids);

/// Cabeçalho de uma unidade de formulário de um modelo.
String _unit(String form, String about, List<String> imports, String body) {
  final unit = unitName(form);
  final b = StringBuffer()
    ..writeln('// Unidade do formulário $form: $about')
    ..writeln('// O desenho está em $unit.rform e o código gerado em $unit.g.dart.')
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

// =============================================================================
// 1. Lista com detalhe (contactos)
// =============================================================================

List<({CompModel root, String code})> _listaDetalhe() => [
  (
    root: _form(
      'FormLista',
      'Contactos',
      480,
      760,
      [
        _scroll('ScrollLista', 480, 760, 760, [
          _row('LinhaPesquisa', [
            _c(
              'TEdit',
              'EditPesquisa',
              {'Align': 'alClient', 'Width': 300, 'TextHint': 'Pesquisar por nome ou cidade'},
              on: {'OnChange': 'editPesquisaChange'},
            ),
            _c(
              'TButton',
              'BtnNovo',
              {'Caption': 'Novo', 'Icon': 'add', 'Style': 'bsFilled', 'AutoSize': true, 'Height': 40},
              on: {'OnClick': 'btnNovoClick'},
            ),
          ]),
          _label('LabelTotal', '', size: 12, color: 'clOnSurfaceVariant'),
          _c(
            'TListView',
            'ListaContactos',
            {'Width': 448, 'Height': 400, 'EmptyText': 'Nenhum contacto encontrado.'},
            on: {'OnItemClick': 'listaContactosItemClick'},
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormLista', 'a lista de contactos, com pesquisa.', [
      '../app/contactos.dart',
      'form_contacto.dart',
    ], _formListaCode),
  ),
  (
    root: _form(
      'FormContacto',
      'Contacto',
      480,
      760,
      [
        _scroll('ScrollContacto', 480, 760, 640, [
          _label('LabelNome', 'Nome *', bold: true),
          _c('TEdit', 'EditNome', {'Width': 300, 'TextHint': 'Nome e apelido'}),
          _label('LabelEmail', 'Email', bold: true),
          _c('TEdit', 'EditEmail', {'Width': 300, 'TextHint': 'nome@exemplo.pt', 'KeyboardType': 'ktEmail'}),
          _label('LabelTelefone', 'Telefone', bold: true),
          _c('TEdit', 'EditTelefone', {'Width': 300, 'TextHint': '912 345 678', 'KeyboardType': 'ktPhone'}),
          _label('LabelCidade', 'Cidade', bold: true),
          _c('TComboBox', 'ComboCidade', {'Width': 300, 'Height': 48, 'TextHint': 'Escolhe a cidade'}),
          _label('LabelNotas', 'Notas', bold: true),
          _c('TMemo', 'MemoNotas', {'Width': 300, 'Height': 100}),
          _c('TSwitch', 'SwFavorito', {'Width': 300, 'Height': 32, 'Caption': 'Favorito'}),
          _row('LinhaBotoes', [
            _c(
              'TButton',
              'BtnApagar',
              {'Caption': 'Apagar', 'Icon': 'delete_outline', 'Style': 'bsOutlined', 'Width': 130, 'Height': 44},
              on: {'OnClick': 'btnApagarClick'},
            ),
            _c(
              'TButton',
              'BtnGravar',
              {'Caption': 'Guardar', 'Icon': 'save', 'Style': 'bsFilled', 'Align': 'alClient', 'Height': 44},
              on: {'OnClick': 'btnGravarClick'},
            ),
          ]),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormContacto', 'a ficha de um contacto (criar, editar e apagar).', [
      '../app/contactos.dart',
    ], _formContactoCode),
  ),
];

const _formListaCode = r'''
class TFormLista extends TFormListaBase {
  void formCreate(TComponent sender) {
    _mostrar();
  }

  /// Mostra os contactos que correspondem à pesquisa, por ordem alfabética.
  void _mostrar() {
    final lista = Contactos.procurar(editPesquisa.text);
    listaContactos.items = [
      for (final c in lista)
        TListItem(
          title: c.nome,
          subtitle: [c.email, c.telefone].where((s) => s.isNotEmpty).join(' · '),
          icon: c.favorito ? Icons.star : Icons.person_outline,
          trailing: c.cidade,
          section: c.inicial,
          data: c,
        ),
    ];
    labelTotal.caption = lista.length == 1 ? '1 contacto' : '${lista.length} contactos';
  }

  void editPesquisaChange(TComponent sender) {
    _mostrar();
  }

  Future<void> btnNovoClick(TComponent sender) async {
    await TFormContacto(null).show();
    if (mounted) _mostrar();
  }

  Future<void> listaContactosItemClick(TComponent sender) async {
    final c = listaContactos.selectedItem?.data as Contacto?;
    if (c == null) return;
    await TFormContacto(c).show();
    if (mounted) _mostrar();
  }
}
''';

const _formContactoCode = r'''
class TFormContacto extends TFormContactoBase {
  TFormContacto(this.contacto);

  /// O contacto a editar (null = um contacto novo).
  final Contacto? contacto;

  void formCreate(TComponent sender) {
    comboCidade.items.assign(Contactos.cidades);
    final c = contacto;
    if (c == null) {
      caption = 'Novo contacto';
      btnApagar.visible = false;
      return;
    }
    caption = c.nome;
    editNome.text = c.nome;
    editEmail.text = c.email;
    editTelefone.text = c.telefone;
    comboCidade.itemIndex = Contactos.cidades.indexOf(c.cidade);
    memoNotas.text = c.notas;
    swFavorito.checked = c.favorito;
  }

  /// Valida os campos e mostra o erro por baixo de cada um.
  bool _validar() {
    var ok = true;
    editNome.errorText = '';
    editEmail.errorText = '';
    if (editNome.text.trim().isEmpty) {
      editNome.errorText = 'Escreve o nome.';
      ok = false;
    }
    final email = editEmail.text.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      editEmail.errorText = 'O email não parece válido.';
      ok = false;
    }
    return ok;
  }

  void btnGravarClick(TComponent sender) {
    if (!_validar()) return;
    final c = contacto ?? Contacto(nome: '');
    c
      ..nome = editNome.text.trim()
      ..email = editEmail.text.trim()
      ..telefone = editTelefone.text.trim()
      ..cidade = comboCidade.text
      ..notas = memoNotas.text.trim()
      ..favorito = swFavorito.checked;
    Contactos.gravar(c);
    showSnackBar('Contacto guardado.');
    close(true);
  }

  Future<void> btnApagarClick(TComponent sender) async {
    final c = contacto;
    if (c == null) return;
    final ok = await confirmDlg('Apagar contacto', 'Apagar "${c.nome}"? Não se pode desfazer.',
        confirm: 'Apagar', destructive: true);
    if (!ok || !mounted) return;
    Contactos.apagar(c);
    showSnackBar('Contacto apagado.');
    close(true);
  }
}
''';

const _contactosDart = r'''
// Dados de exemplo do modelo "Lista com detalhe", escritos em código (sem rede).
// Para guardar a sério, troca a lista por uma base de dados ou por uma API:
// os formulários só usam Contactos.procurar, gravar e apagar.

class Contacto {
  Contacto({
    required this.nome,
    this.email = '',
    this.telefone = '',
    this.cidade = '',
    this.notas = '',
    this.favorito = false,
  });

  String nome;
  String email;
  String telefone;
  String cidade;
  String notas;
  bool favorito;

  /// A primeira letra do nome (para as secções da lista).
  String get inicial => nome.isEmpty ? '#' : nome.substring(0, 1).toUpperCase();
}

class Contactos {
  Contactos._();

  static const cidades = ['Aveiro', 'Braga', 'Coimbra', 'Évora', 'Faro', 'Lisboa', 'Porto', 'Viseu'];

  static final List<Contacto> todos = [
    Contacto(
      nome: 'Ana Ribeiro',
      email: 'ana.ribeiro@exemplo.pt',
      telefone: '912 345 678',
      cidade: 'Lisboa',
      notas: 'Cliente desde 2019. Prefere ser contactada por email.',
      favorito: true,
    ),
    Contacto(nome: 'Bruno Costa', email: 'bruno.costa@exemplo.pt', telefone: '913 222 111', cidade: 'Porto'),
    Contacto(nome: 'Carla Mendes', email: 'carla@exemplo.pt', telefone: '914 555 010', cidade: 'Coimbra'),
    Contacto(
      nome: 'Diogo Santos',
      telefone: '915 777 333',
      cidade: 'Braga',
      notas: 'Ligar depois das 18h.',
    ),
    Contacto(nome: 'Eva Martins', email: 'eva.martins@exemplo.pt', cidade: 'Faro', favorito: true),
    Contacto(nome: 'Filipe Lopes', email: 'filipe.lopes@exemplo.pt', telefone: '916 101 202', cidade: 'Aveiro'),
    Contacto(nome: 'Inês Carvalho', email: 'ines@exemplo.pt', telefone: '917 303 404', cidade: 'Lisboa'),
    Contacto(nome: 'João Pereira', email: 'joao.pereira@exemplo.pt', telefone: '918 505 606', cidade: 'Évora'),
    Contacto(nome: 'Marta Sousa', email: 'marta.sousa@exemplo.pt', cidade: 'Viseu'),
    Contacto(nome: 'Rui Almeida', email: 'rui@exemplo.pt', telefone: '919 808 909', cidade: 'Porto'),
  ];

  /// Os contactos cujo nome, email ou cidade contém [texto], por ordem alfabética.
  static List<Contacto> procurar(String texto) {
    final q = texto.trim().toLowerCase();
    final lista = [
      for (final c in todos)
        if (q.isEmpty ||
            c.nome.toLowerCase().contains(q) ||
            c.email.toLowerCase().contains(q) ||
            c.cidade.toLowerCase().contains(q))
          c,
    ];
    lista.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return lista;
  }

  /// Junta [c] à lista (se for novo). As alterações já estão no próprio objeto.
  static void gravar(Contacto c) {
    if (!todos.contains(c)) todos.add(c);
  }

  static void apagar(Contacto c) => todos.remove(c);
}
''';

// =============================================================================
// 2. Login e área reservada
// =============================================================================

List<({CompModel root, String code})> _login() => [
  (
    root: _form(
      'FormLogin',
      'Entrar',
      480,
      720,
      titleBar: false,
      [
        _scroll('ScrollLogin', 480, 720, 400, padding: 24, [
          _c('TIcon', 'IconCadeado', {
            'Width': 72,
            'Height': 88,
            'Icon': 'lock_outline',
            'IconSize': 56,
            'IconColor': 'clPrimary',
          }),
          _label('LabelTitulo', 'Bem-vindo', size: 26, bold: true, align: 'taCenter'),
          _label(
            'LabelSubtitulo',
            'Entra com a tua conta para continuar.',
            color: 'clOnSurfaceVariant',
            align: 'taCenter',
          ),
          _c(
            'TEdit',
            'EditEmail',
            {'Width': 300, 'TextHint': 'Email', 'KeyboardType': 'ktEmail'},
            on: {'OnChange': 'camposChange'},
          ),
          _c(
            'TEdit',
            'EditSenha',
            {'Width': 300, 'TextHint': 'Palavra-passe', 'Password': true},
            on: {'OnChange': 'camposChange', 'OnSubmit': 'btnEntrarClick'},
          ),
          _c('TCheckBox', 'ChkLembrar', {'Width': 300, 'Height': 24, 'Caption': 'Lembrar o email'}),
          _c(
            'TButton',
            'BtnEntrar',
            {'Caption': 'Entrar', 'Icon': 'login', 'Style': 'bsFilled', 'Width': 300, 'Height': 44},
            on: {'OnClick': 'btnEntrarClick'},
          ),
          _label('LabelErro', '', color: 'clError', bold: true, align: 'taCenter', more: {'Visible': false}),
          _label(
            'LabelDica',
            'Contas de demonstração: ana@exemplo.pt / 1234 e rui@exemplo.pt / abcd',
            size: 12,
            color: 'clOnSurfaceVariant',
            align: 'taCenter',
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormLogin', 'entrar com email e palavra-passe.', [
      '../app/sessao.dart',
      'form_inicio.dart',
    ], _formLoginCode),
  ),
  (
    root: _form(
      'FormInicio',
      'Área reservada',
      480,
      720,
      [
        _scroll('ScrollInicio', 480, 720, 720, [
          _row(
            'PainelOla',
            gap: 16,
            more: {'Padding': 16, 'BorderRadius': 16, 'Color': 'clPrimaryContainer'},
            [
              _c('TIcon', 'IconAvatar', {
                'Width': 56,
                'Height': 56,
                'Icon': 'account_circle',
                'IconSize': 48,
                'IconColor': 'clOnPrimaryContainer',
              }),
              _c(
                'TFlowPanel',
                'PainelNome',
                {'Align': 'alClient', 'Width': 200, 'Height': 56, 'Padding': 0, 'Gap': 2},
                kids: [
                  _label('LabelOla', 'Olá!', size: 20, bold: true, color: 'clOnPrimaryContainer'),
                  _label('LabelFuncao', '', color: 'clOnPrimaryContainer'),
                ],
              ),
            ],
          ),
          _label('LabelSessao', '', size: 12, color: 'clOnSurfaceVariant'),
          _c(
            'TGridPanel',
            'GridAtalhos',
            {'Width': 448, 'Height': 80, 'ColumnsPhone': 2, 'ColumnsTablet': 4, 'ColumnsDesktop': 4, 'Padding': 0},
            kids: [
              for (final (n, cap, ic) in [
                ('BtnPerfil', 'Perfil', 'person_outline'),
                ('BtnDocumentos', 'Documentos', 'folder_outlined'),
                ('BtnAgenda', 'Agenda', 'event_outlined'),
                ('BtnAjuda', 'Ajuda', 'help_outline'),
              ])
                _c(
                  'TButton',
                  n,
                  {
                    'Caption': cap,
                    'Icon': ic,
                    'IconPosition': 'ipTop',
                    'Style': 'bsOutlined',
                    'Width': 100,
                    'Height': 72,
                  },
                  on: {'OnClick': 'atalhoClick'},
                ),
            ],
          ),
          _label('LabelMensagens', 'Mensagens', size: 16, bold: true),
          _c(
            'TListView',
            'ListaMensagens',
            {'Width': 448, 'Height': 300, 'EmptyText': 'Sem mensagens.'},
            on: {'OnItemClick': 'listaMensagensItemClick'},
          ),
          _c(
            'TButton',
            'BtnSair',
            {'Caption': 'Terminar sessão', 'Icon': 'logout', 'Style': 'bsOutlined', 'Width': 300, 'Height': 44},
            on: {'OnClick': 'btnSairClick'},
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate', 'OnCloseQuery': 'formCloseQuery', 'OnClose': 'formClose'},
    ),
    code: _unit('FormInicio', 'a página inicial da área reservada.', ['../app/sessao.dart'], _formInicioCode),
  ),
];

const _formLoginCode = r'''
class TFormLogin extends TFormLoginBase {
  void formCreate(TComponent sender) {
    editEmail.text = Sessao.emailLembrado;
    chkLembrar.checked = Sessao.emailLembrado.isNotEmpty;
  }

  /// Ao escrever, os avisos de erro desaparecem.
  void camposChange(TComponent sender) {
    editEmail.errorText = '';
    editSenha.errorText = '';
    labelErro.visible = false;
  }

  /// Valida o formato antes de perguntar ao "servidor".
  bool _validar() {
    var ok = true;
    final email = editEmail.text.trim();
    if (email.isEmpty) {
      editEmail.errorText = 'Escreve o teu email.';
      ok = false;
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      editEmail.errorText = 'O email não parece válido.';
      ok = false;
    }
    if (editSenha.text.length < 4) {
      editSenha.errorText = 'A palavra-passe tem pelo menos 4 caracteres.';
      ok = false;
    }
    return ok;
  }

  Future<void> btnEntrarClick(TComponent sender) async {
    if (!btnEntrar.enabled || !_validar()) return;
    btnEntrar.enabled = false;
    btnEntrar.caption = 'A entrar…';
    labelErro.visible = false;
    final u = await Sessao.entrar(editEmail.text, editSenha.text);
    if (!mounted) return;
    btnEntrar.enabled = true;
    btnEntrar.caption = 'Entrar';
    if (u == null) {
      labelErro.caption = 'Email ou palavra-passe errados.';
      labelErro.visible = true;
      editSenha.clear();
      return;
    }
    Sessao.emailLembrado = chkLembrar.checked ? editEmail.text.trim() : '';
    editSenha.clear();
    // A área reservada abre por cima; ao terminar a sessão, volta-se aqui.
    await TFormInicio().show();
    if (!mounted) return;
    editEmail.text = Sessao.emailLembrado;
  }
}
''';

const _formInicioCode = r'''
class TFormInicio extends TFormInicioBase {
  void formCreate(TComponent sender) {
    final u = Sessao.atual;
    if (u == null) return;
    labelOla.caption = 'Olá, ${u.nome}!';
    labelFuncao.caption = u.funcao;
    labelSessao.caption = 'Sessão iniciada às ${timeToStr(Sessao.entrada ?? now())} com ${u.email}.';
    _mostrarMensagens();
  }

  void _mostrarMensagens() {
    listaMensagens.items = [
      for (final m in Sessao.mensagens)
        TListItem(
          title: m.assunto,
          subtitle: m.resumo,
          icon: m.lida ? Icons.drafts_outlined : Icons.mail_outline,
          trailing: m.data,
          badge: m.lida ? '' : 'Nova',
          data: m,
        ),
    ];
  }

  Future<void> listaMensagensItemClick(TComponent sender) async {
    final m = listaMensagens.selectedItem?.data as Mensagem?;
    if (m == null) return;
    m.lida = true;
    _mostrarMensagens();
    await showMessage('${m.assunto}\n\n${m.texto}');
  }

  /// Os quatro atalhos usam o mesmo procedimento: o sender diz qual foi.
  void atalhoClick(TComponent sender) {
    final nome = (sender as TButton).caption;
    showMessage('Aqui abria o ecrã "$nome". Cria-o em Ficheiro ▸ Novo formulário e abre-o com show().');
  }

  void btnSairClick(TComponent sender) {
    close();
  }

  /// Corre no close() e no Voltar do sistema: pergunta antes de sair.
  Future<void> formCloseQuery(TComponent sender) async {
    canClose = await confirmDlg('Terminar sessão', 'Queres sair da área reservada?', confirm: 'Sair');
  }

  void formClose(TComponent sender) {
    Sessao.sair();
  }
}
''';

const _sessaoDart = r'''
// Sessão do modelo "Login e área reservada": contas e mensagens de demonstração,
// escritas em código (sem rede).
//
// ATENÇÃO: numa app a sério, a palavra-passe é verificada no servidor (por HTTPS) e
// nunca fica escrita no código da app. Troca Sessao.entrar pela chamada à tua API.

class Utilizador {
  const Utilizador({required this.nome, required this.email, required this.funcao});

  final String nome;
  final String email;
  final String funcao;
}

class Mensagem {
  Mensagem({required this.assunto, required this.resumo, required this.texto, required this.data, this.lida = false});

  final String assunto;
  final String resumo;
  final String texto;
  final String data;
  bool lida;
}

class Sessao {
  Sessao._();

  /// Contas de demonstração: email → (palavra-passe, utilizador).
  static const _contas = {
    'ana@exemplo.pt': ('1234', Utilizador(nome: 'Ana', email: 'ana@exemplo.pt', funcao: 'Administradora')),
    'rui@exemplo.pt': ('abcd', Utilizador(nome: 'Rui', email: 'rui@exemplo.pt', funcao: 'Técnico de apoio')),
  };

  /// Quem entrou (null = ninguém).
  static Utilizador? atual;

  /// Quando entrou.
  static DateTime? entrada;

  /// O email lembrado no ecrã de entrada ('' = nenhum).
  static String emailLembrado = '';

  /// Verifica o email e a palavra-passe. Devolve o utilizador, ou null se estiverem errados.
  static Future<Utilizador?> entrar(String email, String senha) async {
    await Future<void>.delayed(const Duration(milliseconds: 600)); // como se fosse ao servidor
    final conta = _contas[email.trim().toLowerCase()];
    if (conta == null || conta.$1 != senha) return null;
    atual = conta.$2;
    entrada = DateTime.now();
    return atual;
  }

  static void sair() {
    atual = null;
    entrada = null;
  }

  static final List<Mensagem> mensagens = [
    Mensagem(
      assunto: 'Bem-vindo à área reservada',
      resumo: 'O que podes fazer aqui.',
      texto: 'Nesta área vês as tuas mensagens e os atalhos para os teus dados. '
          'Este ecrã é um modelo: muda-o no designer do DartRAD.',
      data: 'hoje',
    ),
    Mensagem(
      assunto: 'Reunião de equipa',
      resumo: 'Quinta-feira às 10h, na sala 2.',
      texto: 'A reunião semanal passa para quinta-feira às 10h, na sala 2. Traz as notas da semana.',
      data: 'ontem',
    ),
    Mensagem(
      assunto: 'Documentos atualizados',
      resumo: 'O regulamento interno tem uma versão nova.',
      texto: 'Já está disponível a versão 2.1 do regulamento interno, na pasta Documentos.',
      data: '2 dias',
      lida: true,
    ),
  ];
}
''';

// =============================================================================
// 3. Loja
// =============================================================================

List<({CompModel root, String code})> _loja() => [
  (
    root: _form(
      'FormCatalogo',
      'Loja',
      1000,
      720,
      [
        _scroll('ScrollCatalogo', 1000, 720, 1100, [
          _row('LinhaTopo', [
            _c(
              'TEdit',
              'EditPesquisa',
              {'Align': 'alClient', 'Width': 300, 'TextHint': 'Pesquisar produtos'},
              on: {'OnChange': 'filtroChange'},
            ),
            _c(
              'TButton',
              'BtnCarrinho',
              {
                'Caption': 'Carrinho',
                'Icon': 'shopping_cart_outlined',
                'Style': 'bsFilled',
                'AutoSize': true,
                'Height': 40,
              },
              on: {'OnClick': 'btnCarrinhoClick'},
            ),
          ]),
          _row('LinhaCategorias', wrap: true, [
            for (final (n, cap) in [
              ('ChipTodos', 'Todos'),
              ('ChipCafe', 'Café'),
              ('ChipLivros', 'Livros'),
              ('ChipCasa', 'Casa'),
              ('ChipTecnologia', 'Tecnologia'),
            ])
              _c(
                'TChip',
                n,
                {'Caption': cap, 'Kind': 'ckFilter', if (n == 'ChipTodos') 'Checked': true, 'Width': 100, 'Height': 40},
                on: {'OnClick': 'chipCategoriaClick'},
              ),
          ]),
          _c('TGridPanel', 'GridProdutos', {
            'Width': 968,
            'Height': 400,
            'ColumnsPhone': 2,
            'ColumnsTablet': 3,
            'ColumnsDesktop': 4,
            'Padding': 0,
            'Gap': 12,
          }),
          _label(
            'LabelVazio',
            'Nenhum produto com esse nome.',
            color: 'clOnSurfaceVariant',
            align: 'taCenter',
            more: {'Visible': false},
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormCatalogo', 'o catálogo da loja.', [
      '../app/loja.dart',
      'form_produto.dart',
      'form_carrinho.dart',
    ], _formCatalogoCode),
  ),
  (
    root: _form(
      'FormProduto',
      'Produto',
      480,
      760,
      [
        _scroll('ScrollProduto', 480, 760, 640, [
          _c('TIcon', 'IconProduto', {'Width': 448, 'Height': 180, 'Icon': 'shopping_bag_outlined', 'IconSize': 96}),
          _label('LabelNome', 'Produto', size: 22, bold: true),
          _c('TChip', 'ChipCategoria', {'Caption': 'Categoria', 'Width': 100, 'Height': 32}),
          _label('LabelPreco', '0,00 €', size: 20, bold: true, color: 'clPrimary'),
          _label('LabelDescricao', ''),
          _row('LinhaQuantidade', [
            _label('LabelQtdTitulo', 'Quantidade', wrap: false),
            _c(
              'TIconButton',
              'BtnMenos',
              {'Width': 48, 'Height': 48, 'Icon': 'remove', 'Hint': 'Menos um'},
              on: {'OnClick': 'btnMenosClick'},
            ),
            _label('LabelQtd', '1', size: 18, bold: true, wrap: false),
            _c(
              'TIconButton',
              'BtnMais',
              {'Width': 48, 'Height': 48, 'Icon': 'add', 'Hint': 'Mais um'},
              on: {'OnClick': 'btnMaisClick'},
            ),
          ]),
          _label('LabelSubtotal', '', color: 'clOnSurfaceVariant'),
          _c(
            'TButton',
            'BtnAdicionar',
            {
              'Caption': 'Adicionar ao carrinho',
              'Icon': 'add_shopping_cart',
              'Style': 'bsFilled',
              'Width': 300,
              'Height': 44,
            },
            on: {'OnClick': 'btnAdicionarClick'},
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormProduto', 'a ficha de um produto.', ['../app/loja.dart'], _formProdutoCode),
  ),
  (
    root: _form(
      'FormCarrinho',
      'Carrinho',
      480,
      760,
      [
        _scroll('ScrollCarrinho', 480, 760, 720, [
          _c(
            'TListView',
            'ListaCarrinho',
            {'Width': 448, 'Height': 300, 'EmptyText': 'O carrinho está vazio.', 'ShowChevron': false},
            on: {'OnItemClick': 'listaCarrinhoItemClick'},
          ),
          _label('LabelDica', 'Toca num produto para o tirar do carrinho.', size: 12, color: 'clOnSurfaceVariant'),
          _row('LinhaTotal', [
            _label('LabelTotalTitulo', 'Total', size: 18, bold: true, wrap: false, more: {'Align': 'alClient'}),
            _label('LabelTotal', '0,00 €', size: 22, bold: true, color: 'clPrimary', wrap: false),
          ]),
          _c(
            'TButton',
            'BtnFinalizar',
            {'Caption': 'Finalizar encomenda', 'Icon': 'check', 'Style': 'bsFilled', 'Width': 300, 'Height': 44},
            on: {'OnClick': 'btnFinalizarClick'},
          ),
          _c(
            'TButton',
            'BtnContinuar',
            {'Caption': 'Continuar a comprar', 'Style': 'bsText', 'Width': 300, 'Height': 40},
            on: {'OnClick': 'btnContinuarClick'},
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormCarrinho', 'o carrinho de compras.', ['../app/loja.dart'], _formCarrinhoCode),
  ),
];

const _formCatalogoCode = r'''
class TFormCatalogo extends TFormCatalogoBase {
  String _categoria = 'Todos';

  void formCreate(TComponent sender) {
    _mostrar();
    _atualizarCarrinho();
  }

  /// Refaz os cartões da grelha com os produtos da categoria e da pesquisa.
  void _mostrar() {
    final q = editPesquisa.text.trim().toLowerCase();
    final lista = [
      for (final p in catalogo)
        if ((_categoria == 'Todos' || p.categoria == _categoria) && (q.isEmpty || p.nome.toLowerCase().contains(q))) p,
    ];
    for (final c in List.of(gridProdutos.components)) {
      gridProdutos.remove(c);
    }
    for (final p in lista) {
      gridProdutos.add(_cartao(p));
    }
    labelVazio.visible = lista.isEmpty;
  }

  /// Um cartão de produto, feito em código (como no designer, mas um por produto).
  TFlowPanel _cartao(Produto p) {
    final cartao = TFlowPanel()
      ..name = 'Cartao${p.id}'
      ..padding = 12
      ..gap = 6
      ..borderRadius = 12
      ..color = clSurfaceContainerLow
      ..borderColor = clOutlineVariant
      ..semanticLabel = '${p.nome}, ${euros(p.preco)}'
      ..onClick = (_) => _abrir(p);
    cartao.add(TIcon()
      ..icon = p.icone
      ..iconSize = 44
      ..iconColor = Colors.black87
      ..color = p.cor
      ..height = 88
      ..excludeSemantics = true);
    cartao.add(TLabel()
      ..caption = p.nome
      ..fontBold = true
      ..wordWrap = true);
    cartao.add(TLabel()
      ..caption = p.categoria
      ..fontSize = 12
      ..fontColor = clOnSurfaceVariant);
    cartao.add(TLabel()
      ..caption = euros(p.preco)
      ..fontSize = 16
      ..fontBold = true
      ..fontColor = clPrimary);
    cartao.add(TButton()
      ..caption = 'Adicionar'
      ..icon = Icons.add_shopping_cart
      ..style = TButtonStyle.bsFilled
      ..height = 36
      ..onClick = (_) => _adicionar(p));
    return cartao;
  }

  void _adicionar(Produto p) {
    Carrinho.adicionar(p);
    _atualizarCarrinho();
    showSnackBar('${p.nome} está no carrinho.', action: 'Ver', onAction: _abrirCarrinho);
  }

  Future<void> _abrir(Produto p) async {
    await TFormProduto(p).show();
    if (mounted) _atualizarCarrinho();
  }

  Future<void> _abrirCarrinho() async {
    await TFormCarrinho().show();
    if (mounted) _atualizarCarrinho();
  }

  void _atualizarCarrinho() {
    final n = Carrinho.quantidade;
    btnCarrinho.caption = n == 0 ? 'Carrinho' : 'Carrinho ($n) · ${euros(Carrinho.total)}';
  }

  void filtroChange(TComponent sender) {
    _mostrar();
  }

  /// Os filtros de categoria: só um fica ligado.
  void chipCategoriaClick(TComponent sender) {
    final escolhido = sender as TChip;
    for (final c in [chipTodos, chipCafe, chipLivros, chipCasa, chipTecnologia]) {
      c.checked = identical(c, escolhido);
    }
    _categoria = escolhido.caption;
    _mostrar();
  }

  void btnCarrinhoClick(TComponent sender) {
    _abrirCarrinho();
  }
}
''';

const _formProdutoCode = r'''
class TFormProduto extends TFormProdutoBase {
  TFormProduto(this.produto);

  final Produto produto;
  int _quantidade = 1;

  void formCreate(TComponent sender) {
    final p = produto;
    caption = p.nome;
    iconProduto
      ..icon = p.icone
      ..color = p.cor
      ..iconColor = Colors.black87;
    labelNome.caption = p.nome;
    chipCategoria.caption = p.categoria;
    labelPreco.caption = euros(p.preco);
    labelDescricao.caption = p.descricao;
    _mostrarQuantidade();
  }

  void _mostrarQuantidade() {
    labelQtd.caption = '$_quantidade';
    labelSubtotal.caption = 'Subtotal: ${euros(produto.preco * _quantidade)}';
    btnMenos.enabled = _quantidade > 1;
  }

  void btnMenosClick(TComponent sender) {
    if (_quantidade > 1) _quantidade--;
    _mostrarQuantidade();
  }

  void btnMaisClick(TComponent sender) {
    if (_quantidade < 99) _quantidade++;
    _mostrarQuantidade();
  }

  void btnAdicionarClick(TComponent sender) {
    Carrinho.adicionar(produto, _quantidade);
    showSnackBar('$_quantidade × ${produto.nome} no carrinho.');
    close();
  }
}
''';

const _formCarrinhoCode = r'''
class TFormCarrinho extends TFormCarrinhoBase {
  void formCreate(TComponent sender) {
    _mostrar();
  }

  void _mostrar() {
    listaCarrinho.items = [
      for (final e in Carrinho.itens.entries)
        TListItem(
          title: e.key.nome,
          subtitle: '${e.value} × ${euros(e.key.preco)}',
          icon: e.key.icone,
          trailing: euros(e.key.preco * e.value),
          data: e.key,
        ),
    ];
    labelTotal.caption = euros(Carrinho.total);
    btnFinalizar.enabled = Carrinho.itens.isNotEmpty;
    labelDica.visible = Carrinho.itens.isNotEmpty;
  }

  Future<void> listaCarrinhoItemClick(TComponent sender) async {
    final p = listaCarrinho.selectedItem?.data as Produto?;
    if (p == null) return;
    final ok = await confirmDlg('Tirar do carrinho', 'Tirar "${p.nome}" do carrinho?', confirm: 'Tirar');
    if (!ok || !mounted) return;
    Carrinho.remover(p);
    _mostrar();
  }

  Future<void> btnFinalizarClick(TComponent sender) async {
    final total = euros(Carrinho.total);
    final ok = await confirmDlg('Finalizar encomenda',
        'Confirmas a encomenda de $total?\n\nÉ uma simulação: nada é pago nem enviado.',
        confirm: 'Encomendar');
    if (!ok || !mounted) return;
    final numero = 1000 + now().millisecondsSinceEpoch % 9000;
    Carrinho.limpar();
    await showMessage('Encomenda n.º $numero registada ($total). Obrigado!');
    if (mounted) close();
  }

  void btnContinuarClick(TComponent sender) {
    close();
  }
}
''';

const _lojaDart = r'''
// Catálogo e carrinho do modelo "Loja", escritos em código (sem rede).
// Numa loja a sério, o catálogo vem de uma API e o carrinho é guardado no servidor.
import 'package:flutter/material.dart';

class Produto {
  const Produto({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.preco,
    required this.descricao,
    required this.icone,
    required this.cor,
  });

  final int id;
  final String nome;
  final String categoria;
  final double preco;
  final String descricao;

  /// Em vez de fotografias (que precisariam de ficheiros ou de rede): um ícone e uma cor.
  final IconData icone;
  final Color cor;
}

const catalogo = <Produto>[
  Produto(
    id: 1,
    nome: 'Café em grão (1 kg)',
    categoria: 'Café',
    preco: 18.90,
    descricao: 'Lote de arábica torrado em Lisboa, notas de chocolate e frutos secos.',
    icone: Icons.coffee,
    cor: Color(0xFFD7CCC8),
  ),
  Produto(
    id: 2,
    nome: 'Cafeteira italiana',
    categoria: 'Café',
    preco: 24.50,
    descricao: 'Em alumínio, para 6 chávenas. Funciona em todos os fogões exceto indução.',
    icone: Icons.coffee_maker_outlined,
    cor: Color(0xFFBCAAA4),
  ),
  Produto(
    id: 3,
    nome: 'Chávenas (conjunto de 4)',
    categoria: 'Café',
    preco: 15.00,
    descricao: 'Chávenas de porcelana com pires, feitas em Portugal.',
    icone: Icons.local_cafe_outlined,
    cor: Color(0xFFEFEBE9),
  ),
  Produto(
    id: 4,
    nome: 'Os Lusíadas (edição de bolso)',
    categoria: 'Livros',
    preco: 9.90,
    descricao: 'A epopeia de Camões, com notas e glossário.',
    icone: Icons.menu_book,
    cor: Color(0xFFBBDEFB),
  ),
  Produto(
    id: 5,
    nome: 'Caderno pontilhado',
    categoria: 'Livros',
    preco: 7.50,
    descricao: 'A5, 160 páginas de papel de 100 g, capa dura.',
    icone: Icons.auto_stories_outlined,
    cor: Color(0xFFC5CAE9),
  ),
  Produto(
    id: 6,
    nome: 'Candeeiro de mesa',
    categoria: 'Casa',
    preco: 39.00,
    descricao: 'Candeeiro LED com três intensidades e braço articulado.',
    icone: Icons.lightbulb_outline,
    cor: Color(0xFFFFF9C4),
  ),
  Produto(
    id: 7,
    nome: 'Manta de lã',
    categoria: 'Casa',
    preco: 49.00,
    descricao: 'Manta de lã da Serra da Estrela, 130 × 170 cm.',
    icone: Icons.bed_outlined,
    cor: Color(0xFFFFE0B2),
  ),
  Produto(
    id: 8,
    nome: 'Vaso de cerâmica',
    categoria: 'Casa',
    preco: 12.90,
    descricao: 'Vaso pintado à mão, 15 cm de altura.',
    icone: Icons.local_florist_outlined,
    cor: Color(0xFFC8E6C9),
  ),
  Produto(
    id: 9,
    nome: 'Auscultadores sem fios',
    categoria: 'Tecnologia',
    preco: 59.90,
    descricao: 'Bluetooth, 30 horas de bateria e cancelamento de ruído.',
    icone: Icons.headphones,
    cor: Color(0xFFE1BEE7),
  ),
  Produto(
    id: 10,
    nome: 'Teclado compacto',
    categoria: 'Tecnologia',
    preco: 34.90,
    descricao: 'Teclado sem fios com disposição portuguesa.',
    icone: Icons.keyboard_outlined,
    cor: Color(0xFFB2EBF2),
  ),
];

/// 12.5 → '12,50 €'.
String euros(double v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} €';

class Carrinho {
  Carrinho._();

  /// Produto → quantidade.
  static final Map<Produto, int> itens = {};

  static int get quantidade => itens.values.fold(0, (a, b) => a + b);

  static double get total => itens.entries.fold(0.0, (a, e) => a + e.key.preco * e.value);

  static void adicionar(Produto p, [int quantidade = 1]) => itens[p] = (itens[p] ?? 0) + quantidade;

  static void remover(Produto p) => itens.remove(p);

  static void limpar() => itens.clear();
}
''';

// =============================================================================
// 4. Painel de administração
// =============================================================================

List<({CompModel root, String code})> _painel() => [
  (
    root: _form(
      'FormPainel',
      'Painel de administração',
      1000,
      720,
      [
        _c(
          'TNavigationBar',
          'NavPainel',
          {'Align': 'alBottom', 'Width': 1000, 'Height': 80},
          kids: [
            for (final (n, cap, ic) in [
              ('NavResumo', 'Resumo', 'dashboard'),
              ('NavEncomendas', 'Encomendas', 'receipt_long'),
              ('NavClientes', 'Clientes', 'people'),
              ('NavDefinicoes', 'Definições', 'settings'),
            ])
              _c('TNavItem', n, {'Caption': cap, 'Icon': '${ic}_outlined', 'SelectedIcon': ic}),
          ],
          on: {'OnChange': 'navPainelChange'},
        ),
        _c('TFormHost', 'HostPainel', {'Align': 'alClient', 'Width': 1000, 'Height': 640}),
      ],
      on: {'OnCreate': 'formCreate', 'OnClose': 'formClose'},
    ),
    code: _unit('FormPainel', 'a "concha" do painel (barra de navegação e o ecrã escolhido).', [
      '../app/painel.dart',
      'form_resumo.dart',
      'form_encomendas.dart',
      'form_clientes.dart',
      'form_definicoes.dart',
    ], _formPainelCode),
  ),
  (
    root: _form(
      'FormResumo',
      'Resumo',
      1000,
      640,
      titleBar: false,
      [
        _scroll('ScrollResumo', 1000, 640, 1100, [
          _label('LabelTitulo', 'Resumo', size: 22, bold: true),
          _label('LabelData', '', color: 'clOnSurfaceVariant'),
          _c(
            'TGridPanel',
            'GridCartoes',
            {
              'Width': 968,
              'Height': 120,
              'ColumnsPhone': 2,
              'ColumnsTablet': 4,
              'ColumnsDesktop': 4,
              'Padding': 0,
              'Gap': 12,
            },
            kids: [
              for (final (n, cap, ic, cor) in [
                ('Vendas', 'Vendas de hoje', 'euro', 'clPrimaryContainer'),
                ('Encomendas', 'Encomendas (7 dias)', 'receipt_long', 'clSecondaryContainer'),
                ('Pendentes', 'Por enviar', 'pending_actions', 'clTertiaryContainer'),
                ('Clientes', 'Clientes', 'people', 'clSurfaceContainerHigh'),
              ])
                _c(
                  'TFlowPanel',
                  'Cartao$n',
                  {
                    'Width': 220,
                    'Height': 110,
                    'Padding': 16,
                    'Gap': 4,
                    'AlignItems': 'faStart',
                    'BorderRadius': 12,
                    'Color': cor,
                  },
                  kids: [
                    _c('TIcon', 'Icon$n', {'Width': 32, 'Height': 32, 'Icon': ic, 'IconSize': 28}),
                    _label('Label$n', '0', size: 24, bold: true, wrap: false),
                    _label('Label${n}Titulo', cap, size: 12, wrap: false),
                  ],
                ),
            ],
          ),
          _label('LabelGrafico', 'Vendas dos últimos 7 dias', size: 16, bold: true),
          _c('TFlowPanel', 'PainelGrafico', {
            'Width': 968,
            'Height': 220,
            'Padding': 12,
            'Gap': 6,
            'BorderRadius': 12,
            'BorderColor': 'clOutlineVariant',
          }),
          _label('LabelUltimas', 'Últimas encomendas', size: 16, bold: true),
          _c('TListView', 'ListaUltimas', {'Width': 968, 'Height': 300, 'ShowChevron': false}),
        ]),
      ],
      on: {'OnCreate': 'formCreate', 'OnShow': 'formShow'},
    ),
    code: _unit('FormResumo', 'os números do dia em cartões e o gráfico das vendas.', [
      '../app/painel.dart',
    ], _formResumoCode),
  ),
  (
    root: _form(
      'FormEncomendas',
      'Encomendas',
      1000,
      640,
      titleBar: false,
      [
        _scroll('ScrollEncomendas', 1000, 640, 1100, [
          _label('LabelTitulo', 'Encomendas', size: 22, bold: true),
          _row('LinhaFiltros', [
            _c(
              'TEdit',
              'EditPesquisa',
              {'Align': 'alClient', 'Width': 300, 'TextHint': 'Pesquisar por cliente ou n.º'},
              on: {'OnChange': 'filtroChange'},
            ),
            _c(
              'TComboBox',
              'ComboEstado',
              {
                'Width': 200,
                'Height': 48,
                'Items': ['Todos os estados', 'Pendente', 'Enviada', 'Entregue'],
                'ItemIndex': 0,
              },
              on: {'OnChange': 'filtroChange'},
            ),
          ]),
          _c(
            'TStringGrid',
            'GridEncomendas',
            {
              'Width': 968,
              'Height': 360,
              'ColCount': 5,
              'RowCount': 1,
              'FixedCols': 0,
              'FixedRows': 1,
              'DefaultColWidth': 160,
              'DefaultRowHeight': 32,
              'Rows': ['N.º;Cliente;Data;Estado;Total'],
            },
            on: {'OnSelectCell': 'gridEncomendasSelectCell'},
          ),
          _label('LabelSelecao', 'Toca numa encomenda para mudar o estado.', color: 'clOnSurfaceVariant'),
          _row('LinhaAcoes', wrap: true, [
            _c(
              'TButton',
              'BtnEnviada',
              {
                'Caption': 'Marcar como enviada',
                'Icon': 'local_shipping_outlined',
                'Style': 'bsOutlined',
                'AutoSize': true,
                'Height': 40,
              },
              on: {'OnClick': 'btnEstadoClick'},
            ),
            _c(
              'TButton',
              'BtnEntregue',
              {
                'Caption': 'Marcar como entregue',
                'Icon': 'done_all',
                'Style': 'bsOutlined',
                'AutoSize': true,
                'Height': 40,
              },
              on: {'OnClick': 'btnEstadoClick'},
            ),
          ]),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormEncomendas', 'a tabela das encomendas, com filtros.', ['../app/painel.dart'], _formEncomendasCode),
  ),
  (
    root: _form(
      'FormClientes',
      'Clientes',
      1000,
      640,
      titleBar: false,
      [
        _scroll('ScrollClientes', 1000, 640, 900, [
          _label('LabelTitulo', 'Clientes', size: 22, bold: true),
          _c(
            'TEdit',
            'EditPesquisa',
            {'Width': 300, 'TextHint': 'Pesquisar por nome, email ou cidade'},
            on: {'OnChange': 'editPesquisaChange'},
          ),
          _c(
            'TListView',
            'ListaClientes',
            {'Width': 868, 'Height': 400, 'EmptyText': 'Nenhum cliente encontrado.'},
            on: {'OnItemClick': 'listaClientesItemClick'},
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormClientes', 'a lista de clientes.', ['../app/painel.dart'], _formClientesCode),
  ),
  (
    root: _form(
      'FormDefinicoes',
      'Definições',
      1000,
      640,
      titleBar: false,
      [
        _scroll('ScrollDefinicoes', 1000, 640, 640, [
          _label('LabelTitulo', 'Definições', size: 22, bold: true),
          _label('LabelLoja', 'Nome da loja', bold: true),
          _c('TEdit', 'EditLoja', {'Width': 300}),
          _label('LabelEmail', 'Email para os avisos', bold: true),
          _c('TEdit', 'EditEmail', {'Width': 300, 'KeyboardType': 'ktEmail'}),
          _label('LabelMoeda', 'Moeda', bold: true),
          _c('TComboBox', 'ComboMoeda', {
            'Width': 300,
            'Height': 48,
            'Items': ['Euro (€)', 'Dólar (\$)', 'Libra (£)'],
            'ItemIndex': 0,
          }),
          _c('TSwitch', 'SwAvisos', {'Width': 300, 'Height': 32, 'Caption': 'Avisar quando chega uma encomenda'}),
          _c(
            'TSwitch',
            'SwEscuro',
            {'Width': 300, 'Height': 32, 'Caption': 'Modo escuro'},
            on: {'OnClick': 'swEscuroClick'},
          ),
          _label('LabelLetra', 'Tamanho da letra', bold: true),
          _c(
            'TSegmentedButton',
            'SegLetra',
            {
              'Width': 300,
              'Height': 40,
              'Items': ['Normal', 'Grande', 'Muito grande'],
              'ItemIndex': 0,
              'ShowSelectedIcon': false,
            },
            on: {'OnChange': 'segLetraChange'},
          ),
          _c(
            'TButton',
            'BtnGravar',
            {'Caption': 'Guardar', 'Icon': 'save', 'Style': 'bsFilled', 'Width': 300, 'Height': 44},
            on: {'OnClick': 'btnGravarClick'},
          ),
        ]),
      ],
      on: {'OnCreate': 'formCreate'},
    ),
    code: _unit('FormDefinicoes', 'as definições da loja e da aplicação.', ['../app/painel.dart'], _formDefinicoesCode),
  ),
];

const _formPainelCode = r'''
class TFormPainel extends TFormPainelBase {
  // Um formulário de cada destino, criado uma vez: o TFormHost guarda-os vivos
  // (ao voltar a um destino, está como o deixaste).
  final resumo = TFormResumo();
  final encomendas = TFormEncomendas();
  final clientes = TFormClientes();
  final definicoes = TFormDefinicoes();

  void formCreate(TComponent sender) {
    hostPainel.form = resumo;
    Painel.alteracoes.addListener(_atualizar);
    _atualizar();
  }

  void formClose(TComponent sender) {
    Painel.alteracoes.removeListener(_atualizar);
  }

  /// O número de encomendas por enviar aparece no destino Encomendas.
  void _atualizar() {
    final n = Painel.pendentes;
    navEncomendas.badge = n == 0 ? '' : '$n';
    caption = 'Painel · ${Painel.nomeLoja}';
  }

  void navPainelChange(TComponent sender) {
    hostPainel.form = switch (navPainel.itemIndex) {
      0 => resumo,
      1 => encomendas,
      2 => clientes,
      _ => definicoes,
    };
  }
}
''';

const _formResumoCode = r'''
class TFormResumo extends TFormResumoBase {
  void formCreate(TComponent sender) {
    _mostrar();
  }

  /// Ao voltar a este destino, os números são refeitos.
  void formShow(TComponent sender) {
    _mostrar();
  }

  void _mostrar() {
    final hoje = Painel.dia(0);
    labelData.caption = 'Hoje, ${dataCurta(hoje)}';
    labelVendas.caption = euros(Painel.vendasDoDia(hoje));
    labelEncomendas.caption = '${Painel.encomendasDesde(Painel.dia(6)).length}';
    labelPendentes.caption = '${Painel.pendentes}';
    labelClientes.caption = '${clientesDeExemplo.length}';
    _grafico();
    listaUltimas.items = [
      for (final e in Painel.encomendas.take(5))
        TListItem(
          title: '#${e.numero} · ${e.cliente}',
          subtitle: '${dataCurta(e.data)} · ${e.estado}',
          icon: Painel.iconeDoEstado(e.estado),
          trailing: euros(e.total),
        ),
    ];
  }

  /// Um gráfico de barras simples: uma linha por dia, feita de componentes.
  void _grafico() {
    for (final c in List.of(painelGrafico.components)) {
      painelGrafico.remove(c);
    }
    final dias = [for (var i = 6; i >= 0; i--) Painel.dia(i)];
    final valores = [for (final d in dias) Painel.vendasDoDia(d)];
    final maximo = valores.fold(1.0, (a, b) => a > b ? a : b);
    for (var i = 0; i < dias.length; i++) {
      final linha = TFlowPanel()
        ..direction = TFlowDirection.fdRow
        ..padding = 0
        ..gap = 8;
      linha.add(TLabel()
        ..caption = dataCurta(dias[i])
        ..autoSize = false
        ..width = 52
        ..height = 20);
      linha.add(TProgressBar()
        ..align = TAlign.alClient
        ..height = 14
        ..max = maximo
        ..position = valores[i]);
      linha.add(TLabel()
        ..caption = euros(valores[i])
        ..alignment = TAlignment.taRightJustify
        ..autoSize = false
        ..width = 90
        ..height = 20);
      painelGrafico.add(linha);
    }
  }
}
''';

const _formEncomendasCode = r'''
class TFormEncomendas extends TFormEncomendasBase {
  /// As encomendas que estão na tabela (pela ordem das linhas).
  List<Encomenda> _lista = [];

  void formCreate(TComponent sender) {
    _mostrar();
  }

  void filtroChange(TComponent sender) {
    _mostrar();
  }

  void _mostrar() {
    final q = editPesquisa.text.trim().toLowerCase();
    final estado = comboEstado.itemIndex <= 0 ? '' : comboEstado.text;
    _lista = [
      for (final e in Painel.encomendas)
        if ((estado.isEmpty || e.estado == estado) &&
            (q.isEmpty || e.cliente.toLowerCase().contains(q) || '${e.numero}'.contains(q)))
          e,
    ];
    gridEncomendas.rows.assign([
      'N.º;Cliente;Data;Estado;Total',
      for (final e in _lista) '${e.numero};${e.cliente};${dataCurta(e.data)};${e.estado};${euros(e.total)}',
    ]);
    gridEncomendas.rowCount = _lista.length + 1;
    gridEncomendas.row = 1;
    _mostrarSelecao();
  }

  Encomenda? get _selecionada {
    final i = gridEncomendas.row - 1;
    return i >= 0 && i < _lista.length ? _lista[i] : null;
  }

  void _mostrarSelecao() {
    final e = _selecionada;
    labelSelecao.caption = e == null
        ? 'Nenhuma encomenda com estes filtros.'
        : 'Escolhida: #${e.numero} de ${e.cliente} (${e.estado}, ${euros(e.total)}).';
    btnEnviada.enabled = e != null && e.estado == 'Pendente';
    btnEntregue.enabled = e != null && e.estado != 'Entregue';
  }

  void gridEncomendasSelectCell(TComponent sender) {
    _mostrarSelecao();
  }

  /// Os dois botões usam o mesmo procedimento: o sender diz qual foi.
  void btnEstadoClick(TComponent sender) {
    final e = _selecionada;
    if (e == null) return;
    final linha = gridEncomendas.row;
    e.estado = identical(sender, btnEnviada) ? 'Enviada' : 'Entregue';
    Painel.avisar();
    _mostrar();
    if (linha < gridEncomendas.rowCount) gridEncomendas.row = linha;
    _mostrarSelecao();
    showSnackBar('Encomenda #${e.numero}: ${e.estado.toLowerCase()}.');
  }
}
''';

const _formClientesCode = r'''
class TFormClientes extends TFormClientesBase {
  void formCreate(TComponent sender) {
    _mostrar();
  }

  void editPesquisaChange(TComponent sender) {
    _mostrar();
  }

  void _mostrar() {
    final q = editPesquisa.text.trim().toLowerCase();
    listaClientes.items = [
      for (final c in clientesDeExemplo)
        if (q.isEmpty ||
            c.nome.toLowerCase().contains(q) ||
            c.email.toLowerCase().contains(q) ||
            c.cidade.toLowerCase().contains(q))
          TListItem(
            title: c.nome,
            subtitle: '${c.email} · ${c.cidade}',
            icon: Icons.person_outline,
            trailing: '${Painel.encomendasDe(c.nome).length} enc.',
            data: c,
          ),
    ];
  }

  Future<void> listaClientesItemClick(TComponent sender) async {
    final c = listaClientes.selectedItem?.data as Cliente?;
    if (c == null) return;
    final lista = Painel.encomendasDe(c.nome);
    final gasto = lista.fold(0.0, (a, e) => a + e.total);
    await showMessage('${c.nome}\n${c.email}\n${c.cidade}, cliente desde ${c.desde}\n\n'
        '${lista.length} encomenda(s), ${euros(gasto)} no total.');
  }
}
''';

const _formDefinicoesCode = r'''
class TFormDefinicoes extends TFormDefinicoesBase {
  void formCreate(TComponent sender) {
    editLoja.text = Painel.nomeLoja;
    editEmail.text = Painel.emailAvisos;
    comboMoeda.itemIndex = Painel.moeda;
    swAvisos.checked = Painel.avisos;
    swEscuro.checked = Application.themeMode == TThemeMode.tmDark;
  }

  /// O modo escuro e o tamanho da letra mudam logo a aplicação inteira.
  void swEscuroClick(TComponent sender) {
    Application.themeMode = swEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
  }

  void segLetraChange(TComponent sender) {
    Application.textScale = const [1.0, 1.15, 1.3][segLetra.itemIndex.clamp(0, 2)];
  }

  void btnGravarClick(TComponent sender) {
    editLoja.errorText = '';
    editEmail.errorText = '';
    final loja = editLoja.text.trim();
    final email = editEmail.text.trim();
    if (loja.isEmpty) {
      editLoja.errorText = 'Escreve o nome da loja.';
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      editEmail.errorText = 'O email não parece válido.';
      return;
    }
    Painel.nomeLoja = loja;
    Painel.emailAvisos = email;
    Painel.moeda = comboMoeda.itemIndex;
    Painel.avisos = swAvisos.checked;
    Painel.avisar();
    showSnackBar('Definições guardadas.');
  }
}
''';

const _painelDart = r'''
// Dados do modelo "Painel de administração", escritos em código (sem rede).
// Numa app a sério, vêm do servidor da loja; os formulários só usam a classe Painel.
import 'package:flutter/material.dart';

class Encomenda {
  Encomenda({required this.numero, required this.cliente, required this.data, required this.total, required this.estado});

  final int numero;
  final String cliente;
  final DateTime data;
  final double total;

  /// 'Pendente', 'Enviada' ou 'Entregue'.
  String estado;
}

class Cliente {
  const Cliente({required this.nome, required this.email, required this.cidade, required this.desde});

  final String nome;
  final String email;
  final String cidade;
  final int desde;
}

const clientesDeExemplo = <Cliente>[
  Cliente(nome: 'Ana Ribeiro', email: 'ana.ribeiro@exemplo.pt', cidade: 'Lisboa', desde: 2019),
  Cliente(nome: 'Bruno Costa', email: 'bruno.costa@exemplo.pt', cidade: 'Porto', desde: 2021),
  Cliente(nome: 'Carla Mendes', email: 'carla@exemplo.pt', cidade: 'Coimbra', desde: 2020),
  Cliente(nome: 'Diogo Santos', email: 'diogo@exemplo.pt', cidade: 'Braga', desde: 2023),
  Cliente(nome: 'Eva Martins', email: 'eva.martins@exemplo.pt', cidade: 'Faro', desde: 2022),
  Cliente(nome: 'Filipe Lopes', email: 'filipe.lopes@exemplo.pt', cidade: 'Aveiro', desde: 2024),
  Cliente(nome: 'Inês Carvalho', email: 'ines@exemplo.pt', cidade: 'Lisboa', desde: 2018),
  Cliente(nome: 'João Pereira', email: 'joao.pereira@exemplo.pt', cidade: 'Évora', desde: 2025),
];

/// 12.5 → '12,50 €'.
String euros(double v) => '${v.toStringAsFixed(2).replaceAll('.', ',')} €';

/// 4 de dezembro → '04/12'.
String dataCurta(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

class Painel {
  Painel._();

  static const estados = ['Pendente', 'Enviada', 'Entregue'];

  /// Definições (Definições ▸ Guardar).
  static String nomeLoja = 'Loja Exemplo';
  static String emailAvisos = 'avisos@exemplo.pt';
  static int moeda = 0;
  static bool avisos = true;

  /// Muda quando os dados mudam: quem mostra números (a barra, o resumo) ouve-o.
  static final alteracoes = ValueNotifier<int>(0);
  static void avisar() => alteracoes.value++;

  /// O dia de hoje menos [dias] (à meia-noite).
  static DateTime dia(int dias) {
    final h = DateTime.now();
    return DateTime(h.year, h.month, h.day).subtract(Duration(days: dias));
  }

  /// As encomendas, da mais recente para a mais antiga (datas a contar de hoje).
  static final List<Encomenda> encomendas = [
    Encomenda(numero: 1058, cliente: 'Ana Ribeiro', data: dia(0), total: 54.90, estado: 'Pendente'),
    Encomenda(numero: 1057, cliente: 'Filipe Lopes', data: dia(0), total: 18.90, estado: 'Pendente'),
    Encomenda(numero: 1056, cliente: 'Carla Mendes', data: dia(1), total: 112.40, estado: 'Pendente'),
    Encomenda(numero: 1055, cliente: 'Bruno Costa', data: dia(1), total: 39.00, estado: 'Enviada'),
    Encomenda(numero: 1054, cliente: 'Eva Martins', data: dia(2), total: 74.80, estado: 'Enviada'),
    Encomenda(numero: 1053, cliente: 'Inês Carvalho', data: dia(2), total: 9.90, estado: 'Entregue'),
    Encomenda(numero: 1052, cliente: 'João Pereira', data: dia(3), total: 59.90, estado: 'Entregue'),
    Encomenda(numero: 1051, cliente: 'Diogo Santos', data: dia(4), total: 24.50, estado: 'Entregue'),
    Encomenda(numero: 1050, cliente: 'Ana Ribeiro', data: dia(4), total: 88.00, estado: 'Entregue'),
    Encomenda(numero: 1049, cliente: 'Carla Mendes', data: dia(5), total: 15.00, estado: 'Entregue'),
    Encomenda(numero: 1048, cliente: 'Bruno Costa', data: dia(6), total: 46.30, estado: 'Entregue'),
    Encomenda(numero: 1047, cliente: 'Eva Martins', data: dia(6), total: 129.00, estado: 'Entregue'),
    Encomenda(numero: 1046, cliente: 'Inês Carvalho', data: dia(8), total: 34.90, estado: 'Entregue'),
  ];

  static int get pendentes => encomendas.where((e) => e.estado == 'Pendente').length;

  static double vendasDoDia(DateTime d) =>
      encomendas.where((e) => DateUtils.isSameDay(e.data, d)).fold(0.0, (a, e) => a + e.total);

  static List<Encomenda> encomendasDesde(DateTime d) => [
        for (final e in encomendas)
          if (!e.data.isBefore(d)) e,
      ];

  static List<Encomenda> encomendasDe(String cliente) => [
        for (final e in encomendas)
          if (e.cliente == cliente) e,
      ];

  static IconData iconeDoEstado(String estado) => switch (estado) {
        'Pendente' => Icons.pending_actions,
        'Enviada' => Icons.local_shipping_outlined,
        _ => Icons.done_all,
      };
}
''';
