// "Pré-visualizar com dados de desenho" no IDE (1-1-20, fatia 2): abre o formulário ativo com o
// dartrad_design/dados.dart, só por ação explícita e com as três exigências da revisão de segurança:
// confiança por projeto (com o hash do ficheiro), um processo sem shell e com ambiente limpo, e o
// detetor de imports antes. Sem o ficheiro, ou com ele a não servir, o IDE fica como hoje, com aviso.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _FakeTool extends FlutterTool {
  _FakeTool() : super('flutter');

  ({String cwd, String device, String target, Map<String, String> env})? preview;

  @override
  Future<void> startPreview(
    String cwd,
    String device,
    String target,
    Map<String, String> env,
    LineSink onLine,
    void Function(int code) onExit, {
    Duration limit = const Duration(minutes: 30),
  }) async {
    preview = (cwd: cwd, device: device, target: target, env: env);
  }
}

const _dados = '''
import 'package:flutter/widgets.dart';

Widget envolver(Widget app) => app;

final amostras = <String, Object? Function()>{
  'Form1.nome': () => 'Ana',
};
''';

void main() {
  late Directory dir;
  late Directory perfil;
  late String store;
  late _FakeTool tool;
  late StudioController ctl;
  late List<String> mostrados;

  StudioController abre(String path) {
    final c = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: tool);
    c.loadInMemory(RadProject(dir: path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1').replaceFirst('{\n}', '{\n  late String nome;\n}')),
    ]);
    return c;
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('dartrad_pre');
    perfil = Directory.systemTemp.createTempSync('dartrad_perfil');
    store = p.join(perfil.path, 'confianca.json');
    tool = _FakeTool();
    ctl = abre(dir.path);
    mostrados = [];
    // A pré-visualização compila e corre o projeto inteiro, não só o dados.dart: também pede a marca de execução
    // (o aviso de confiança). Aqui o utilizador diz que sim, com a loja no perfil temporário.
    ctl.executionTrustStore = p.join(perfil.path, 'execucao.json');
    ctl.confirmExecutionTrust = (report, action) async => true;
  });
  tearDown(() {
    dir.deleteSync(recursive: true);
    perfil.deleteSync(recursive: true);
  });

  void dados([String text = _dados]) => File(p.join(dir.path, designDataFile))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  Future<void> pre({bool confia = true}) => ctl.previewDesignData(
    trustStore: store,
    confirmTrust: (src) async {
      mostrados.add(src);
      return confia;
    },
  );

  String ultima() => ctl.messages.last.text;

  test('sem o ficheiro: um aviso a dizer como o criar, e nada corre', () async {
    await pre();
    expect(tool.preview, isNull);
    expect(ultima(), contains('Criar dados de desenho'));
  });

  test('um ficheiro que não compila ou sem envolver: avisos, e nada corre', () async {
    dados('// só um comentário');
    await pre();
    expect(tool.preview, isNull);
    expect(ctl.messages.map((m) => m.text), contains(contains('envolver')));
  });

  test('a app importa o dartrad_design: recusa, e nem pede confiança', () async {
    dados();
    File(p.join(dir.path, 'lib', 'espia.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync("import '../dartrad_design/dados.dart';\n");
    await pre();
    expect(tool.preview, isNull);
    expect(mostrados, isEmpty);
    expect(ultima(), contains('espia.dart'));
  });

  test('sem confiança: mostra o ficheiro e, se o utilizador recusar, nada corre', () async {
    dados();
    await pre(confia: false);
    expect(mostrados, [_dados]);
    expect(tool.preview, isNull);
    expect(trustedDesignData(dir.path, store: store), isFalse);
  });

  test('com confiança: corre o main de pré-visualização, sem os segredos do ambiente', () async {
    dados();
    await pre();
    final run = tool.preview!;
    expect(run.cwd, dir.path);
    expect(run.target, designPreviewPath(dir.path));
    expect(File(run.target).readAsStringSync(), contains("form.nome = _amostra('Form1.nome');"));
    expect(p.isWithin(p.join(dir.path, 'lib'), run.target), isFalse);
    expect(trustedDesignData(dir.path, store: store), isTrue);
    // A segunda vez já não pergunta.
    tool.preview = null;
    await pre();
    expect(mostrados, hasLength(1));
    expect(tool.preview, isNotNull);
  });

  // +15 no master: a pré-visualização também compila a app para Windows.
  test('no Windows, com plugins e o Modo de programador desligado: explica e não pré-visualiza', () async {
    dados();
    ctl.project!.runDevice = 'windows';
    var help = 0;
    ctl.developerModeNeeded = (_) async => true;
    ctl.developerModeHelp = () async => help++;
    await pre();
    expect(tool.preview, isNull);
    expect(help, 1);
    expect(ultima(), contains('Modo de programador'));
  });

  test('a confiança nos dados não chega: a pré-visualização corre o projeto, por isso pede também a marca de execução', () async {
    dados();
    var perguntas = 0;
    ctl.confirmExecutionTrust = (report, action) async {
      perguntas++;
      expect(action, 'run');
      // A marca pede-se antes de escrever o main de pré-visualização em .dart_tool (que um «Apagar … e executar» apagaria).
      expect(File(designPreviewPath(dir.path)).existsSync(), isFalse);
      return false;
    };
    await pre();
    expect(trustedDesignData(dir.path, store: store), isTrue, reason: 'os dados mereceram confiança');
    expect(perguntas, 1);
    expect(tool.preview, isNull, reason: 'o projeto não tem a marca: nada corre');
  });

  test('o dados.dart mudou: volta a pedir confiança', () async {
    dados();
    await pre();
    dados('$_dados\n// mudou');
    tool.preview = null;
    await pre(confia: false);
    expect(mostrados, hasLength(2));
    expect(tool.preview, isNull);
  });

  test('um caminho de projeto com caracteres do cmd é recusado (o flutter.bat passa pelo cmd)', () async {
    final mau = Directory.systemTemp.createTempSync('dartrad&pre');
    addTearDown(() => mau.deleteSync(recursive: true));
    ctl = abre(mau.path);
    File(p.join(mau.path, designDataFile))
      ..createSync(recursive: true)
      ..writeAsStringSync(_dados);
    await pre();
    expect(tool.preview, isNull);
    expect(mostrados, isEmpty);
  });

  test('o ambiente do processo: só o que o Flutter precisa, sem chaves nem tokens', () {
    final env = designPreviewEnvironment({
      'PATH': r'C:\flutter\bin',
      'Path': r'C:\x',
      'SystemRoot': r'C:\Windows',
      'LOCALAPPDATA': r'C:\u\AppData\Local',
      'PUB_CACHE': r'C:\pub',
      'ANTHROPIC_API_KEY': 'segredo',
      'GITHUB_TOKEN': 'segredo',
      'SUPABASE_KEY': 'segredo',
    });
    expect(env.keys, containsAll(['SYSTEMROOT', 'LOCALAPPDATA', 'PUB_CACHE']));
    expect(env.keys.where((k) => k.toUpperCase() == 'PATH'), ['PATH'], reason: 'uma só, em maiúsculas');
    expect(env.values, isNot(contains('segredo')));
  });

  test('a confiança cobre o resto do dartrad_design e o pubspec: mudar um deles volta a pedir', () async {
    dados();
    File(p.join(dir.path, designDataDir, 'ajuda.dart')).writeAsStringSync('// ajuda');
    await pre();
    expect(mostrados, hasLength(1));
    File(p.join(dir.path, designDataDir, 'ajuda.dart')).writeAsStringSync('// ajuda mudada');
    tool.preview = null;
    await pre(confia: false);
    expect(mostrados, hasLength(2), reason: 'o dados.dart é o mesmo, mas a ajuda.dart mudou');
    expect(tool.preview, isNull);
  });

  test('caracteres invisíveis ou de direção no dados.dart: não se pede confiança', () async {
    dados('$_dados\n// ${String.fromCharCode(0x202E)} escondido');
    await pre();
    expect(mostrados, isEmpty);
    expect(tool.preview, isNull);
  });

  test('caracteres que o cmd interpreta tornam um caminho inseguro', () {
    expect(safeForBatch(r'C:\Projetos\App'), isTrue);
    expect(safeForBatch(r'C:\Projetos\DartRAD Studio\App'), isTrue, reason: 'os espaços vão entre aspas');
    for (final c in ['&', '|', '<', '>', '^', '%', '!', '"', '(', ')', ',', ';', '=', '\n']) {
      expect(safeForBatch('C:\\a${c}b'), isFalse, reason: c);
    }
  });

  test('Esquecer a confiança: a próxima pré-visualização volta a perguntar', () async {
    dados();
    await pre();
    expect(mostrados, hasLength(1));
    expect(ctl.forgetDesignData(trustStore: store), isTrue);
    expect(trustedDesignData(dir.path, store: store), isFalse);
    tool.preview = null;
    await pre(confia: false);
    expect(mostrados, hasLength(2));
    expect(tool.preview, isNull);
    expect(ctl.forgetDesignData(trustStore: store), isFalse, reason: 'já não havia');
  });

  test('Criar dados de desenho: escreve o modelo, e nunca por cima', () async {
    expect(ctl.createDesignData(), isTrue);
    expect(File(p.join(dir.path, designDataFile)).readAsStringSync(), designDataTemplate());
    File(p.join(dir.path, designDataFile)).writeAsStringSync('// meu');
    expect(ctl.createDesignData(), isFalse);
    expect(File(p.join(dir.path, designDataFile)).readAsStringSync(), '// meu');
  });
}
