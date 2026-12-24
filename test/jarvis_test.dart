// Testes do LaLa no IDE: o Ollama falso (a conversa do painel), a biblioteca falsa e, se existir nesta máquina, o
// rag.py verdadeiro do LaLa. A ponte do LaLa completo já não faz parte do IDE (lala-ide-1-4-4/-6).
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/jarvis.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/appdata_isolado.dart' show isOutsideUserProfile;
import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

class FakeLibrary extends JarvisLibrary {
  FakeLibrary() : super(root: '.', scriptSource: '');
  final queries = <String>[];

  @override
  bool get available => true;

  @override
  Future<List<LibraryHit>> search(String query, List<String> libraries, {int count = 5}) async {
    queries.add(query);
    return [
      LibraryHit(
          library: 'Flutter e Dart',
          file: 'dart-docs/src/content/libraries/dart-core.md',
          where: 'linhas 1–50',
          score: 0.04,
          text: 'DateTime.now() returns the current date and time.'),
      LibraryHit(
          library: 'DartRAD Studio',
          file: 'lib/runtime/dartrad.dart',
          where: 'linhas 2400–2450',
          score: 0.03,
          text: "String timeToStr(DateTime t) => '\${_two(t.hour)}:...';"),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeOpenAi api; // o Ollama falso: a conversa do painel não passa por nenhuma ponte (lala-ide-1-3, opção C)
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_jarvis');
    api = FakeOpenAi();
    await api.start();
  });
  tearDown(() async {
    await api.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  (StudioController, Assistant, FakeLibrary) setup() {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'),
        [(root: sampleForm(), code: sampleCode)]);
    final s = AssistantSettings()..storageFile = File('${tmp.path}/a.json');
    final lib = FakeLibrary();
    final a = Assistant(ctl, s, library: lib, lalaOllamaUrl: api.url);
    return (ctl, a, lib);
  }

  test('o Jarvis é o motor padrão', () {
    expect(AssistantSettings().provider, 'jarvis');
    expect(AssistantSettings().libraries, ['Flutter e Dart', 'DartRAD Studio']);
  });

  test('conversa: biblioteca + contexto na última mensagem, histórico curto (direto ao Ollama)', () async {
    const resposta = 'Usa `labelResposta.caption = timeToStr(now());` no OnClick.';
    api.respostas
      ..add(Resposta.sse([texto(resposta), fim('stop')]))
      ..add(Resposta.sse([texto(resposta), fim('stop')]))
      ..add(Resposta.sse([texto('Olá!'), fim('stop')]));
    final (ctl, a, lib) = setup();
    ctl.select(ctl.active!.root.find('BtnCumprimentar'));
    final r = await a.send('Como mostro a hora quando carrego no botão?');
    expect(r, resposta);
    expect(lib.queries.single, contains('TButton'), reason: 'a pesquisa leva o tipo do selecionado');

    final msgs = (api.pedidos.single.corpo!['messages'] as List).cast<Map>();
    expect(msgs.length, 1);
    expect(msgs.single['role'], 'user');
    final texto1 = msgs.single['content'] as String;
    expect(texto1, contains('[Instruções do DartRAD]'));
    expect(texto1, contains('BtnCumprimentar: TButton'));
    expect(texto1, contains('[Código de form1.dart]'));
    expect(texto1, contains('void btnCumprimentarClick(TComponent sender)'));
    expect(texto1, contains('(1) Flutter e Dart · dart-docs/src/content/libraries/dart-core.md (linhas 1–50)'));
    expect(texto1, endsWith('[Pedido]\nComo mostro a hora quando carrego no botão?\n'));
    expect(api.pedidos.single.corpo!.containsKey('tools'), isFalse);

    final kinds = a.items.map((i) => i.kind).toList();
    expect(kinds, [ChatKind.user, ChatKind.tool, ChatKind.assistant]);
    expect(a.items[1].text, 'Pesquisou na biblioteca: 2 trechos');
    expect(a.items[1].detail, contains('lib/runtime/dartrad.dart'));
    expect(a.items.last.text, resposta);
    expect(a.sessionCost, 0, reason: 'o LaLa é local: sem custos');

    // 2.ª pergunta: as anteriores vão sem o contexto grande
    await a.send('E com data também?');
    final m2 = (api.pedidos.last.corpo!['messages'] as List).cast<Map>();
    expect(m2.map((m) => m['role']), ['user', 'assistant', 'user']);
    expect(m2[0]['content'], 'Como mostro a hora quando carrego no botão?');
    expect(m2[1]['content'], resposta);
    expect(m2[2]['content'], contains('[Pedido]\nE com data também?'));

    a.newConversation();
    await a.send('Olá');
    expect((api.pedidos.last.corpo!['messages'] as List).length, 1);
  });

  test('o Claude ganha a ferramenta pesquisar_biblioteca', () async {
    final (_, a, _) = setup();
    final defs = a.tools.definitions(edits: false);
    expect(defs.map((d) => d['name']), contains('pesquisar_biblioteca'));
    final r = await a.tools.run('pesquisar_biblioteca', {'consulta': 'hora atual'});
    expect(r.error, isFalse);
    expect(r.text, contains('## Flutter e Dart · dart-docs/src/content/libraries/dart-core.md'));
    expect(r.text, contains('DateTime.now()'));
  });

  test('VBC SoftSuite: o LaLa na pasta irmã da do DartRAD ganha à de dentro', () {
    final suite = Directory.systemTemp.createTempSync('vbc suite ');
    addTearDown(() => suite.deleteSync(recursive: true));
    final exe = '${suite.path}${Platform.pathSeparator}DartRAD Studio${Platform.pathSeparator}dartrad_studio.exe';
    File('${suite.path}/DartRAD Studio/LaLa/gui/rag.py').createSync(recursive: true);
    expect(AssistantSettings.defaultJarvisRoot(exe), endsWith('DartRAD Studio${Platform.pathSeparator}LaLa'));
    File('${suite.path}/LaLa/gui/rag.py').createSync(recursive: true);
    expect(AssistantSettings.defaultJarvisRoot(exe), '${suite.path}${Platform.pathSeparator}LaLa');
  });

  test('desenvolvimento: a pasta nova ganha; a antiga (C:\\Projetos\\Jarvis) só se a nova não existir', () {
    final exe = '${tmp.path}${Platform.pathSeparator}bin${Platform.pathSeparator}dartrad_studio.exe';
    final dev = '${tmp.path}/dev/LaLa', old = '${tmp.path}/old/Jarvis';
    // Sem literais: a pasta vem da variável ou de uma pasta LaLa/Jarvis acima da pasta atual.
    final cima = '${tmp.path}/cima';
    final atual = '$cima/projeto/worktrees/w';
    Directory(atual).createSync(recursive: true);
    expect(AssistantSettings.devRootPara(const {}, atual), '');
    File('$cima/LaLa/gui/rag.py').createSync(recursive: true);
    File('$cima/Jarvis/gui/rag.py').createSync(recursive: true);
    expect(AssistantSettings.devRootPara(const {}, atual), p.normalize('$cima/LaLa'));
    expect(AssistantSettings.devRootPara(const {}, atual, antiga: true), p.normalize('$cima/Jarvis'));
    expect(AssistantSettings.devRootPara(const {'DARTRAD_LALA_DEV': r'D:\x'}, atual), r'D:\x');
    // isDevRoot num exe release: as duas pastas antigas (pelo SHA-256) são sempre recusadas, em qualquer
    // maiúscula ou barra; uma LaLa qualquer (p. ex. ao lado da pasta atual) nunca o é.
    for (final antiga in [r'C:\Projetos\DartRAD Studio\LaLa', r'c:\projetos\jarvis', 'C:/Projetos/Jarvis']) {
      expect(AssistantSettings.isDevRoot(antiga, release: true), isTrue, reason: antiga);
    }
    expect(AssistantSettings.isDevRoot('$cima/LaLa', release: true), isFalse);
    expect(AssistantSettings.isDevRoot(r'C:\VBC SoftSuite\LaLa', release: true), isFalse);
    File('$old/gui/rag.py').createSync(recursive: true);
    expect(AssistantSettings.defaultJarvisRoot(exe, dev, old), old, reason: 'só a antiga existe');
    File('$dev/gui/rag.py').createSync(recursive: true);
    expect(AssistantSettings.defaultJarvisRoot(exe, dev, old), dev, reason: 'as duas: a nova');
    File('${tmp.path}/LaLa/gui/rag.py').createSync(recursive: true);
    expect(AssistantSettings.defaultJarvisRoot(exe, dev, old), '${tmp.path}${Platform.pathSeparator}LaLa',
        reason: 'o instalado ganha sempre');
  });

  test('instalador: LaLa e Flutter ao lado do executável', () {
    final exe = '${tmp.path}${Platform.pathSeparator}dartrad_studio.exe';
    expect(
      AssistantSettings.defaultJarvisRoot(exe, '${tmp.path}/nada', '${tmp.path}/nada2'),
      '${tmp.path}/nada',
      reason: 'sem LaLa instalado nem nas pastas de desenvolvimento: a de desenvolvimento',
    );
    expect(AssistantSettings.defaultJarvisRoot(exe),
        anyOf(AssistantSettings.devRoot, AssistantSettings.oldDevRoot, p.join(p.dirname(tmp.path), 'LaLa')));
    expect(FlutterTool.bundled(exe), isNull);

    File('${tmp.path}/LaLa/gui/rag.py').createSync(recursive: true);
    File('${tmp.path}/flutter/bin/flutter.bat').createSync(recursive: true);
    expect(AssistantSettings.defaultJarvisRoot(exe), endsWith('LaLa'));
    expect(FlutterTool.bundled(exe), endsWith(r'flutter\bin\flutter.bat'));

  });

  final realRoot = AssistantSettings.devRoot.isNotEmpty ? AssistantSettings.devRoot : AssistantSettings.oldDevRoot;
  final realScript = File('tool/jarvis_biblioteca.py');
  // O rag.py lê o perfil do LaLa (o OPENJARVIS_HOME que o JarvisLibrary passa): só corre com ele apontado para fora do
  // perfil do utilizador (regra do Líder, 09/12: nenhum teste lê as pastas verdadeiras do utilizador).
  final hasReal = realRoot.isNotEmpty &&
      Directory(realRoot).existsSync() &&
      realScript.existsSync() &&
      isOutsideUserProfile(Platform.environment, 'OPENJARVIS_HOME');
  test('rag.py verdadeiro do Jarvis: lista e pesquisa', () async {
    // O perfil fora do utilizador (o do ambiente do teste), nunca o %LOCALAPPDATA%\DartRAD\lala verdadeiro.
    final lib = JarvisLibrary(
        root: realRoot, scriptSource: realScript.readAsStringSync(), profile: Platform.environment['OPENJARVIS_HOME']);
    expect(lib.available, isTrue);
    final libs = await lib.list();
    expect(libs.map((l) => l.name), containsAll(['Flutter e Dart', 'DartRAD Studio']));
    final hits = await lib.search('TStrings items add listBox', ['DartRAD Studio'], count: 3);
    expect(hits, isNotEmpty);
    expect(hits.first.library, 'DartRAD Studio');
  }, skip: hasReal ? false : 'sem o Jarvis nesta máquina, ou sem o OPENJARVIS_HOME fora do perfil', timeout: const Timeout(Duration(minutes: 2)));
}
