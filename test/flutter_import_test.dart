// Conversor de ecrãs Flutter → formulários DartRAD.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart' show hostSlotProblems;
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/route_map.dart';
import 'package:flutter_test/flutter_test.dart';

const _login = r'''
import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.churchName});
  final String churchName;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  bool _remember = true;
  int _attempts = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email.text = 'a@b.c';
  }

  void _login() {
    setState(() {
      _attempts++;
      _error = _email.text.contains('@') ? null : 'Email inválido';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Área de líderes')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Bem-vindo à ${widget.churchName}', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            SwitchListTile(title: const Text('Lembrar'), value: _remember, onChanged: (v) => setState(() => _remember = v)),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: _login, icon: const Icon(Icons.login), label: const Text('Entrar')),
            SizedBox(height: 200, child: ListView.builder(itemCount: 3, itemBuilder: (c, i) => Text('$i'))),
          ],
        ),
      ),
    );
  }
}

class Footer extends StatelessWidget {
  const Footer({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(8),
        child: Row(children: [Icon(Icons.church), Expanded(child: Text('Igreja'))]),
      );
}
''';

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('mapeia os widgets conhecidos e guarda o resto num TWidgetHost', () {
    final r = importFlutterSource(_login, sourceImport: '../screens/login.dart');
    expect(r.screens.map((s) => s.form.name), ['FormLogin', 'FormFooter']);
    final login = r.screens.first;
    final f = login.form;
    expect(f.prop('Caption'), 'Área de líderes');
    expect(f.prop('TitleBar'), true);
    final scroll = f.children.single;
    expect(scroll.type, 'TScrollBox');
    expect(scroll.prop('Padding'), 16);
    // (o `if (_error != null) Text` fica encostado ao interruptor, sem espaçador entre eles:
    // os SizedBox ficam como filhos e o Gap é 0, como no Flutter)
    expect(scroll.prop('Gap'), 0);
    final kids = [
      for (final c in scroll.children)
        if (!c.name.startsWith('Spacer')) c,
    ];
    expect(
      [for (final c in kids) c.type],
      ['TLabel', 'TIcon', 'TEdit', 'TListTile', 'TLabel', 'TButton', 'TItemList'],
    );
    expect(kids[1].prop('Icon'), 'lock_outline');
    expect(kids[2].prop('LabelText'), 'Email');
    expect(kids[2].prop('FlutterMetrics'), isTrue);
    expect(kids[3].prop('Control'), 'tcSwitch');
    expect(kids[5].prop('Icon'), 'login');
    expect(kids[5].prop('Style'), 'bsFilled');
    expect(kids[6].prop('Height'), 200);
    expect(login.converted, greaterThan(8));
    expect(login.hosted, 0, reason: 'o ListView.builder virou um TScrollBox com uma Lista');

    final code = login.code;
    expect(code, contains("import '../screens/login.dart';"));
    expect(code, contains('late String churchName;'), reason: 'parâmetro do widget');
    expect(code, contains("labelChurchName.caption = 'Bem-vindo à \$churchName';"), reason: 'nome pelo conteúdo');
    expect(code, contains('editEmail.text = \'a@b.c\';'), reason: 'o controller passou a ser o TEdit');
    expect(code, contains('_updateTexts();'));
    expect(
      RegExp(r'^(?!\s*//).*setState', multiLine: true).hasMatch(code),
      isFalse,
      reason: 'sem setState fora dos comentários',
    );
    expect(
      code,
      contains('labelError.visible = _error != null;\n    if (_error != null) {\n      labelError.caption = _error!;'),
    );
    // (o ListView.builder é um TItemList com o itemCount escrito, e já não a Lista de cartões em
    // código: m4-importador-1-1-15)
    expect(f.descendants.firstWhere((c) => c.type == 'TItemList').prop('ItemCount'), 3, reason: 'sem nome: 3');
    expect(code, contains('void btnEntrarClick(TComponent sender) {\n    _login();'));

    final footer = r.screens.last.form.children.single;
    expect(footer.type, 'TFlowPanel');
    expect(footer.prop('Padding'), 8);
    expect(footer.prop('Direction'), 'fdRow');
    expect(footer.children.last.prop('Align'), 'alClient', reason: 'Expanded');
    expect(r.report('login.dart'), contains('% convertido'));
  });

  group('um widget chamado sem argumentos põe-se no lugar só sem membros da classe (PORTÃO 8b1321a, causa C)', () {
    // (a forma do HomeButton do compass_app, que o 181c4f1 traz de outro ficheiro: `if (blur)` ficava
    // `x.visible = blur;` no ecrã, com o blur indefinido)
    ImportedScreen ecra(String membros, String corpo) => importFlutterSource("""
import 'package:flutter/material.dart';

class HomeButton extends StatelessWidget {
  const HomeButton({super.key, this.blur = false, this.onTap});

  final bool blur;
  final VoidCallback? onTap;
$membros
  @override
  Widget build(BuildContext context) => $corpo;
}

class CabecalhoScreen extends StatelessWidget {
  const CabecalhoScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: Column(children: [const HomeButton(), const Text('Fim')]));
}
""").screens.singleWhere((x) => x.className == 'CabecalhoScreen');

    String foraDoCartao(ImportedScreen s) => s.code.substring(s.code.indexOf('void _updateTexts()'));

    test('um campo usado no build: fica o cartão, com o valor da chamada', () {
      final s = ecra('', "Column(children: [if (blur) const SizedBox(height: 40.0), const Text('Início')])");
      expect(s.code, contains('_cardHomeButton({bool blur = false'));
      expect(foraDoCartao(s), contains('_cardHomeButton()'));
      expect(foraDoCartao(s), isNot(contains('blur')));
    });

    test('um static, um getter, um método e this.x() também não se põem no lugar', () {
      for (final (membros, corpo) in [
        ('  static const k = 40.0;', "SizedBox(height: k, child: const Text('Início'))"),
        ('  bool get compacto => true;', "Column(children: [if (compacto) const Text('C'), const Text('Início')])"),
        ("  String titulo() => 'Início';", 'Text(titulo())'),
        ('', "TextButton(onPressed: () => this.onTap?.call(), child: const Text('Início'))"),
      ]) {
        final s = ecra(membros, corpo);
        expect(s.form.descendants.where((c) => c.props['Caption'] == 'Início' && c.name.startsWith('Label')),
            isEmpty, reason: '$membros / $corpo: não ficou no lugar');
      }
    });

    test('sem membros usados continua no lugar; um argumento com o nome de um campo não conta', () {
      for (final corpo in [
        "Column(children: [const Text('Início')])",
        "Tooltip(message: 'x', child: Text('Início', semanticsLabel: 'blur'))",
      ]) {
        final s = ecra('', corpo);
        expect(s.form.descendants.where((c) => c.props['Caption'] == 'Início'), isNotEmpty, reason: corpo);
        expect(s.code, isNot(contains('_cardHomeButton')), reason: corpo);
      }
    });
  });

  test('importar para um projeto escreve o rotas.json do go_router (m7-importador-100-7, critério 1)', () async {
    final root = await Directory.systemTemp.createTemp('dartrad_rotas');
    addTearDown(() => root.delete(recursive: true));
    final tmp = Directory('${root.path}/projeto')..createSync();
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: app_r\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final app = File('${(Directory('${root.path}/fora')..createSync()).path}/app.dart')
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Início'));
}

final router = GoRouter(routes: [
  GoRoute(path: '/', name: 'inicio', builder: (context, state) => const HomeScreen()),
  GoRoute(path: '/outro', builder: (context, state) => const OutroScreen()),
]);
""");
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    final report = await importScreensIntoProject(io, proj, forms, [app.path]);
    final mapa = File('${tmp.path}/$routesFile');
    expect(mapa.existsSync(), isTrue);
    final rotas = decodeRouteMap(mapa.readAsStringSync());
    final home = proj.forms.last;
    expect([for (final r in rotas) (r.path, r.form, r.name)], [('/', home, 'inicio')]);
    expect(report, contains('/outro'), reason: 'a rota de um ecrã que não foi importado vai para o aviso');
    // (no modo adotado o main não é tocado: a gravação não liga o mapa, e o relatório di-lo)
    expect(File('${tmp.path}/$routesUnitFile').existsSync(), isFalse);
    expect(report, contains('Modo adotado'));
    // um rotas.json que já existe não se pisa: o mapa novo fica ao lado, para comparar
    const proprio = '{"format":"dartrad-routes/1","routes":[]}\n';
    mapa.writeAsStringSync(proprio);
    final again = await importScreensIntoProject(io, proj, forms, [app.path]);
    expect(mapa.readAsStringSync(), proprio);
    expect(File('${tmp.path}/reimportacao/$routesFile').existsSync(), isTrue);
    expect(again, contains('reimportacao/$routesFile'));
  });

  test('num projeto do DartRAD (não adotado) a gravação liga o mapa importado ao main', () async {
    final root = await Directory.systemTemp.createTemp('dartrad_rotasmain');
    addTearDown(() => root.delete(recursive: true));
    final tmp = Directory('${root.path}/projeto')..createSync();
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: app_m\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final app = File('${(Directory('${root.path}/fora')..createSync()).path}/app.dart')
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Perfil'));
}

final router = GoRouter(routes: [GoRoute(path: '/perfil/:id', builder: (context, state) => const PerfilScreen())]);
""");
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    proj.adopted = false;
    await importScreensIntoProject(io, proj, forms, [app.path]);
    final unit = File('${tmp.path}/$routesUnitFile');
    expect(unit.existsSync(), isTrue, reason: 'a gravação gera a unidade das rotas a partir do rotas.json');
    expect(unit.readAsStringSync(), contains('/perfil/:id'));
  });

  test('importar um ficheiro sem rotas não escreve o rotas.json', () async {
    final root = await Directory.systemTemp.createTemp('dartrad_semrotas');
    addTearDown(() => root.delete(recursive: true));
    final tmp = Directory('${root.path}/projeto')..createSync();
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: app_s\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final outside = File('${(Directory('${root.path}/fora')..createSync()).path}/login.dart')
      ..writeAsStringSync(_login);
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    await importScreensIntoProject(io, proj, forms, [outside.path]);
    expect(File('${tmp.path}/$routesFile').existsSync(), isFalse);
  });

  test('importar para um projeto: formulários gravados, ficheiro copiado e relatório', () async {
    // O projeto e o ficheiro "de fora" ficam cada um na sua subpasta de uma pasta temporária
    // própria: o resolveTypes analisa a pasta inteira do ficheiro de origem, e na raiz de %TEMP%
    // (centenas de itens) isso passava dos 30 s do teste.
    final root = await Directory.systemTemp.createTemp('dartrad_import');
    addTearDown(() => root.delete(recursive: true));
    final tmp = Directory('${root.path}/projeto')..createSync();
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: app_x\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final outside = File('${(Directory('${root.path}/fora')..createSync()).path}/login_de_fora.dart')
      ..writeAsStringSync(_login);
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    final report = await importScreensIntoProject(io, proj, forms, [outside.path]);
    expect(proj.forms, ['Form1', 'FormLogin', 'FormFooter']);
    expect(proj.mainForm, isNot('Form1'), reason: 'o Form1 vazio deixa de ser o que abre');
    expect(File('${tmp.path}/lib/forms/form_login.rform').existsSync(), isTrue);
    expect(
      File('${tmp.path}/lib/importado/${outside.uri.pathSegments.last}').existsSync(),
      isTrue,
      reason: 'fora de lib/: copiado para lib/importado',
    );
    expect(File('${tmp.path}/lib/forms/form_login.dart').readAsStringSync(), contains("import '../importado/"));
    expect(report, contains('FormLogin'));
    expect(tmp.listSync().whereType<File>().any((f) => f.path.contains('importacao_')), isTrue);
    final again = await io.openProject(proj.file);
    expect(again.$1.forms, contains('FormLogin'));
  });

  test('ecrãs reais: locais do build, embrulhos, contentores da app, widgets locais e privados', () {
    const src = r"""
import 'package:flutter/material.dart';
import '../../core/widgets/layout.dart';

const _kGap = 12.0;

class ChurchScreen extends StatelessWidget {
  const ChurchScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final name = 'Tenda';
    String? link;
    if (name.isNotEmpty) {
      link = 'https://maps.example/$name';
    }
    String label(String s) => '[$s]';
    return SafeArea(
      child: CenteredListView(
        children: [
          Tooltip(message: 'Nome', child: Text(label(name))),
          if (link != null) TextButton(onPressed: () => print(link), child: const Text('Como chegar')),
          const _Footer(),
          ChangeNotifierProvider(create: (_) => 1, child: const Text('estado')),
          SizedBox(height: _kGap),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();
  @override
  Widget build(BuildContext context) => const Text('Rodapé');
}
""";
    final r = importFlutterSource(src, sourceImport: '../features/church/church_screen.dart');
    expect(r.screens.map((s) => s.form.name), ['FormChurch'], reason: 'o _Footer privado não é um ecrã');
    final s = r.screens.single;
    final scroll = s.form.children.single;
    expect(
      scroll.type,
      'TScrollBox',
      reason: 'CenteredListView(children:) virou contentor (o SafeArea foi atravessado)',
    );
    final kids = scroll.children;
    expect(kids.first.type, 'TLabel');
    expect(kids.first.prop('Hint'), 'Nome', reason: 'Tooltip → Hint');
    expect(kids[1].type, 'TButton');
    expect(kids[2].prop('Caption'), 'Rodapé', reason: 'o _Footer foi posto no lugar');
    expect(kids[3].type, 'TWidgetHost', reason: 'um Provider não se atravessa');
    final code = s.code;
    expect(code, contains('late String nameValue; // era uma variável do build()'), reason: 'tipo deduzido');
    expect(code, contains('String? link; // era uma variável do build()'));
    expect(code, contains("String label(String s) => '[\$s]';"), reason: 'função local → método');
    expect(code, contains('void _prepareBuild() {'));
    expect(code, contains("nameValue = 'Tenda';"));
    expect(code, contains('if (nameValue.isNotEmpty) {'));
    expect(code.indexOf('_prepareBuild();'), lessThan(code.indexOf('labelLabel.caption = label(nameValue);')));
    expect(
      code,
      contains("import '../core/widgets/layout.dart';"),
      reason: 'import relativo reescrito a partir de lib/forms',
    );
    expect(code, isNot(contains('class _Footer')), reason: 'o _Footer foi posto no lugar: a classe sai');
    expect(code, isNot(contains('const _kGap = 12.0;')), reason: 'o SizedBox virou espaço: _kGap ficou sem uso');
    expect(s.todos.any((t) => t.contains('já não usa') && t.contains('`_kGap`')), isTrue);
    expect(s.todos.any((t) => t.contains('CenteredListView')), isTrue);
  });

  test('0.5: teclado, OnSubmit, memo que cresce, ErrorText, barra indeterminada, ExpansionTile, SnackBar e pop', () {
    const src = r"""
import 'package:flutter/material.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  bool _busy = false;

  void _search(String q) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('A procurar $q')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          TextField(
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', errorText: 'Obrigatório'),
            onSubmitted: (v) => _search(v),
          ),
          TextField(keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          const TextField(maxLines: 6, minLines: 2),
          const LinearProgressIndicator(),
          const LinearProgressIndicator(value: 0.4),
          ExpansionTile(
            title: const Text('Mais opções'),
            leading: const Icon(Icons.tune),
            children: [const Text('Dentro')],
          ),
          const SelectableText('{"chave": 1}'),
          TextButton(onPressed: () => Navigator.pop(context, 'ok'), child: const Text('Voltar')),
        ],
      ),
    );
  }
}
""";
    final r = importFlutterSource(src, sourceImport: '../search.dart');
    final s = r.screens.single;
    final kids = s.form.children.single.children;
    expect(
      [for (final c in kids) c.type],
      ['TEdit', 'TEdit', 'TMemo', 'TProgressBar', 'TProgressBar', 'TExpander', 'TLabel', 'TButton'],
    );
    expect(kids[0].prop('KeyboardType'), 'ktEmail');
    expect(kids[0].prop('ErrorText'), 'Obrigatório');
    expect(kids[0].events['OnSubmit'], isNotNull);
    expect(kids[1].prop('KeyboardType'), 'ktDecimal');
    expect(kids[2].prop('AutoSize'), true);
    expect(kids[2].prop('MaxLines'), 6);
    expect(kids[2].prop('MinLines'), 2);
    expect(kids[3].prop('Style'), 'pbMarquee');
    expect(kids[4].prop('Position'), 40);
    expect(kids[5].prop('Caption'), 'Mais opções');
    expect(kids[5].prop('Icon'), 'tune');
    expect(kids[5].prop('Expanded'), false);
    expect(kids[5].children.single.type, 'TLabel');
    expect(kids[6].prop('Selectable'), true);
    expect(s.code, contains("showSnackBar('A procurar \$q')"));
    expect(s.code, isNot(contains('ScaffoldMessenger')));
    expect(s.code, contains("close('ok')"));
  });

  test('relatório da Tenda: senha, validate, controllers, if (mounted), botões desativados, navegação', () {
    const src = r"""
import 'package:flutter/material.dart';

class LeaderLoginScreen extends StatefulWidget {
  const LeaderLoginScreen({super.key});
  @override
  State<LeaderLoginScreen> createState() => _LeaderLoginScreenState();
}

class _LeaderLoginScreenState extends State<LeaderLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pw = TextEditingController();
  bool _hide = true;
  bool _busy = false;

  Future<void> _enter() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _busy = true;
    await Future<void>.delayed(Duration.zero);
    if (mounted) setState(() => _busy = false);
    _pw.clear();
    context.push('/leader/studies');
  }

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          TextFormField(
            controller: _pw,
            obscureText: _hide,
            decoration: InputDecoration(
              labelText: 'Senha',
              suffixIcon: IconButton(icon: const Icon(Icons.visibility), onPressed: () => setState(() => _hide = !_hide)),
            ),
            validator: (v) => (v ?? '').length < 6 ? 'Mínimo 6 caracteres' : null,
          ),
          FilledButton(onPressed: _busy ? null : _enter, child: const Text('Entrar')),
        ],
      ),
    );
  }
}
""";
    final s = importFlutterSource(src, sourceImport: '../login.dart').screens.single;
    final kids = s.form.children.single.children;
    expect(kids[0].prop('Password'), true, reason: 'obscureText com variável também esconde');
    final code = s.code;
    // O olho que troca o _hide é o PasswordToggle do TEdit: o Password fica ligado e o campo
    // mostra e esconde sozinho (sem o `password = _hide` no _updateTexts).
    expect(kids[0].prop('PasswordToggle'), true);
    expect(code, isNot(contains('editSenha.password = _hide;')));
    expect(code, contains('bool _validate() {'));
    expect(
      code,
      contains(
        'final editSenhaErro = ((v) => (v ?? \'\').length < 6 ? \'Mínimo 6 caracteres\' : null)(editSenha.text);',
      ),
    );
    expect(code, contains('if (!(_validate())) return;'));
    expect(code, contains('editSenha.clear();'));
    expect(code, isNot(contains('_pw.dispose()')));
    expect(code, isNot(contains('editSenha.dispose()')));
    expect(code, contains('if (mounted) { _busy = false; _updateTexts(); }'));
    expect(code, contains('btnEntrar.enabled = !(_busy);'));
    expect(code, contains('void btnEntrarClick(TComponent sender) {\n    _enter();'));
    expect(s.todos.any((t) => t.contains('olho')), isFalse, reason: 'o olho é o PasswordToggle');
    // (m4-importador-1-2-32: a nota leva só o nome da chamada)
    expect(s.todos.any((t) => t.startsWith('Navegação copiada tal e qual: context.push.')), isTrue);
    expect(s.hostedWidgets, 0);
  });

  test('Provider (watch → campo ouvido), labelText em código, botão com espera, inliner e navegação em privadas', () {
    const src = r"""
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PostsViewModel>();
    final l10n = AppL10n.of(context);
    return Scaffold(
      body: ListView(
        children: [
          Text(vm.title),
          TextField(decoration: InputDecoration(labelText: l10n.email)),
          FilledButton(onPressed: vm.busy ? null : () => context.read<PostsViewModel>().reload(),
              child: vm.busy ? const CircularProgressIndicator() : const Text('Recarregar')),
          const _Section(),
          const _Card(),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section();
  @override
  Widget build(BuildContext context) {
    final bio = context.watch<Bio>();
    if (!bio.available) return const SizedBox.shrink();
    return Text(bio.label);
  }
}

class _Card extends StatelessWidget {
  const _Card();
  @override
  Widget build(BuildContext context) => InkWell(onTap: () => context.push('/avisos/1'), child: const Text('Aviso'));
}
""";
    final s = importFlutterSource(src, sourceImport: '../notices.dart').screens.single;
    final code = s.code;
    expect(code, contains('late final PostsViewModel _postsViewModel;'));
    expect(code, contains('_postsViewModel = context.read<PostsViewModel>();'));
    expect(code, contains('_postsViewModel.addListener(_updateTexts);'));
    expect(code, contains('_postsViewModel.removeListener(_updateTexts);'));
    expect(code, contains('vm = _postsViewModel;'));
    expect(code, isNot(contains('vm = context.watch')));
    expect(code, contains('editEmail.labelText = l10n.email;'), reason: 'o nome vem da tradução');
    expect(s.todos.any((t) => t.contains('`PostsViewModel`')), isTrue, reason: 'serviço que a app tem de fornecer');
    final kids = s.form.children.single.children;
    final btn = kids.firstWhere((k) => k.type == 'TButton');
    expect(btn.prop('Caption'), 'Recarregar', reason: 'o botão não fica sem texto');
    expect(code, contains('.enabled = !(vm.busy);'));
    // _Section tem um return antecipado e ouve o Bio: não se embute nem dá cartão; vira uma
    // moldura (TFrame) que ouve o serviço pelo formulário dono.
    expect(kids.any((k) => k.name == 'MolduraSection'), isTrue);
    expect(code, contains('class TFrameSection extends TFrameSectionBase {'));
    expect(code, contains('_put(molduraSection, const [], () => [TFrameSection(this)]);'));
    // A moldura refaz os textos quando a língua muda (o formulário avisa-a).
    expect(code, contains('    onLocaleChange = formLocaleChange;'));
    // (m4-importador-1-2-32: a nota leva só o nome da chamada, sem os argumentos)
    expect(s.todos.any((t) => t.startsWith('Navegação copiada tal e qual: context.push.')), isTrue,
        reason: 'navegação nas privadas');
    expect(s.todos.any((t) => t.contains('/avisos/1')), isFalse, reason: 'a nota não cita os argumentos');
  });

  test('ramos de estado: ternário, if/else com ...[ ], Widget body + ifs, returns antecipados', () {
    const src = r"""
import 'package:flutter/material.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});
  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  bool _loading = true;
  String? _error;
  bool _admin = false;

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    Widget body;
    if (_error != null) {
      body = Text(_error!);
    } else {
      body = Column(
        children: [
          _admin ? const Text('Administrador') : const Text('Membro'),
          if (_admin) ...[const Text('Convidar'), const Text('Remover')] else const Text('Só leitura'),
        ],
      );
    }
    return Scaffold(body: body);
  }
}
""";
    final s = importFlutterSource(src, sourceImport: '../team.dart').screens.single;
    expect(s.hosted, 0, reason: 'nada de TWidgetHost: tudo vira componentes');
    final top = s.form.children.single;
    expect(top.type, 'TFlowPanel');
    expect(top.children.length, 2, reason: 'return antecipado + body');
    expect(top.children.first.children.single.type, 'TProgressBar', reason: 'o Center com a espera');
    final code = s.code;
    // O ramo à vista numa variável com nome; cada ramo compara-se com ela (sem negações repetidas).
    expect(code, contains('final estadoPagina = (_loading) ? 0 : 1;'));
    expect(code, contains('.visible = estadoPagina == 0;'));
    expect(code, contains('.visible = estadoPagina == 1;'));
    expect(code, contains('final estadoBody = (_error != null) ? 0 : 1;'));
    expect(code, contains('final estadoAdmin = (_admin) ? 0 : 1;'));
    expect(code, contains('final estadoAdmin2 = (_admin) ? 0 : 1;'));
    expect(code, isNot(contains('.visible = !(')));
    expect(code, contains('if (estadoBody == 0) {'), reason: 'o _error! só se calcula no ramo do erro');
    expect(code, isNot(contains('Widget body')));
  });

  test('FutureBuilder → _fbLoad() com estados; Image.memory → TImage.bytes', () {
    const src = r"""
import 'package:flutter/material.dart';

class CoverScreen extends StatefulWidget {
  const CoverScreen({super.key});
  @override
  State<CoverScreen> createState() => _CoverScreenState();
}

class _CoverScreenState extends State<CoverScreen> {
  late Future<Cover> _future;

  @override
  void initState() {
    super.initState();
    _future = repo.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<Cover>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LinearProgressIndicator();
          if (snap.hasError) return Text('Erro: ${snap.error}');
          final cover = snap.data!;
          return Column(children: [Text(cover.title), Image.memory(cover.bytes, fit: BoxFit.cover)]);
        },
      ),
    );
  }
}
""";
    final s = importFlutterSource(src, sourceImport: '../cover.dart').screens.single;
    expect(s.hosted, 0);
    final code = s.code;
    expect(code, contains('Cover? _fbData;'));
    expect(code, contains('Future<void> _fbLoad() async {'));
    // O Future é um campo do ecrã: o _updateTexts vigia-o e recomeça quando o trocam (o
    // FutureBuilder fazia o mesmo); o primeiro _updateTexts, no OnCreate, é quem carrega.
    expect(code, contains('final asked = _future;'));
    expect(code, contains('final got = await asked;'));
    expect(code, contains('if (!identical(_fbFuture, _future)) _fbLoad();'));
    expect(code, isNot(contains('_fbLoad(); // carrega os dados')));
    // a variável do builder: dada no _updateTexts, só com as condições que levavam até ela
    expect(code, contains('if (!_fbLoading && _fbError == null) {\n      cover = _fbData!;\n    }'));
    expect(code, contains('late Cover cover; // era uma variável do builder do FutureBuilder'));
    expect(code.indexOf('_future = repo.load();'), lessThan(code.indexOf('    _updateTexts();\n  }')));
    expect(
      code,
      contains(
        'final estadoDados = (_fbLoading)\n        ? 0\n        : (_fbError != null)\n        ? 1\n        : 2;',
      ),
      reason: 'com 3 ramos, um por linha',
    );
    expect(code, contains('.visible = estadoDados == 1;'));
    expect(code, contains(r"caption = 'Erro: ${_fbError}';"));
    expect(code, contains('.bytes = cover.bytes;'));
    expect(code, isNot(contains('snap.')));
  });

  test('loader da app (AdminLoader: load + builder(context, dados, reload)) → _fbLoad() com estados', () {
    const src = r"""
import 'package:flutter/material.dart';

class AdminIntegrationsScreen extends StatefulWidget {
  const AdminIntegrationsScreen({super.key});
  @override
  State<AdminIntegrationsScreen> createState() => _AdminIntegrationsScreenState();
}

class _AdminIntegrationsScreenState extends State<AdminIntegrationsScreen> {
  final _loader = GlobalKey<AdminLoaderState>();

  Future<IntegData> _load() => api.integrations();

  void _refresh() => _loader.currentState?.reload();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AdminLoader<IntegData>(
        key: _loader,
        load: _load,
        builder: (context, d, reload) => Column(children: [Text(d.name), TextButton(onPressed: reload, child: const Text('Atualizar'))]),
      ),
    );
  }
}
""";
    final s = importFlutterSource(src, sourceImport: '../integrations.dart').screens.single;
    expect(s.hosted, 0);
    final code = s.code;
    expect(code, contains('IntegData? _fbData;'));
    expect(code, contains('_fbData = await (_load());'));
    expect(code, contains('_fbLoad(); // carrega os dados'));
    expect(code, contains('.caption = _fbData!.name;'));
    expect(code, contains("caption = 'Não foi possível carregar: \$_fbError';"));
    expect(code, contains('void btnTentarClick(TComponent sender) {\n    _fbLoad();'));
    expect(code, isNot(contains('_refresh')), reason: 'ninguém o chamava: fica de fora');
    expect(code, isNot(contains('_loader')), reason: 'a GlobalKey do AdminLoader deixou de ser usada');
    expect(code, contains('_fbLoad();\n  }'), reason: 'o botão Atualizar (reload) chama _fbLoad');
    expect(s.todos.any((t) => t.contains('AdminLoader')), isTrue);
  });

  test(
    'v3 da Tenda: páginas inteiras nos ramos, carregar só no ramo visível, troca só no builder, ValueKey, olho negado',
    () {
      const src = r"""
import 'package:flutter/material.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});
  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  bool _enabled = false;
  int _gen = 0;
  bool _show = false;

  Widget _body(BuildContext context, Data d, Future<void> Function() reload) => Text(d.title);

  void _filter() {
    _gen++;
    _updateTexts();
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return const Center(child: Text('Módulo desligado'));
    return Scaffold(
      body: Column(children: [
        TextField(obscureText: !_show, onChanged: (_) => _filter(), decoration: InputDecoration(suffixIcon: IconButton(icon: const Icon(Icons.visibility), onPressed: () {}))),
        Expanded(
          child: AdminLoader<Data>(
            key: ValueKey(_gen),
            load: () => api.notices(),
            builder: (context, d, reload) => _body(context, d, reload),
          ),
        ),
      ]),
    );
  }
}
""";
      final s = importFlutterSource(src, sourceImport: '../notices.dart').screens.single;
      final top = s.form.children.single;
      expect((top.name).startsWith('Estados'), isTrue);
      expect(top.prop('AutoSize'), false);
      for (final k in top.children.where((k) => k.type != 'TProgressBar')) {
        expect(k.prop('Align'), 'alClient', reason: 'cada ramo-página ocupa o espaço todo');
      }
      final code = s.code;
      expect(code, contains('bool _fbLoadStarted = false;'));
      expect(code, contains('Future.microtask(_fbLoad);'), reason: 'carrega só quando o ramo fica à vista');
      expect(code, isNot(contains('_fbLoad(); // carrega os dados')), reason: 'não carrega no OnCreate');
      expect(code, isNot(contains('Widget _body(')), reason: 'o _body virou _bodyCard: o original sai');
      expect(s.todos.any((t) => t.contains('já não usa') && t.contains('`_body`')), isTrue);
      expect(code, contains('_bodyCard(context, _fbData!, _fbLoad)'), reason: 'o método _body virou um cartão');
      expect(code, contains('_gen++; _fbLoad();'));
      // (aqui o botão do olho não troca o _show, `onPressed: () {}`: não é o PasswordToggle; é um
      // SuffixIcon com o OnSuffixClick, como no original, e o password segue o _show)
      expect(s.todos.any((t) => t.contains('`_show = !_show; _updateTexts();`')), isFalse);
      expect(code, contains('.password = !_show;'));
      // v3.1: o painel de estados do loader (aninhado, dentro do Expanded) também enche.
      Iterable<CompModel> all(CompModel c) => [c, for (final k in c.children) ...all(k)];
      final nested = all(top).where((c) => c != top && c.name.startsWith('Estados')).single;
      expect(nested.prop('Align'), 'alClient');
      expect(nested.prop('AutoSize'), false);
      for (final k in nested.children.where((k) => k.type == 'TWidgetHost')) {
        expect(k.prop('Align'), 'alClient', reason: 'o ListView do ramo dos dados tem altura');
        expect(k.prop('AutoSize'), false);
      }
      expect(
        code,
        // (m4-importador-1-1-49: com argumentos que mudam por dentro, o cartão refresca-se com a mesma chave)
        contains('_put(cartaoBody, [context, _fbData!, _fbLoad], () => [_bodyCard(context, _fbData!, _fbLoad)], refresh: true);'),
        reason: 'o cartão refaz-se no _updateTexts',
      );
    },
  );

  test('serviços: só os que faltam (com leituras indiretas) e extensões do context assinaladas', () {
    const src = r"""
import 'package:flutter/material.dart';

class ChurchScreen extends StatelessWidget {
  const ChurchScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final cfg = context.watch<ConfigStore>();
    final lang = context.contentLang;
    return Scaffold(
      body: Column(children: [
        Text('${cfg.name} $lang'),
        TextButton(onPressed: () { final c = context; c.read<UserDataRepository>().save(); }, child: const Text('Gravar')),
      ]),
    );
  }
}
""";
    final s = importFlutterSource(src, sourceImport: '../church.dart', provided: {'ConfigStore'}).screens.single;
    expect(
      s.todos.any((t) => t.contains('`UserDataRepository`') && t.contains('não encontrei')),
      isTrue,
      reason: 'leitura indireta c.read<T>()',
    );
    expect(s.todos.any((t) => t.contains('`ConfigStore`') && t.contains('não encontrei')), isFalse);
    expect(s.todos.any((t) => t.contains('já fornecidos') && t.contains('`ConfigStore`')), isTrue);
    expect(s.todos.any((t) => t.contains('`context.contentLang`')), isTrue);
  });

  test('widgets privados com argumentos e listas de dados → cartões em código', () {
    const src = r"""
import 'package:flutter/material.dart';

class StudiesScreen extends StatelessWidget {
  const StudiesScreen({super.key, required this.series, required this.studies});
  final Series series;
  final List<Study> studies;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          _SeriesHeader(series: series),
          for (final s in studies) _StudyTile(study: s, onTap: () => open(s)),
          ...studies.map((s) => Text(s.title)),
        ],
      ),
    );
  }
}

class _SeriesHeader extends StatelessWidget {
  const _SeriesHeader({required this.series});
  final Series series;
  @override
  Widget build(BuildContext context) {
    final count = series.count;
    return Column(children: [Text(series.title), Text('$count estudos')]);
  }
}

class _StudyTile extends StatelessWidget {
  const _StudyTile({required this.study, this.onTap});
  final Study study;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Row(children: [const Icon(Icons.menu_book), Expanded(child: Text(study.title))]),
      );
}
""";
    final s = importFlutterSource(src, sourceImport: '../studies.dart').screens.single;
    expect(s.hosted, 0, reason: 'nada em TWidgetHost');
    final kids = s.form.children.single.children;
    expect([for (final k in kids) k.name], ['CartaoSeriesHeader', 'ListaStudies', 'ListaStudies2']);
    final code = s.code;
    expect(code, contains('TControl _cardSeriesHeader({required Series series}) {'));
    expect(code, contains('final count = series.count;'), reason: 'as contas do build ficam no cartão');
    expect(code, contains('TControl _cardStudyTile({required Study study, VoidCallback? onTap}) {'));
    expect(code, contains('onTap?.call();'), reason: 'o OnClick do cartão chama o onTap');
    expect(code, contains('_put(cartaoSeriesHeader, [series], () => [_cardSeriesHeader(series: series)], refresh: true);'));
    expect(
      code,
      contains(
        '_put(listaStudies, [for (final s in studies) s], () => [for (final s in studies) _cardStudyTile(study: s, onTap: () => open(s))], refresh: true);',
      ),
    );
    expect(code, contains('TControl _item1(Study s) {'), reason: 'List<Study> studies → Study');
    expect(
      code,
      contains('_put(listaStudies2, [for (final s in studies) s], () => [for (final s in studies) _item1(s)], refresh: true);'),
    );
    // (o novos é da m4-importador-1-2-7: a moldura recebe os argumentos novos sem ser refeita)
    expect(code, contains('void _put(TFlowContainer panel, Object? key, List<TControl> Function() children, {bool refresh = false, bool Function(TControl, TControl)? novos}) {'));
  });

  test('listas com vários widgets por item e padrões de registo', () {
    const src = r"""
import 'package:flutter/material.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key, required this.sections, required this.contacts});
  final List<Section> sections;
  final List<(String, String)> contacts;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          for (final section in sections) ...[
            Text(section.title),
            if (section.note != null) Text(section.note!) else const Text('—'),
          ],
          for (final (label, link) in contacts) ListTile(title: Text(label), subtitle: Text(link)),
        ],
      ),
    );
  }
}
""";
    final s = importFlutterSource(src, sourceImport: '../contacts.dart').screens.single;
    expect(s.hosted, 0);
    final code = s.code;
    expect(
      code,
      contains(
        '_put(listaSections, [for (final section in sections) section], () => [for (final section in sections) _item1(section)], refresh: true);',
      ),
    );
    expect(code, contains('TControl _item1(Section section) {'));
    expect(
      code,
      contains(
        '_put(listaContacts, [for (final entry in contacts) entry], () => [for (final entry in contacts) _item2(entry)], refresh: true);',
      ),
    );
    expect(code, contains('final (label, link) = entry;'));
  });

  test('v5: extensão do context reescrita e ouvida; StatefulWidget simples e FutureBuilder em cartões', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_v5');
    addTearDown(() => tmp.delete(recursive: true));
    final lib = Directory('${tmp.path}/lib')..createSync();
    File('${lib.path}/ext.dart').writeAsStringSync('''
class SettingsController extends ChangeNotifier { String contentLanguage = 'pt'; }
class ChurchClock { String todayIso(String tz) => ''; }
class ConfigStore with ChangeNotifier { }
extension TendaContext on BuildContext {
  String get contentLang => watch<SettingsController>().contentLanguage;
  String get churchToday => read<ChurchClock>().todayIso(read<ConfigStore>().tz);
}
''');
    final ext = extensionIndex(tmp.path);
    expect(ext['context.contentLang'], '(context.watch<SettingsController>().contentLanguage)');
    expect(ext['context.churchToday'], '(context.read<ChurchClock>().todayIso(context.watch<ConfigStore>().tz))');

    const src = r"""
import 'package:flutter/material.dart';

class StudiesScreen extends StatelessWidget {
  const StudiesScreen({super.key, required this.studies});
  final List<Study> studies;

  @override
  Widget build(BuildContext context) {
    final lang = context.contentLang;
    return Scaffold(
      body: Column(children: [
        Text('Língua: $lang'),
        for (final s in studies) _StudyTile(study: s),
      ]),
    );
  }
}

class _StudyTile extends StatefulWidget {
  const _StudyTile({required this.study});
  final Study study;
  @override
  State<_StudyTile> createState() => _StudyTileState();
}

class _StudyTileState extends State<_StudyTile> {
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(widget.study.title),
        FutureBuilder<Uint8List?>(
          future: widget.study.cover(),
          builder: (context, snap) => snap.data == null ? const Icon(Icons.image) : Image.memory(snap.data!),
        ),
      ]);
}
""";
    final s = importFlutterSource(src, sourceImport: '../studies.dart', extensions: ext).screens.single;
    final code = s.code;
    expect(code, contains('late final SettingsController _settingsController;'));
    expect(code, contains('_settingsController.addListener(_updateTexts);'));
    expect(code, contains('lang = (_settingsController.contentLanguage);'));
    expect(code, contains('TControl _cardStudyTile({required Study study}) {'), reason: 'StatefulWidget sem estado');
    expect(code, matches(RegExp(r'label\w+\.caption = study\.title;')), reason: 'widget.study → study');
    expect(
      code.indexOf('    void updateCard() {'),
      lessThan(code.indexOf('Future<void> loadCard() async')),
      reason: 'updateCard local antes do loadCard',
    );
    expect(code, contains('Future<void> loadCard() async {'), reason: 'não tapa o _fbLoad do formulário');
    expect(code, contains('cardData = await (study.cover());'));
    expect(code, contains('loadCard(); // o cartão carrega os dados dele'));
    expect(code, contains('.bytes = cardData!;'));
    expect(code, isNot(contains('    void _updateTexts() {')), reason: 'nada local com o nome do formulário');
    expect(s.hosted, 0);
  });

  test('providedServices encontra o que o MultiProvider da app fornece', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_prov');
    addTearDown(() => tmp.delete(recursive: true));
    File('${tmp.path}/lib/main.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
MultiProvider(providers: [
  ChangeNotifierProvider<PostsViewModel>(create: (_) => PostsViewModel()),
  Provider(create: (_) => ConfigStore()),
  ChangeNotifierProvider.value(value: SyncService.instance),
]);
''');
    expect(providedServices(tmp.path), {'PostsViewModel', 'ConfigStore', 'SyncService'});
  });

  test('ficheiro de um pacote de que o projeto depende: package: em vez de copiar', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_pkg');
    addTearDown(() => tmp.delete(recursive: true));
    // A app original (pacote app_original) e o projeto DartRAD que depende dela por path:.
    final orig = Directory('${tmp.path}/app_original')..createSync();
    File('${orig.path}/pubspec.yaml').writeAsStringSync('name: app_original\n');
    final screen = File('${orig.path}/lib/features/login/login.dart')..createSync(recursive: true);
    screen.writeAsStringSync(
      "import '../../core/theme.dart';\n${_login.replaceFirst("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';")}",
    );
    final proj = Directory('${tmp.path}/app_dartrad')..createSync();
    File('${proj.path}/pubspec.yaml').writeAsStringSync(
      'name: app_dartrad\n\ndependencies:\n  flutter:\n    sdk: flutter\n  app_original:\n    path: ../app_original\n',
    );
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (rp, forms) = await io.adoptProject(proj.path);
    final report = await importScreensIntoProject(io, rp, forms, [screen.path]);
    expect(Directory('${proj.path}/lib/importado').existsSync(), isFalse, reason: 'não copia');
    final unit = File('${proj.path}/lib/forms/form_login.dart').readAsStringSync();
    expect(unit, contains("import 'package:app_original/features/login/login.dart';"));
    expect(
      unit,
      contains("import 'package:app_original/core/theme.dart';"),
      reason: 'import relativo resolvido no pacote',
    );
    expect(report, contains('O que foi gravado no projeto'));
    expect(report, contains('NÃO foram tocados'));
  });

  test('v6: serviços criados pelo próprio ecrã contam como fornecidos; read<T>() dentro de create:', () {
    const src = r"""
import 'package:flutter/material.dart';

class PostDetailScreen extends StatelessWidget {
  const PostDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => PostDetailViewModel(c.read<UserDataRepository>(), id),
      child: Scaffold(body: Text(id)),
    );
  }
}
""";
    final s = importFlutterSource(src, sourceImport: '../post.dart').screens.single;
    final faltam = s.todos.where((t) => t.contains('não encontrei quem o forneça')).join('\n');
    expect(faltam, contains('`UserDataRepository`'), reason: 'lido dentro do create:');
    expect(faltam, isNot(contains('`PostDetailViewModel`')), reason: 'o próprio ecrã fornece-o');
  });

  test('v7: código morto fora (membros e privadas não usados) e puxar para atualizar dos contentores da app', () {
    const src = r"""
import 'package:flutter/material.dart';

const _kUsed = 'Equipa';
const _kDead = 'nunca';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});
  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  final _email = TextEditingController();
  int _count = 0;

  Future<void> _reload() async { _count++; }

  Widget _old() => const _DeadCard();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AdminListView(
        onRefresh: _reload,
        children: [
          Text(_kUsed),
          Text('$_count'),
          TextField(controller: _email),
          const _Badge(),
        ],
      ),
    );
  }
}

class _DeadCard extends StatelessWidget {
  const _DeadCard();
  @override
  Widget build(BuildContext context) => Text(context.read<SettingsScreenService>().name);
}

class _Badge extends StatefulWidget {
  const _Badge();
  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> {
  int n = 0;
  @override
  Widget build(BuildContext context) => GestureDetector(onTap: () => setState(() => n++), child: Text('$n'));
}
""";
    final s = importFlutterSource(src, sourceImport: '../team.dart').screens.single;
    final code = s.code;
    final scroll = s.form.children.single;
    expect(scroll.type, 'TScrollBox');
    expect(scroll.events['OnRefresh'], isNotNull, reason: 'AdminListView(onRefresh:) → OnRefresh');
    expect(code, contains('Refresh(TComponent sender) async {\n    await _reload();'));
    expect(code, contains('Future<void> _reload() async'));
    expect(code, contains("const _kUsed = 'Equipa';"));
    expect(code, isNot(contains('_kDead')));
    expect(code, isNot(contains('_old()')));
    expect(code, isNot(contains('class _DeadCard')));
    expect(code, isNot(contains('final _email')), reason: 'o controller virou TEdit');
    expect(code, contains('class TFrameBadge extends TFrameBadgeBase'), reason: '_Badge tem estado: moldura');
    expect(code, isNot(contains('class _BadgeState')), reason: 'a classe que virou moldura sai');
    expect(s.todos.any((t) => t.contains('SettingsScreenService')), isFalse, reason: 'só do código morto');
  });

  test('v8: nomes pelo conteúdo e estáveis, tipos dos membros do pacote, cartões sem variáveis mortas', () {
    const src = r"""
import 'package:flutter/material.dart';

class LeaderStudiesScreen extends StatelessWidget {
  const LeaderStudiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.watch<LeaderStudiesController>();
    final sections = c.sections;
    return Scaffold(
      body: Column(children: [
        Text(l10n.studiesTitle),
        Text(l10n.t('leader.empty')),
        TextButton(onPressed: c.refresh, child: Text(l10n.retry)),
        for (final s in sections) Text(s.title),
        _Cover(url: c.cover),
      ]),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});
  final String url;
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: loadBytes(url),
        builder: (context, snap) => snap.data == null ? const Icon(Icons.image) : Image.memory(snap.data!),
      );
}
""";
    const types = {
      'BuildContext.l10n': 'AppL10n',
      'LeaderStudiesController.sections': 'List<LeaderSection>',
      'LeaderStudiesController.cover': 'String',
    };
    final s = importFlutterSource(src, sourceImport: '../studies.dart', memberTypes: types).screens.single;
    final code = s.code;
    final names = <String>[];
    void walk(CompModel m) {
      names.add(m.name);
      m.children.forEach(walk);
    }

    walk(s.form);
    expect(names, containsAll(['LabelStudiesTitle', 'LabelLeaderEmpty', 'BtnRetry', 'ListaSections']));
    expect(names.where((n) => RegExp(r'^(Label|Btn|Edit)\d+$').hasMatch(n)), isEmpty, reason: 'nada genérico');
    expect(code, contains('late AppL10n l10n;'), reason: 'context.l10n → AppL10n (extensão do pacote)');
    expect(code, contains('late List<LeaderSection> sections;'), reason: 'c.sections pelo tipo do controller');
    expect(code, contains('TControl _item1(LeaderSection s) {'));
    expect(code, isNot(contains('cardError')), reason: 'o cartão não mostra o erro: a variável sai');
    expect(code, isNot(contains('cardLoading')));
    expect(code, contains('cardData'));

    // Acrescentar um texto ANTES não renomeia os que já existiam.
    final src2 = src.replaceFirst(
      'Text(l10n.studiesTitle),',
      "const Text('Aviso:'), Text(l10n.subtitle), Text(l10n.studiesTitle),",
    );
    final s2 = importFlutterSource(src2, sourceImport: '../studies.dart', memberTypes: types).screens.single;
    final names2 = <String>[];
    void walk2(CompModel m) {
      names2.add(m.name);
      m.children.forEach(walk2);
    }

    walk2(s2.form);
    // (Os contentores tomam o nome do 1.º filho com nome: aqui mudam; ao re-importar para o
    // mesmo projeto ficam com o antigo, ver o teste de re-importar.)
    // A página chama-se pelo papel (ColumnPagina): texto novo à frente não a renomeia.
    expect(names, contains('ColumnPagina'));
    expect(names2, containsAll([...names, 'LabelAviso', 'LabelSubtitle']));
  });

  test('re-importar o mesmo ecrã: não cria FormX2; mantém e deixa a versão nova ao lado, ou substitui', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_reimp');
    addTearDown(() => tmp.delete(recursive: true));
    final proj = Directory('${tmp.path}/app')..createSync();
    File('${proj.path}/pubspec.yaml').writeAsStringSync('name: app\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final screen = File('${proj.path}/lib/screens/login.dart')..createSync(recursive: true);
    screen.writeAsStringSync(_login);
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    var (rp, forms) = await io.adoptProject(proj.path);
    await importScreensIntoProject(io, rp, forms, [screen.path]);
    expect(rp.forms.where((f) => f.startsWith('FormLogin')).toList(), ['FormLogin']);
    final unit = File('${proj.path}/lib/forms/form_login.dart');
    unit.writeAsStringSync(unit.readAsStringSync().replaceFirst('void formCreate(', '// à mão\n  void formCreate('));

    // Segunda vez, sem substituir: o formulário fica como está (com o código à mão).
    (rp, forms) = await io.openProject(rp.file);
    final namesBefore = <String>[];
    void walk(CompModel m) {
      namesBefore.add(m.name);
      m.children.forEach(walk);
    }

    walk(decodeForm(File('${proj.path}/lib/forms/form_login.rform').readAsStringSync()));
    // Um botão com outro texto e uma linha nova ANTES de tudo (o contentor de fora passaria a ter
    // outro 1.º filho com nome).
    screen.writeAsStringSync(
      _login
          .replaceFirst("Text('Entrar')", "Text('Entrar agora')")
          .replaceFirst(
            "children: [\n            Text('Bem-vindo",
            "children: [\n            Row(children: [const Text('Aviso novo')]),\n            Text('Bem-vindo",
          ),
    );
    final r1 = await importScreensIntoProject(io, rp, forms, [screen.path]);
    expect(rp.forms.where((f) => f.startsWith('FormLogin')).toList(), ['FormLogin'], reason: 'nada de FormLogin2');
    expect(unit.readAsStringSync(), contains('// à mão'));
    expect(
      File('${proj.path}/reimportacao/form_login.dart.txt').readAsStringSync(),
      contains('class TFormLogin extends TFormLoginBase {'),
      reason: 'a classe-base também é a do existente',
    );
    expect(r1, contains('já existia'));
    expect(r1, contains('BtnEntrarAgora'), reason: 'diz o que mudou');
    expect(r1, contains('RowAvisoNovo'));
    final namesAfter = <String>[];
    void walk2(CompModel m) {
      namesAfter.add(m.name);
      m.children.forEach(walk2);
    }

    walk2(decodeForm(File('${proj.path}/reimportacao/form_login.rform').readAsStringSync()));
    expect(
      namesAfter,
      containsAll(namesBefore.where((n) => n != 'BtnEntrar')),
      reason: 'os que já existiam ficam com o nome (também os contentores)',
    );

    // Terceira, a substituir: atualiza e guarda a anterior.
    (rp, forms) = await io.openProject(rp.file);
    final r2 = await importScreensIntoProject(io, rp, forms, [screen.path], replaceExisting: true);
    expect(r2, contains('ATUALIZADO'));
    expect(unit.readAsStringSync(), isNot(contains('// à mão')));
    expect(File('${proj.path}/importacao_anterior/form_login.dart.txt').readAsStringSync(), contains('// à mão'));
    expect(rp.forms.where((f) => f.startsWith('FormLogin')).toList(), ['FormLogin']);

    // Quarta, sem mudanças no ecrã: a unidade nova é igual à que está (o nome da classe-base
    // não pode dar uma falsa diferença).
    (rp, forms) = await io.openProject(rp.file);
    final r3 = await importScreensIntoProject(io, rp, forms, [screen.path]);
    expect(r3, contains('a unidade é igual'));
    expect(r3, contains('os mesmos componentes'));
  });

  test('v9: import dos tipos deduzidos, ciclo interior tipado, snap.data anulável, ícones e rótulo condicional', () {
    const src = r"""
import 'package:flutter/material.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key, required this.sections});
  final List<LeaderSection> sections;

  @override
  Widget build(BuildContext context) {
    final cfg = context.watch<ConfigStore>().config;
    final busy = cfg.saving;
    final (IconData ic, :label) = (Icons.add, label: 'Mais');
    return Scaffold(
      body: Column(children: [
        Text(cfg.title),
        Text(label),
        const Icon(Icons.lock_outline),
        FilledButton(onPressed: () {}, child: Text(busy ? 'A gravar' : 'Salvar nova senha')),
        for (final section in sections)
          Column(children: [
            Text(section.title),
            for (final s in section.studies) Text(s.name),
          ]),
        FutureBuilder<Uint8List?>(
          future: loadCover(),
          builder: (context, snap) {
            final bytes = snap.data;
            return bytes == null ? const Icon(Icons.image) : Image.memory(bytes);
          },
        ),
      ]),
    );
  }
}
""";
    const types = {
      'ConfigStore.config': 'PublicConfig',
      'PublicConfig.saving': 'bool',
      'PublicConfig.title': 'String',
      'LeaderSection.studies': 'List<LeaderStudy>',
    };
    const where = {
      'PublicConfig': 'package:tenda_app/config/public_config.dart',
      'LeaderStudy': 'package:tenda_app/leader/study.dart',
      'ConfigStore': 'package:tenda_app/config/store.dart',
    };
    final s = importFlutterSource(
      src,
      sourceImport: '../notices.dart',
      memberTypes: types,
      typeImports: where,
    ).screens.single;
    final code = s.code;
    expect(code, contains('late PublicConfig cfg;'));
    expect(code, contains("import 'package:tenda_app/config/public_config.dart'; // PublicConfig (tipo deduzido)"));
    expect(code, contains("import 'package:tenda_app/leader/study.dart'; // LeaderStudy (tipo deduzido)"));
    expect(code, contains('(LeaderStudy s)'), reason: 'o ciclo de dentro do cartão: section.studies → LeaderStudy');
    expect(code, contains('dynamic bytes;'), reason: 'snap.data sem ! fica dynamic (num campo não há promoção)');
    final names = <String>[];
    void walk(CompModel m) {
      names.add(m.name);
      m.children.forEach(walk);
    }

    walk(s.form);
    expect(names, containsAll(['IconLockOutline', 'BtnSalvarNovaSenha']));
    // Padrão no build: locais com outro nome (a atribuição com padrão não aceita campos).
    expect(code, contains("final (IconData newIc, label: newLabel) = (Icons.add, label: 'Mais');"));
    expect(code, contains('ic = newIc;'));
    expect(code, contains('label = newLabel;'));
    expect(code, contains('late IconData ic;'));
  });

  test(
    'v10: funções locais e widgets em variáveis, molduras, List<Widget> body com slivers, Provider do ecrã e abas',
    () {
      final src = File('tool/banco/padroes/lib/screens/padroes.dart').readAsStringSync();
      final r = importFlutterSource(src, sourceImport: '../screens/padroes.dart');
      ImportedScreen screen(String cls) => r.screens.firstWhere((s) => s.className == cls);

      // Estudos: _StudyTile (com badge() local e `final content = Padding(…)`) é um cartão.
      final studies = screen('StudiesScreen');
      expect(studies.hosted, 0);
      expect(studies.code, contains('TControl badgeCard(IconData icon, String text, Color color) {'));
      expect(studies.code, isNot(contains('final content = Padding(')), reason: 'a variável virou componentes');
      expect(studies.code, contains('.icon = icon;'), reason: 'Icon(icon) com o ícone numa variável');

      // Equipa: _InviteForm e _MemberCard (com estado) são molduras; o estado fica nelas.
      final team = screen('TeamScreen');
      expect(team.hosted, 0);
      expect(team.code, contains('class TFrameInviteForm extends TFrameInviteFormBase {'));
      expect(team.code, contains('TFrameInviteForm(super.form, {required this.onInvited}) {'));
      expect(team.code, contains('abstract class TFrameInviteFormBase extends TFrame {'));
      expect(team.code, contains('bool _busy = false;'));
      expect(team.code, contains('TFrameMemberCard(this, member: m, onChanged: _reload)'));
      expect(team.code, contains('Future<void> _reload() async { _updateTexts(); }\n'), reason: 'sem o ; a mais');
      expect(
        team.code,
        contains(
          "final ok = await confirmDlg('Remover', 'Remover \${m.name} da equipa?', confirm: 'Remover', "
          "cancel: 'Cancelar', destructive: true);",
        ),
        reason: 'AlertDialog de confirmação → confirmDlg',
      );

      // Avisos: List<Widget> body com ifs e slivers → painel de estados com grupos.
      final notices = screen('NoticesScreen');
      expect(notices.hosted, 0);
      expect(notices.code, contains('late List<Notice> current;'), reason: 'a variável do else virou campo');
      expect(notices.code, contains('final estadoBody = (vm.loading)'));

      // Música: o Provider do ecrã passa a campo; as abas a TPageControl.
      final music = screen('MusicScreen');
      expect(music.hosted, 0);
      expect(music.code, contains('_nowPlaying = _NowPlaying();'));
      expect(music.code, contains('_nowPlaying.addListener(_updateTexts);'));
      final names = <String>[];
      void walk(CompModel m) {
        names.add('${m.type}:${m.name}');
        m.children.forEach(walk);
      }

      walk(music.form);
      expect(names, containsAll(['TPageControl:Abas', 'TTabSheet:AbaEstaSemana', 'TTabSheet:AbaArquivo']));
      expect(
        music.code,
        contains('_put(cartaoWeekTab, [_nowPlayingVersion], () => [_cardWeekTab()]);'),
        reason: 'lê o _nowPlaying: refaz-se quando ele muda',
      );
    },
  );

  test('tipos resolvidos: o tipo que o Dart dá (com o pub get) e o import de onde vem', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_tipos');
    addTearDown(() => tmp.delete(recursive: true));
    final root = tmp.path;
    File('$root/pubspec.yaml').writeAsStringSync('name: tipos_app\nenvironment:\n  sdk: ^3.7.0\n');
    File('$root/.dart_tool/package_config.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"configVersion":2,"packages":[{"name":"tipos_app","rootUri":"../","packageUri":"lib/","languageVersion":"3.7"}]}',
      );
    File('$root/lib/detail.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('class Detail { final String title = "x"; }\n');
    File('$root/lib/model.dart').writeAsStringSync('''
import 'detail.dart';
class Section { final String name = "s"; }
class Repo {
  final List<Section> sections = [];
  Detail get detail => Detail();
  int get count => 0;
}
''');
    final screen = File('$root/lib/screen.dart')
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'package:tipos_app/model.dart';

class RepoScreen extends StatelessWidget {
  RepoScreen({super.key});
  final Repo repo = Repo();

  @override
  Widget build(BuildContext context) {
    final sections = repo.sections;
    final d = repo.detail;
    final total = repo.count + 1;
    return Column(children: [Text(d.title), Text('$total'), for (final s in sections) Text(s.name)]);
  }
}
""");
    final resolved = await resolveTypes(screen.path);
    expect(resolved.isEmpty, isFalse, reason: 'com o package_config, o ficheiro resolve-se');
    final s = importFlutterSource(
      screen.readAsStringSync(),
      sourceImport: '../screen.dart',
      resolved: resolved,
    ).screens.single;
    final code = s.code;
    expect(code, contains('late List<Section> sections;'));
    expect(code, contains('late Detail d;'), reason: 'Detail vem de um ficheiro que o ecrã não importa');
    expect(code, contains('late int total;'));
    expect(code, contains("import 'package:tipos_app/detail.dart'; // (tipo resolvido)"));
    expect(code, contains('TControl _item1(Section s) {'));
  });

  test('constantes de outro ficheiro (m4-importador-1-1-21): com o pub get, o valor da const; sem ele, como hoje', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_consts');
    addTearDown(() => tmp.delete(recursive: true));
    final root = tmp.path;
    File('$root/pubspec.yaml').writeAsStringSync('name: const_app\nenvironment:\n  sdk: ^3.7.0\n');
    File('$root/.dart_tool/package_config.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"configVersion":2,"packages":[{"name":"const_app","rootUri":"../","packageUri":"lib/","languageVersion":"3.7"}]}',
      );
    File('$root/lib/tema/medidas.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('const cardWidth = 180.0;\nconst kGap = 12;\nclass Medidas {\n  static const raio = 24.0;\n}\n');
    final screen = File('$root/lib/screen.dart')
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'package:const_app/tema/medidas.dart';
import 'package:const_app/tema/medidas.dart' as m;

class CartaoScreen extends StatelessWidget {
  const CartaoScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
    SizedBox(width: cardWidth, child: Text('Um')),
    SizedBox(height: kGap),
    SizedBox(width: m.cardWidth, child: Text('Dois')),
    SizedBox(height: Medidas.raio),
  ]);
}
""");
    final resolved = await resolveTypes(screen.path);
    expect(resolved.isEmpty, isFalse);
    CompModel form(ResolvedTypes r) =>
        importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: r).screens.single.form;
    final f = form(resolved);
    final labels = f.descendants.where((c) => c.type == 'TLabel').toList();
    expect(labels.map((c) => c.props['Width']), [180, 180], reason: 'cardWidth e m.cardWidth valem 180');
    final spacers = f.descendants.where((c) => c.name.startsWith('Spacer')).toList();
    expect(spacers.map((c) => c.props['Height']), [12, 24], reason: 'kGap e Medidas.raio');
    // Sem o pub get (ResolvedTypes.empty), o de hoje: a const de outro ficheiro não se lê.
    final hoje = form(ResolvedTypes.empty);
    expect(hoje.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Width']), isNot(contains(180)));
    expect(hoje.descendants.where((c) => c.name.startsWith('Spacer')).map((c) => c.props['Height']), [8, 8]);
  });

  test('ecrãs pelo supertipo (m4-importador-1-1-21): uma base da app, de um StatelessWidget ou de um State', () async {
    final root = await _flutterPackage('ecras_app');
    final screen = File('$root/lib/screen.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';

abstract class BaseEcra extends StatelessWidget {
  const BaseEcra({super.key});
}

abstract class BaseEstado<T extends StatefulWidget> extends State<T> {}

class PerfilEcra extends BaseEcra {
  const PerfilEcra({super.key});

  @override
  Widget build(BuildContext context) => const Text('Perfil');
}

class ContaScreen extends StatefulWidget {
  const ContaScreen({super.key});

  @override
  State<ContaScreen> createState() => _ContaState();
}

class _ContaState extends BaseEstado<ContaScreen> {
  @override
  Widget build(BuildContext context) => const Text('Conta');
}
""");
    final resolved = await resolveTypes(screen.path);
    final r = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: resolved);
    expect(r.screens.map((s) => s.className), containsAll(['PerfilEcra', 'ContaScreen']));
    expect(r.screens.map((s) => s.className), isNot(contains('BaseEcra')), reason: 'sem build não é ecrã');
    final perfil = r.screens.firstWhere((s) => s.className == 'PerfilEcra');
    expect(perfil.form.descendants.any((c) => c.props['Caption'] == 'Perfil'), isTrue);
    // Sem o pub get, o de hoje: só StatelessWidget e State diretos.
    final hoje = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart');
    expect(hoje.screens.map((s) => s.className), isNot(contains('PerfilEcra')));
  });

  test('os widgets da app com o build noutro ficheiro do pacote convertem-se como os do mesmo ficheiro (lacuna 4)', () async {
    final root = await _flutterPackage('widgets_app');
    File('$root/lib/campos.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';

class Etiqueta extends StatelessWidget {
  const Etiqueta({super.key});

  @override
  Widget build(BuildContext context) => const Text('Fixo');
}

class Rotulo extends StatelessWidget {
  const Rotulo({super.key, required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) => Text(texto);
}

class _Privado extends StatelessWidget {
  const _Privado();

  @override
  Widget build(BuildContext context) => const Text('P');
}

class UsaPrivado extends StatelessWidget {
  const UsaPrivado({super.key});

  @override
  Widget build(BuildContext context) => const _Privado();
}

class Ciclo extends StatelessWidget {
  const Ciclo({super.key});

  @override
  Widget build(BuildContext context) => const Ciclo2();
}

class Ciclo2 extends StatelessWidget {
  const Ciclo2({super.key});

  @override
  Widget build(BuildContext context) => const Column(children: [Ciclo()]);
}

class Generico<T> extends StatelessWidget {
  const Generico({super.key});

  @override
  Widget build(BuildContext context) => const Text('G');
}

class Nomeado extends StatelessWidget {
  const Nomeado({super.key}) : cor = null;
  const Nomeado.erro({super.key}) : cor = Colors.red;
  final Color? cor;

  @override
  Widget build(BuildContext context) => Text('N', style: TextStyle(color: cor));
}

class ComValor extends StatelessWidget {
  const ComValor({super.key});
  final double gap = 12;

  @override
  Widget build(BuildContext context) => SizedBox(height: gap, child: const Text('V'));
}
""");
    File('$root/lib/roda.dart').writeAsStringSync(r"""
import 'dart:math';
import 'package:flutter/material.dart';

class Roda extends StatelessWidget {
  const Roda({super.key});

  @override
  Widget build(BuildContext context) => Transform.rotate(angle: pi / 4, child: const Text('R'));
}
""");
    // (a forma do CelNum de um projeto real: a largura vem de um campo; no cartão perdia-se e a linha de seis
    // transbordava, o curto do degrau 3)
    File('$root/lib/celula.dart').writeAsStringSync(r"""
import 'package:flutter/material.dart';

class Celula extends StatelessWidget {
  const Celula(this.texto, {super.key, this.largura = 110});
  final String texto;
  final double largura;

  @override
  Widget build(BuildContext context) => SizedBox(width: largura, child: Text(texto, textAlign: TextAlign.right));
}
""");
    // (a forma do ExpandedColorSeedAction do material_3_demo: um ConstrainedBox com uma GridView fica no
    // host pela causa D; trazê-lo de fora só fazia contar os nós dele lá dentro, o curto do degrau 3)
    File('$root/lib/grelha.dart').writeAsStringSync(r"""
import 'package:flutter/material.dart';

class Grelha extends StatelessWidget {
  const Grelha({super.key});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 150),
    child: GridView.count(crossAxisCount: 3, children: const [Text('a'), Text('b')]),
  );
}
""");
    // (o degrau 8: uma lista solta, a forma do BookList do navigation_and_routing, converte-se; uma
    // largura de campo noutra caixa que não um SizedBox com um texto fica de fora)
    File('$root/lib/lista.dart').writeAsStringSync(r"""
import 'package:flutter/material.dart';

class ListaSolta extends StatelessWidget {
  const ListaSolta({super.key});

  @override
  Widget build(BuildContext context) => ListView(children: const [Text('a'), Text('b')]);
}

class Anulavel extends StatelessWidget {
  const Anulavel({super.key, this.largura});
  final double? largura;

  @override
  Widget build(BuildContext context) => SizedBox(width: largura, child: const Text('n'));
}

class Conta extends StatelessWidget {
  const Conta({super.key, this.largura = 50});
  final double largura;

  @override
  Widget build(BuildContext context) => SizedBox(width: largura * 2, child: const Text('c'));
}

class NaoLista extends StatelessWidget {
  const NaoLista({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(height: 40, child: Text('ListView'));
}

class Caixa extends StatelessWidget {
  const Caixa({super.key, this.largura = 90});
  final double largura;

  @override
  Widget build(BuildContext context) => Container(width: largura, child: const Row(children: [Text('c')]));
}
""");
    // (a forma do StatePill do padroes: um Container com cor e um texto, que no Flutter encolhe ao texto;
    // no cartão ficava com 360 (ou o texto com 300) e os testes da pílula falhavam, o completo do degrau 3)
    File('$root/lib/pilula.dart').writeAsStringSync(r"""
import 'package:flutter/material.dart';

class Pilula extends StatelessWidget {
  const Pilula({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(12)),
    child: Text(label),
  );
}
""");
    File('$root/lib/prefixo.dart').writeAsStringSync(r"""
import 'package:flutter/material.dart' as m;

class ComPrefixo extends m.StatelessWidget {
  const ComPrefixo({super.key});

  @override
  m.Widget build(m.BuildContext context) => const m.Text('X');
}
""");
    final screen = File('$root/lib/screen.dart')
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'campos.dart';
import 'celula.dart';
import 'grelha.dart';
import 'lista.dart';
import 'pilula.dart';
import 'prefixo.dart';
import 'roda.dart';

class CamposScreen extends StatelessWidget {
  const CamposScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      const Etiqueta(), const Rotulo(texto: 'Olá'), const UsaPrivado(), const Ciclo(),
      const Generico<int>(), const Nomeado.erro(), const ComValor(), const Roda(), const ComPrefixo(),
      const Celula('12,50'),
      const Grelha(), const ListaSolta(), const Caixa(), const Anulavel(), const Conta(), const NaoLista(), const Pilula(label: 'ativo'),
    ]),
  );
}
""");
    final resolved = await resolveTypes(screen.path);
    final r = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: resolved);
    // (os widgets de fora nunca passam a ecrãs)
    expect(r.screens.map((s) => s.className), ['CamposScreen']);
    final s = r.screens.single;
    String hostsOf(String type) => [
      for (final t in s.todos)
        if (t.contains('código original: `const $type(') || t.contains('código original: `$type(')) t,
    ].join();
    // sem argumentos: no lugar
    expect(s.form.descendants.where((c) => c.props['Caption'] == 'Fixo'), hasLength(1));
    expect(hostsOf('Etiqueta'), isEmpty);
    // com argumentos: o cartão em código, como os do mesmo ficheiro
    expect(hostsOf('Rotulo'), isEmpty);
    expect(s.code, contains("Rotulo"));
    // com um nome privado do ficheiro dele: fica como estava (o formulário não o vê)
    expect(s.form.descendants.where((c) => c.props['Caption'] == 'P'), isEmpty);
    // o ciclo não prende (a conversão acaba)
    expect(s.form, isNotNull);
    // (a revisão: com dúvida fica como hoje) genérico, construtor com nome, campo com valor inicial,
    // um ficheiro com imports com prefixo
    expect(resolved.externalWidgets.keys, isNot(anyOf(contains('Generico'), contains('Nomeado'), contains('ComValor'))));
    expect(resolved.externalWidgets.keys, isNot(contains('ComPrefixo')));
    // uma medida (width, height…) que vem de um campo: o cartão não a leva, fica como hoje
    // (o degrau 8: o SizedBox(width: campo) com um texto leva a largura ao texto, no cartão)
    expect(resolved.externalWidgets.keys, contains('Celula'));
    expect(s.code, contains('.width = (largura).toDouble();'));
    expect(resolved.externalWidgets.keys, isNot(contains('Caixa')), reason: 'outra caixa com a largura de um campo');
    // uma lista que rola: fica no host pela causa D, com ou sem a classe de fora; fica como hoje
    expect(resolved.externalWidgets.keys, isNot(contains('Grelha')));
    expect(resolved.externalWidgets.keys, contains('ListaSolta'), reason: 'uma lista solta converte-se (o degrau 8)');
    // (a revisão do degrau 8: a guarda aceita só o que o conversor trata; um texto com o nome de uma lista não é lista)
    expect(resolved.externalWidgets.keys, isNot(anyOf(contains('Anulavel'), contains('Conta'))));
    expect(resolved.externalWidgets.keys, contains('NaoLista'));
    // uma pílula (Container com um texto, sem largura): fica como hoje
    expect(resolved.externalWidgets.keys, isNot(contains('Pilula')));
    // os imports dart: do outro ficheiro vão com ele (o pi do dart:math)
    expect(resolved.externalWidgets['Roda']?.$2, contains("import 'dart:math';"));
    // Sem o pub get, o de hoje.
    final hoje = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart').screens.single;
    expect(hoje.form.descendants.where((c) => c.props['Caption'] == 'Fixo'), isEmpty);
  });

  test('a gaveta passada noutro ficheiro (m4-importador-1-1-21, fatia 3; m4-importador-1-1-13: o platform_design)', () async {
    final root = await _flutterPackage('gaveta_app');
    File('$root/lib/news.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';

class NewsTab extends StatelessWidget {
  const NewsTab({super.key});

  @override
  Widget build(BuildContext context) => const Text('Notícias');
}
""");
    // (um ficheiro que o ecrã e o main.dart importam os dois, como o widgets.dart do platform_design)
    File('$root/lib/widgets.dart').writeAsStringSync("const kTitulo = 'Canções';\n");
    File('$root/lib/main.dart').writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'news.dart';
import 'songs.dart';
import 'widgets.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(home: SongsTab(androidDrawer: _AndroidDrawer()));
}

class _AndroidDrawer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(children: [
        ListTile(
          title: const Text('Notícias'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NewsTab())),
        ),
        const ListTile(title: Text('Perfil')),
      ]),
    );
  }
}
""");
    final screen = File('$root/lib/songs.dart')
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'widgets.dart';

class SongsTab extends StatefulWidget {
  const SongsTab({super.key, this.androidDrawer});

  final Widget? androidDrawer;

  @override
  State<SongsTab> createState() => _SongsTabState();
}

class _SongsTabState extends State<SongsTab> {
  @override
  Widget build(BuildContext context) => Scaffold(
    drawer: widget.androidDrawer,
    body: const Text('Canções'),
  );
}
""");
    final resolved = await resolveTypes(screen.path);
    final s = importFlutterSource(screen.readAsStringSync(), sourceImport: '../songs.dart', resolved: resolved).screens.single;
    final drawer = s.form.descendants.where((c) => c.type == 'TDrawer').toList();
    expect(drawer, hasLength(1), reason: 'a gaveta vem do main.dart, pelo construtor do ecrã');
    expect(drawer.single.descendants.where((c) => c.type == 'TListTile'), hasLength(2));
    expect(s.todos.where((t) => t.contains('drawer')), isEmpty);
    // (o onTap abre o NewsTab, que o songs.dart não importa: o import vem com o valor)
    expect(s.code, contains("import 'package:gaveta_app/news.dart';"));
    // (um ficheiro que o ecrã já importa não volta com outro caminho: o "Duplicate import" do
    // form_songs_tab, no completo de 82805e9)
    expect(RegExp(r"import '[^']*widgets\.dart'").allMatches(s.code), hasLength(1), reason: s.code.split('class ').first);
    // Sem o pub get, o de hoje: a nota fica.
    final hoje = importFlutterSource(screen.readAsStringSync(), sourceImport: '../songs.dart').screens.single;
    expect(hoje.form.descendants.where((c) => c.type == 'TDrawer'), isEmpty);
    expect(hoje.todos.where((t) => t.contains('drawer')), hasLength(1));
  });

  test('filhos pelo tipo estático (m4-importador-1-1-21): um Matrix4 não é um widget, o Transform fica estruturado', () async {
    final root = await _flutterPackage('filhos_app');
    final screen = File('$root/lib/screen.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';

class RodadoScreen extends StatelessWidget {
  const RodadoScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
    Transform(transform: Matrix4.rotationZ(0.1), child: const Text('Rodado')),
  ]);
}
""");
    final resolved = await resolveTypes(screen.path);
    CompModel host(ResolvedTypes r) => importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: r)
        .screens
        .single
        .form
        .descendants
        .firstWhere((c) => c.type == 'TWidgetHost');
    // (com o tipo, o Matrix4 é só um argumento: o texto vira componente dentro do host)
    expect(host(resolved).descendants.any((c) => c.props['Caption'] == 'Rodado'), isTrue);
    // Sem o pub get, o de hoje: o Matrix4 passa por widget e o host fica opaco.
    expect(host(ResolvedTypes.empty).children, isEmpty);
  });

  test('widgets pelo elemento (m4-importador-1-1-21): o import com prefixo e a subclasse sem build', () async {
    final root = await _flutterPackage('widgets_app');
    final screen = File('$root/lib/screen.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart' as m;
import 'package:flutter/material.dart' show StatelessWidget, BuildContext, Widget;

class CartaoApp extends m.Card {
  const CartaoApp({super.key, super.child});
}

class Secao extends StatelessWidget {
  const Secao({super.key});

  @override
  Widget build(BuildContext context) => const m.Text('Secção');
}

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) => m.Scaffold(
    appBar: m.AppBar(title: const m.Text('Perfil')),
    body: m.Column(children: [
      const m.Text('Nome'),
      const CartaoApp(child: m.Text('Dentro do cartão')),
      const Secao(),
    ]),
  );
}
""");
    final resolved = await resolveTypes(screen.path);
    expect(resolved.isEmpty, isFalse);
    final r = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: resolved);
    final s = r.screens.firstWhere((x) => x.className == 'PerfilScreen');
    expect(s.form.props['TitleBar'], isTrue, reason: 'm.Scaffold com m.AppBar é a página com barra');
    expect(s.form.props['Caption'], 'Perfil');
    final captions = s.form.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Caption']).toList();
    expect(captions, contains('Nome'));
    // (a subclasse não herda a regra do pai, ponto 5.2 do parecer de 08/12 e a regressão da E2: com
    // dúvida fica como estava. Sem a regra do Card não há cartão.)
    expect(s.form.descendants.where((c) => c.props['Elevation'] != null), isEmpty);
  });

  test('o host de ramos não parte um ramo com uma lista que rola, e um sliver fica numa lista (curto do degrau 1)',
      () async {
    // (as formas do FormRail do padroes e do material_3_demo: o ConstrainedBox dava a altura à GridView
    // e o ramo num painel deixava-a sem limite, "Vertical viewport was given unbounded height"; e a do
    // FormWidgets do cupertino_gallery: um sliver num host de ramos ficava numa caixa, "expected a child
    // of type RenderBox")
    final root = await _flutterPackage('ramos_rolar');
    final screen = File('$root/lib/screen.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class GrelhaScreen extends StatelessWidget {
  const GrelhaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      const Text('Grelha'),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 150),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: GridView.count(crossAxisCount: 3, children: List.generate(6, (i) => Text('$i'))),
        ),
      ),
    ]),
  );
}

class GaleriaScreen extends StatelessWidget {
  const GaleriaScreen({super.key});

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: CustomScrollView(slivers: <Widget>[
      CupertinoSliverNavigationBar(largeTitle: Text('Galeria')),
      SliverFillRemaining(child: ListView(children: const [Text('A'), Text('B')])),
    ]),
  );
}
""");
    final resolved = await resolveTypes(screen.path);
    final screens = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: resolved)
        .screens;
    final grelha = screens.singleWhere((s) => s.className == 'GrelhaScreen');
    expect(grelha.form.descendants.where((c) => c.props['Slot'] != null), isEmpty,
        reason: 'o ConstrainedBox com a GridView fica inteiro no host');
    final galeria = screens.singleWhere((s) => s.className == 'GaleriaScreen');
    final barra = RegExp(r'(\w+)\.builder = \(context\) => (.*CupertinoSliverNavigationBar\(.*)').firstMatch(galeria.code);
    if (barra != null) {
      expect(barra[2], contains('CustomScrollView(shrinkWrap: true'), reason: 'o sliver vai numa lista, não numa caixa');
    }
  });

  test('o host estruturado de vários ramos (peça 2 do parecer, fatia 3): os argumentos-widget pelo tipo declarado', () async {
    final root = await _flutterPackage('ramos_app');
    File('$root/lib/molduras.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';

class CartaoDuplo extends StatelessWidget {
  const CartaoDuplo({super.key, required this.cabecalho, this.corpo, this.acoes = const [], this.cor});
  final Widget cabecalho;
  final Widget? corpo;
  final List<Widget> acoes;
  final Color? cor;

  @override
  Widget build(BuildContext context) => Card(color: cor, child: Column(children: [cabecalho, ?corpo, ...acoes]));
}

class PainelButton extends StatelessWidget {
  const PainelButton({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle(style: const TextStyle(fontSize: 20), child: child);
}
""");
    final screen = File('$root/lib/screen.dart')
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';
import 'molduras.dart';

class RamosScreen extends StatelessWidget {
  const RamosScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
    CartaoDuplo(
      cor: Colors.red,
      cabecalho: Row(children: [Text('Título')]),
      corpo: Column(children: [Text('Corpo')]),
      acoes: [Container(child: Text('Ok'))],
    ),
    CartaoDuplo(cabecalho: Text('Folha')),
    PainelButton(child: Column(children: [Text('Estilo')])),
  ]);
}
""");
    final src = screen.readAsStringSync();
    final resolved = await resolveTypes(screen.path);
    final s = importFlutterSource(src, sourceImport: '../screen.dart', resolved: resolved).screens.single;
    final hosts = s.form.descendants.where((c) => c.type == 'TWidgetHost').toList();
    final duplo = hosts.firstWhere((h) => h.children.isNotEmpty);
    expect(duplo.children.map((c) => c.props['Slot']), ['cabecalho', 'corpo', 'acoes[]']);
    // (PORTÃO 8b1321a: sem a lista Slots no host, o codegen recusava cada filho com um ramo)
    expect(duplo.props['Slots'], ['cabecalho', 'corpo', 'acoes[]']);
    expect(hostSlotProblems(duplo), isEmpty);
    expect(duplo.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Caption']), ['Título', 'Corpo', 'Ok']);
    // (um widget que não passa o estilo: os ramos ficam com a letra deles, sem ParentFont)
    expect(s.form.descendants.where((c) => c.props['ParentFont'] != null), isEmpty);
    expect(s.code, contains(".buildSlot(context, 'cabecalho')!"), reason: 'o Widget obrigatório');
    expect(s.code, contains(".buildSlot(context, 'corpo')"));
    expect(s.code, contains(".buildSlotList(context, 'acoes')"));
    expect(s.code, contains('cor: Colors.red'), reason: 'os argumentos que não são ramos ficam no código');
    // (um texto solto num ramo perdia o estilo que o widget de fora lhe desse: fica no código)
    expect(s.code, contains("CartaoDuplo(cabecalho: Text('Folha'))"));
    // (um widget que passa o estilo do texto aos filhos nunca dá ramos: o TLabel não o herdaria)
    expect(s.form.descendants.where((c) => c.props['Slot'] == 'child'), isEmpty);
    expect(s.todos.where((t) => t.contains('`PainelButton`') && t.contains('ramos')), isEmpty);
    // Sem o pub get, o de hoje: tudo opaco.
    final hoje = importFlutterSource(src, sourceImport: '../screen.dart').screens.single;
    expect(hoje.form.descendants.where((c) => c.type == 'TWidgetHost' && c.children.isNotEmpty), isEmpty);
  });

  test('os ramos dos widgets que passam o estilo levam ParentFont (DECISÃO do Líder de 08/12)', () async {
    final root = await _flutterPackage('estilo_app');
    final screen = File('$root/lib/screen.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/cupertino.dart';

class EstiloScreen extends StatelessWidget {
  const EstiloScreen({super.key});

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: Column(children: [
      const Text('Solto'),
      CupertinoButton(child: const Text('Enabled'), onPressed: () {}),
      CupertinoListTile(
        title: Text('Title'),
        subtitle: Text('Subtitle'),
        leading: Icon(CupertinoIcons.info),
        trailing: CupertinoSwitch(value: true, onChanged: null),
      ),
      CupertinoButton(onPressed: null, child: Text('Catorze', style: TextStyle(fontSize: 14))),
      CupertinoButton(onPressed: null, child: Text('Tema', style: CupertinoTheme.of(context).textTheme.textStyle)),
      CupertinoButton(onPressed: null, child: Row(children: [Icon(CupertinoIcons.add), Text('Mais')])),
      CupertinoButton(onPressed: null, child: Column(children: [CupertinoSwitch(value: true, onChanged: null)])),
    ]),
  );
}
""");
    final resolved = await resolveTypes(screen.path);
    final s = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: resolved)
        .screens
        .single;
    CompModel? byCaption(String t) => s.form.descendants.where((c) => c.props['Caption'] == t).firstOrNull;
    // 1) o botão só com um Text: passa inteiro a TButton bsCupertino (fase 2, 10/12), sem a letra do iOS
    // por cima (17, preto): a letra é a do CupertinoButton que o runtime desenha
    final enabled = byCaption('Enabled')!;
    expect(enabled.type, 'TButton');
    expect(enabled.props['Style'], 'bsCupertino');
    expect(enabled.props.containsKey('Font.Size'), isFalse, reason: 'a letra vem do botão');
    expect(enabled.props.containsKey('Font.Color'), isFalse, reason: 'a cor vem do botão');
    // 2) a linha: o título, o subtítulo e o ícone em ramos com ParentFont; o switch fica no código
    for (final t in ['Title', 'Subtitle']) {
      expect(byCaption(t)!.props['ParentFont'], isTrue, reason: t);
      // (nem a família do iOS: vem da linha; m4-importador-1-3-17)
      expect(byCaption(t)!.props.containsKey('Font.Name'), isFalse, reason: t);
    }
    final icons = s.form.descendants.where((c) => c.type == 'TIcon').toList();
    expect(icons, isNotEmpty);
    expect(icons.every((c) => c.props['ParentFont'] == true), isTrue);
    expect(s.code, contains('trailing: CupertinoSwitch('));
    // 3) com dúvida fica no código: um tamanho igual à omissão (14), que o ParentFont não força, e
    // um estilo que não é um TextStyle escrito
    expect(byCaption('Catorze'), isNull);
    expect(byCaption('Tema'), isNull);
    // 4) uma linha só com um ícone e um texto: ramo, os dois com ParentFont
    expect(byCaption('Mais')!.props['ParentFont'], isTrue);
    // 5) um ramo com outra coisa que não texto, ícone ou layout: fica no código
    expect(s.code, contains('child: Column(children: [CupertinoSwitch('));
    // 6) fora dos ramos, nunca: o texto solto da página continua com a letra do iOS
    final solto = byCaption('Solto')!;
    expect(solto.props['ParentFont'], isNull);
    expect(solto.props['Font.Size'], 17);
    expect(solto.props['Font.Name'], 'CupertinoSystemText', reason: 'a família do iOS (m4-importador-1-3-17)');
    // (as notas "mostra o código original" dos botões e da linha que abriram saem)
    expect(s.todos.where((t) => t.contains('código original') && t.contains("Text('Enabled')")), isEmpty);
    expect(s.todos.where((t) => t.contains('`CupertinoButton`') && t.contains('`child` foram convertidos')), isNotEmpty);
  });

  test('ParentFont: só abre com a letra que ele representa (pares mínimos; revisão do lote)', () async {
    final root = await _flutterPackage('estilo_pares');
    String botao(String child) => 'CupertinoButton(onPressed: null, child: $child),';
    final screen = File('$root/lib/screen.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync("""
import 'dart:ui' as ui;
import 'package:flutter/cupertino.dart';

const kTam = 20.0;

class ParesScreen extends StatelessWidget {
  const ParesScreen({super.key});

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: Column(children: [
      ${botao("Text('Simples')")}
      ${botao("Text('Grande', style: TextStyle(fontSize: 20, height: 1.2, fontWeight: FontWeight.bold))")}
      ${botao("Text('Catorze', style: TextStyle(fontSize: 14))")}
      ${botao("Text('Catorze0', style: TextStyle(fontSize: 14.0))")}
      ${botao("Text('Normal', style: TextStyle(fontWeight: ui.FontWeight.w400))")}
      ${botao("Text('SemHerdar', style: TextStyle(inherit: false))")}
      ${botao("Text('Espaco0', style: TextStyle(letterSpacing: 0))")}
      ${botao("Text('Altura', style: TextStyle(height: 1.5))")}
      ${botao("Text('Sublinhado', style: TextStyle(decoration: TextDecoration.underline))")}
      ${botao("Text('Constante', style: TextStyle(fontSize: kTam))")}
      ${botao("Row(children: [Icon(CupertinoIcons.add, size: 30), Text('IconeTrinta')])")}
      ${botao("Row(children: [Icon(CupertinoIcons.add, size: 24), Text('IconeVinte')])")}
      ${botao("Row(children: [Icon(CupertinoIcons.add, size: kTam), Text('IconeConst')])")}
      ${botao("Column(children: [if (kTam > 1) Text('ComIf')])")}
    ]),
  );
}
""");
    final resolved = await resolveTypes(screen.path);
    final s = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screen.dart', resolved: resolved)
        .screens
        .single;
    CompModel? byCaption(String t) => s.form.descendants.where((c) => c.props['Caption'] == t).firstOrNull;
    // abrem: sem estilo, e com um estilo que o ParentFont representa (o que está escrito manda)
    for (final t in ['Grande', 'IconeTrinta']) {
      expect(byCaption(t)?.props['ParentFont'], isTrue, reason: t);
    }
    // (um Text simples já não fica no host: o botão inteiro passa a TButton bsCupertino; fase 2, 10/12)
    expect(byCaption('Simples')?.type, 'TButton');
    expect(byCaption('Simples')?.props['Style'], 'bsCupertino');
    expect(byCaption('Grande')!.props['Font.Size'], 20);
    // ficam no código: valores iguais à omissão, o que o TLabel não representa, e o que não se lê
    for (final t in [
      'Catorze', 'Catorze0', 'Normal', 'SemHerdar', 'Espaco0', 'Altura', 'Sublinhado', 'Constante', //
      'IconeVinte', 'IconeConst', 'ComIf',
    ]) {
      expect(byCaption(t), isNull, reason: t);
      expect(s.code, contains("'$t'"), reason: t);
    }
  });

  test('o caso 5.8 do parecer (m4-importador-1-1-21): prefixo, subclasse do Text e espaçamento calculado', () async {
    final root = await _flutterPackage('padroes_resolvido');
    for (final f in ['screens/resolvido.dart', 'widgets/medidas_resolvido.dart']) {
      File('$root/lib/$f')
        ..createSync(recursive: true)
        ..writeAsStringSync(File('tool/banco/padroes/lib/$f').readAsStringSync());
    }
    final screen = File('$root/lib/screens/resolvido.dart');
    final resolved = await resolveTypes(screen.path);
    final r = importFlutterSource(screen.readAsStringSync(), sourceImport: '../screens/resolvido.dart', resolved: resolved);
    for (final (cls, sufixo) in [('ResolvedDemo', ''), ('ResolvedDemoFora', ' fora')]) {
      final s = r.screens.firstWhere((x) => x.className == cls);
      final captions = s.form.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Caption']).toList();
      expect(captions, contains('Nativo$sufixo'), reason: '$cls: o m.Text reconhecido apesar do prefixo');
      expect(captions, isNot(contains('Subclasse$sufixo')), reason: '$cls: o CustomText não recebe a regra do Text');
      expect(s.form.descendants.any((c) => c.props['Padding'] == 16), isTrue, reason: '$cls: o spacing (base * 2) vale 16');
    }
  });

  test('um ecrã por uma base que lhe dá membros fica de fora, com o porquê (a regressão da E2: o ref do Riverpod)', () async {
    final root = await _flutterPackage('padroes_base');
    Future<FlutterImportResult> importa(String nome) async {
      final screen = File('$root/lib/screens/$nome')
        ..createSync(recursive: true)
        ..writeAsStringSync(File('tool/banco/padroes/lib/screens/$nome').readAsStringSync());
      final resolved = await resolveTypes(screen.path);
      return importFlutterSource(screen.readAsStringSync(), sourceImport: '../screens/$nome', resolved: resolved);
    }

    final r = await importa('base_com_membros.dart');
    final names = r.screens.map((s) => s.className).toList();
    expect(names, contains('EcraSimples'), reason: 'uma base sem nada continua a dar um ecrã');
    expect(names, isNot(contains('EcraComServico')), reason: 'o build lê o servico da base: o formulário não o tem');
    expect(r.warnings.where((w) => w.contains('EcraComServico') && w.contains('servico')), hasLength(1));
    for (final s in r.screens) {
      expect(s.code, isNot(contains('servico')), reason: '${s.className}: nada que o formulário não tenha');
      // (sem notas que só existam por causa da forma do caso reduzido)
      expect(s.todos, isEmpty, reason: '${s.className}: ${s.todos}');
    }
    final dois = await importa('base_build_dois.dart');
    expect(dois.screens.map((s) => s.className), isNot(contains('EcraComDois')), reason: 'o build recebe mais do que o context');
    expect(dois.warnings.where((w) => w.contains('EcraComDois')), hasLength(1));
    for (final s in dois.screens) {
      expect(s.code, isNot(contains("'extra'")), reason: '${s.className}: o molde da base não chama o build de dois');
      expect(s.todos, isEmpty, reason: '${s.className}: ${s.todos}');
    }
  });

  test('o tipo declarado do parâmetro de cada argumento (m4-importador-1-1-21, ponto 5.3 do parecer)', () async {
    final root = await _flutterPackage('slots_app');
    final screen = File('$root/lib/screen.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';

class SlotsScreen extends StatelessWidget {
  const SlotsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('T')),
    body: ListView(children: [
      Builder(builder: (context) => const Text('b')),
      Transform(transform: Matrix4.identity(), child: const SizedBox()),
    ]),
  );
}
""");
    final src = screen.readAsStringSync();
    final resolved = await resolveTypes(screen.path);
    String? slot(String arg) {
      final i = src.indexOf(arg);
      final e = src.indexOf(RegExp(r'[,)]\s*(\n|\)|[A-Za-z])'), i);
      return resolved.slots.entries.where((x) => x.key.startsWith('$i:')).map((x) => x.value).firstOrNull ?? 'nada@$i:$e';
    }

    expect(slot('AppBar(title'), 'preferredSize', reason: 'o appBar é um PreferredSizeWidget?');
    expect(slot("const Text('T')"), 'widget?');
    expect(slot('ListView(children'), 'widget?', reason: 'o body');
    expect(slot('[\n      Builder'), 'widgets');
    expect(slot('(context) =>'), 'builder');
    expect(slot('Matrix4.identity()'), 'nenhum');
    expect(slot('const SizedBox()'), 'widget?');
  });

  test('v11: Scaffold interior enche, pílulas encolhem, chave das listas com o que o item lê', () {
    const src = r"""
import 'package:flutter/material.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key, required this.items});
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().toIso8601String();
    return DefaultTabController(
      length: 1,
      child: Scaffold(
        appBar: AppBar(title: const Text('Avisos')),
        body: Column(children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(12)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.push_pin), const Text('Fixado')]),
            ),
          ]),
          for (final it in items) _Item(text: it, today: today),
        ]),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.text, required this.today});
  final String text;
  final String today;
  @override
  Widget build(BuildContext context) => Text('$text · $today');
}
""";
    final s = importFlutterSource(src, sourceImport: '../n.dart').screens.single;
    // 1) O corpo do Scaffold interior é alClient (enche o que fica abaixo do título).
    final page = s.form.children.single;
    expect(page.children.length, 2, reason: 'título + corpo');
    expect(page.children.last.prop('Align'), 'alClient');
    // 2) A pílula é a própria linha, com o padding e a cor (sem uma coluna de 360 à volta).
    final all = <CompModel>[];
    void walk(CompModel m) {
      all.add(m);
      m.children.forEach(walk);
    }

    walk(s.form);
    final pill = all.firstWhere((c) => c.children.any((k) => k.type == 'TIcon'));
    expect(pill.prop('Direction'), 'fdRow');
    expect(pill.prop('BorderRadius'), 12);
    expect(all.where((c) => c.name.startsWith('Box')), isEmpty, reason: 'sem caixa à volta da linha');
    // 3) A lista refaz-se quando os itens ou o `today` mudam (não a cada atualização).
    expect(s.code, contains('_put(listaItems, [for (final it in items) it, today], () => [for (final it in items) '));
  });

  test('v12: Flexible numa linha, hosts com a largura do conteúdo, idioma, chave dos dados de origem, ! nos hosts', () {
    const src = r"""
import 'package:flutter/material.dart';

class ChurchScreen extends StatelessWidget {
  const ChurchScreen({super.key, required this.contacts, required this.lang});
  final List<String> contacts;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final resolved = [for (final c in contacts) (c, Uri.parse(c))];
    return Column(children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.push_pin),
        Flexible(child: Text('Fixado $lang')),
      ]),
      Wrap(children: [const Chip(label: Text('Geral')), _Pill(text: lang)]),
      for (final entry in resolved) _Contact(entry: entry),
      _Meta(when: lang.isEmpty ? null : lang),
    ]);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Text(text);
}

class _Contact extends StatelessWidget {
  const _Contact({required this.entry});
  final (String, Uri) entry;
  @override
  Widget build(BuildContext context) => Text(entry.$1);
}

class _Meta extends StatelessWidget {
  const _Meta({required this.when});
  final String? when;
  @override
  Widget build(BuildContext context) => Column(children: [
    if (when != null) OtherFileMetaLine(icon: Icons.event, text: when),
  ]);
}

""";
    final s = importFlutterSource(src, sourceImport: '../c.dart').screens.single;
    final all = <CompModel>[];
    void walk(CompModel m) {
      all.add(m);
      m.children.forEach(walk);
    }

    walk(s.form);
    // 1) O Text do Flexible numa linha é um TLabel AutoSize (não alClient: não estica a linha).
    final fix = all.firstWhere((c) => c.name == 'LabelLang');
    expect(fix.props['Align'], isNot('alClient'));
    expect(fix.prop('AutoSize'), true);
    // 2) Numa Wrap/linha, os hosts ficam com a largura do conteúdo.
    final hosts = all.where((c) => c.type == 'TWidgetHost' && c.parent?.prop('Direction') == 'fdRow');
    for (final h in hosts) {
      expect(h.props['ContentWidth'], true, reason: h.name);
    }
    // 3) A língua da interface refaz os textos.
    expect(s.form.events['OnLocaleChange'], 'formLocaleChange');
    expect(s.code, contains('void formLocaleChange(TComponent sender) => _updateTexts();'));
    // 4) A chave da lista é a coleção de origem (os registos com Uri são novos a cada vez).
    expect(s.code, contains('[for (final k in contacts) k'));
    expect(s.code, isNot(contains('[for (final entry in resolved) entry')));
    // 5) O builder do host é uma closure fora do if: o parâmetro anulável do cartão leva !.
    expect(s.code, contains('text: when!'));
  });

  test('promoteFieldConditions: campos anuláveis em &&, ||, ternários e ifs; locais ficam', () {
    const code = """
class X {
  List<int>? hits;
  Uri? uri;
  void a() {
    final v = hits != null && hits.isEmpty;
    final w = hits == null || hits.isEmpty;
    final n = uri == null ? 0 : uri.port;
    if (uri != null) print(uri.host);
  }
  void b(List<int>? hits) {
    final v = hits != null && hits.isEmpty;
  }
}
""";
    final out = promoteFieldConditions(code, {'hits', 'uri'});
    expect(out, contains('hits != null && hits!.isEmpty'));
    expect(out, contains('hits == null || hits!.isEmpty'));
    expect(out, contains('uri == null ? 0 : uri!.port'));
    expect(out, contains('if (uri != null) print(uri!.host);'));
    // O parâmetro hits do b() tapa o campo: o Dart promove-o sozinho.
    expect(out, contains('void b(List<int>? hits) {\n    final v = hits != null && hits.isEmpty;'));
  });

  test('bangIdentifiers: leituras levam !; textos, parâmetros com o mesmo nome e atribuições não', () {
    const code = r"""go(book.author, onTap: (book) { open('/books/book/${book.id}'); });
label.caption = 'Livro: $book';
book = other;
if (book != null && book?.id == 1) print(book ?? 0);""";
    final out = bangIdentifiers(code, {'book'})!;
    expect(out, contains('go(book!.author, onTap: (book) { open(\'/books/book/\${book.id}\'); });'));
    expect(out, contains(r"'Livro: $book'"));
    expect(out, contains('book = other;'));
    expect(out, contains('if (book != null && book?.id == 1) print(book ?? 0);'));
  });

  test(
    'v13/v14: chave das listas por índice, por for/add e por objeto derivado; Card com Padding dentro de InkWell',
    () {
      const src = r"""
import 'package:flutter/material.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key, required this.items, required this.cfg});
  final List<String> items;
  final List<int> cfg;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().toIso8601String();
    final contacts = <(int, Uri)>[];
    for (final c in cfg) {
      if (c < 0) continue;
      contacts.add((c, Uri.parse('tel:$c')));
    }
    if (items.isEmpty) return const Text('vazio');
    final groups = groupItems(items, today);
    return Column(children: [
      SizedBox(height: 300, child: ListView.builder(itemCount: groups.current.length, itemBuilder: (context, i) => Text('${groups.current[i]} $today'))),
      for (final entry in contacts) Text('${entry.$1}'),
      Card(child: InkWell(onTap: () {}, child: Padding(padding: const EdgeInsets.all(18), child: Text(today)))),
    ]);
  }
}

({List<String> current, List<String> previous}) groupItems(List<String> items, String today) =>
    (current: [...items], previous: <String>[]);
""";
      final s = importFlutterSource(src, sourceImport: '../n.dart').screens.single;
      // groups = groupItems(items, today) é um objeto novo a cada vez: a chave são os argumentos.
      // (o ListView.builder é um TItemList, que se refaz a cada _updateTexts: m4-importador-1-1-15)
      expect(s.code, contains('itemCount = groups.current.length;'));
      expect(s.code, contains('.refresh();'));
      expect(s.code, contains('[for (final k in cfg) k]'));
      final all = <CompModel>[];
      void walk(CompModel m) {
        all.add(m);
        m.children.forEach(walk);
      }

      walk(s.form);
      final card = all.firstWhere((c) => c.prop('BorderRadius') == 12 && c.props.containsKey('Elevation'));
      expect(card.prop('Padding'), 0, reason: 'o Padding do filho já dá o espaço');
    },
  );
}

/// Um pacote temporário [name] que resolve o Flutter: o package_config do studio (que já o tem),
/// com a app no lugar dele. Devolve a pasta (apagada no fim do teste).
Future<String> _flutterPackage(String name) async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_$name');
  addTearDown(() => tmp.delete(recursive: true));
  final root = tmp.path;
  File('$root/pubspec.yaml').writeAsStringSync('name: $name\nenvironment:\n  sdk: ^3.7.0\n');
  final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
  final packages = [
    for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
      if (p['name'] != 'dartrad_studio') p,
    {'name': name, 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
  ];
  File('$root/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({'configVersion': 2, 'packages': packages}));
  return root;
}
