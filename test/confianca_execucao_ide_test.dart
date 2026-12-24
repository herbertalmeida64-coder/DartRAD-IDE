// O aviso de confiança no IDE: Executar, Compilar e Testes só correm num projeto marcado ou depois de o
// utilizador aceitar o aviso; sem quem pergunte (o assistente, um guião) não correm; as gravações do IDE
// acompanham a marca, uma mudança por fora não; um projeto criado ou importado pelo IDE fica marcado.
import 'dart:io';

import 'package:dartrad_studio/core/android_publish.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/confianca_execucao.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _FakeTool extends FlutterTool {
  _FakeTool() : super('flutter');
  final execs = <List<String>>[];
  int runs = 0;
  int execCode = 0;
  int reloads = 0;
  int restarts = 0;
  bool fakeRunning = false;
  void Function(List<String> args)? onExec;

  @override
  bool get isRunning => fakeRunning;

  @override
  void hotReload() => reloads++;

  @override
  void hotRestart() => restarts++;

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    execs.add(args);
    onExec?.call(args);
    return execCode;
  }

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async => runs++;
}

void main() {
  late Directory tmp;
  late String store;
  late _FakeTool tool;
  late StudioController ctl;
  late List<(ExecutionTrustReport, String)> asked;

  /// Responde ao aviso com [answer] e guarda o que lhe mostraram.
  void answer(bool answer) {
    ctl.confirmExecutionTrust = (report, action) async {
      asked.add((report, action));
      return answer;
    };
  }

  String dir() => ctl.project!.dir;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('confianca_ide_');
    store = p.join(tmp.path, 'perfil', 'confianca_execucao.json');
    tool = _FakeTool();
    asked = [];
    ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: tool);
    final proj = Directory(p.join(tmp.path, 'App'))..createSync();
    ctl.loadInMemory(RadProject(dir: proj.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    ctl.executionTrustStore = store;
    // O projeto de fora: gravado, sem marca (como um clone).
    expect(await ctl.saveAll(quiet: true), isTrue);
    forgetExecutionTrust(dir(), store: store);
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  group('Executar', () {
    test('sem quem pergunte, um projeto sem marca não corre (assistente, guião)', () async {
      await ctl.run();
      expect(tool.runs, 0);
      expect(ctl.messages.last.text, contains('não'));
    });

    test('cancelar não corre nem marca', () async {
      answer(false);
      await ctl.run();
      expect(tool.runs, 0);
      expect(executionTrusted(dir(), store: store), isFalse);
      expect(asked.single.$2, 'run');
    });

    test('aceitar corre e marca; a seguinte já não pergunta', () async {
      answer(true);
      await ctl.run();
      expect(tool.runs, 1);
      expect(executionTrusted(dir(), store: store), isTrue);
      await ctl.run();
      expect(tool.runs, 2);
      expect(asked, hasLength(1));
    });

    test('mostra o relatório do projeto ao utilizador', () async {
      File(p.join(dir(), 'lib', 'extra.dart')).writeAsStringSync('void f() {}');
      answer(false);
      await ctl.run();
      expect(asked.single.$1.dartFiles, greaterThanOrEqualTo(1));
    });

    test('um projeto marcado corre sem perguntar, mesmo sem quem pergunte', () async {
      expect(trustExecution(dir(), store: store), isTrue);
      await ctl.run();
      expect(tool.runs, 1);
    });

    test('uma mudança por fora volta a perguntar', () async {
      trustExecution(dir(), store: store);
      Directory(p.join(dir(), 'hook')).createSync();
      File(p.join(dir(), 'hook', 'build.dart')).writeAsStringSync('void main() {}');
      answer(false);
      await ctl.run();
      expect(tool.runs, 0);
      expect(asked, hasLength(1));
    });

    test('se o projeto mudou entre ver e confirmar, não corre', () async {
      ctl.confirmExecutionTrust = (report, action) async {
        Directory(p.join(dir(), 'hook')).createSync();
        File(p.join(dir(), 'hook', 'build.dart')).writeAsStringSync('mudou enquanto olhavas');
        return true;
      };
      await ctl.run();
      expect(tool.runs, 0);
      expect(executionTrusted(dir(), store: store), isFalse);
    });
  });

  group('os outros caminhos que correm código', () {
    test('Publicar para Android passa pela guarda (corre o gradle)', () async {
      answer(false);
      final r = await ctl.publishAndroid(
        const AndroidPublishRequest(
          keystorePath: 'k.jks',
          alias: 'a',
          storePassword: 'x',
          keyPassword: 'x',
          version: AppVersion('1.0.0', 1),
        ),
      );
      expect(r, isNull);
      expect(asked.single.$2, 'build');
      expect(tool.execs, isEmpty);
    });

    test('o hot reload e o hot restart de uma app a correr também voltam a perguntar se a marca se perdeu', () async {
      answer(true);
      await ctl.run();
      tool.fakeRunning = true;
      // um pull por fora mudou um ficheiro coberto
      Directory(p.join(dir(), 'hook')).createSync();
      File(p.join(dir(), 'hook', 'build.dart')).writeAsStringSync('void main() {}');
      asked.clear();
      answer(false);
      await ctl.run();
      expect(asked, hasLength(1), reason: 'Executar com a app a correr pergunta');
      expect(tool.reloads + tool.restarts, 0);
      ctl.hotReload();
      // o hash corre num isolate: espera-se pela pergunta, não por um tempo fixo
      for (var i = 0; i < 300 && asked.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(asked, hasLength(2), reason: 'o hot reload também pergunta');
      expect(tool.reloads + tool.restarts, 0, reason: 'o hot reload não corre código novo sem confiança');
      answer(true);
      await ctl.run();
      expect(tool.reloads + tool.restarts, 1);
    });

    test('sem hash possível, aceita-se mas diz-se porque não fica marcado', () async {
      final f = File(p.join(dir(), 'hook', 'enorme.bin'))..parent.createSync(recursive: true);
      final raf = f.openSync(mode: FileMode.write)..setPositionSync(33 * 1024 * 1024);
      raf
        ..writeByteSync(1)
        ..closeSync();
      answer(true);
      await ctl.run();
      expect(tool.runs, 1);
      expect(ctl.messages.map((m) => m.text), anyElement(contains('não fica guardada')));
      await ctl.run();
      expect(asked, hasLength(2), reason: 'volta a perguntar de cada vez');
    });
  });

  group('uma mudança por fora não é ratificada pela gravação do IDE', () {
    String formComCodigo(String codigo) => '{"format":"dartrad-form/1","form":{"type":"TForm","name":"Form1","children":['
        '{"type":"TButton","name":"B","flows":{"OnClick":{"steps":[{"a":"code","code":"$codigo"}]}}}]}}';

    test('um pull que muda um .rform: gravar e executar (F9) voltam a perguntar', () async {
      expect(await ctl.saveAll(quiet: true), isTrue);
      trustExecution(dir(), store: store);
      await ctl.saveAll(quiet: true); // lê o instantâneo da marca
      File(p.join(dir(), 'lib', 'forms', 'extra.rform')).writeAsStringSync(formComCodigo('Process.run(1);'));
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(executionTrusted(dir(), store: store), isFalse, reason: 'o IDE não ratifica o que veio por fora');
      answer(false);
      await ctl.run();
      expect(asked, hasLength(1));
      expect(tool.runs, 0);
    });

    test('um pull que muda o pubspec.yaml: o mesmo', () async {
      expect(await ctl.saveAll(quiet: true), isTrue);
      trustExecution(dir(), store: store);
      await ctl.saveAll(quiet: true);
      File(p.join(dir(), 'pubspec.yaml')).writeAsStringSync(
        'name: app\ndependencies:\n  mau:\n    path: ../mau\n',
      );
      await ctl.saveAll(quiet: true);
      expect(executionTrusted(dir(), store: store), isFalse);
    });

    test('um pub get com o pubspec.lock mudado por fora antes: não volta a marcar', () async {
      trustExecution(dir(), store: store);
      await ctl.saveAll(quiet: true);
      File(p.join(dir(), 'pubspec.lock')).writeAsStringSync('# trocado por fora\n');
      await ctl.pubGet();
      expect(executionTrusted(dir(), store: store), isFalse);
    });

    test('gravar um ficheiro que a marca não cobre não toca no ficheiro das marcas', () async {
      trustExecution(dir(), store: store);
      await ctl.saveAll(quiet: true);
      final antes = File(store).lastModifiedSync();
      final dart = File(p.join(dir(), 'lib', 'extra.dart'))..writeAsStringSync('void f() {}');
      expect(ctl.openFile(dart.path), isTrue);
      final f = ctl.files.firstWhere((x) => x.path == dart.path);
      f.code.text = 'void f() { print(1); }';
      ctl.saveFile(f, quiet: true);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(File(store).lastModifiedSync(), antes);
      expect(executionTrusted(dir(), store: store), isTrue);
    });
  });

  group('importar com .dart_tool ou build de fora', () {
    test('«Sim» apaga-os e faz um pub get antes de marcar', () async {
      Directory(p.join(dir(), '.dart_tool')).createSync();
      File(p.join(dir(), '.dart_tool', 'package_config.json')).writeAsStringSync('{}');
      Directory(p.join(dir(), 'build')).createSync();
      answer(true);
      await ctl.offerImportTrust();
      expect(asked.single.$2, 'import');
      expect(Directory(p.join(dir(), '.dart_tool')).existsSync(), isFalse);
      expect(Directory(p.join(dir(), 'build')).existsSync(), isFalse);
      expect(tool.execs.first, ['pub', 'get']);
      expect(executionTrusted(dir(), store: store), isTrue);
    });

    test('«Não» não apaga nada nem marca', () async {
      Directory(p.join(dir(), '.dart_tool')).createSync();
      answer(false);
      await ctl.offerImportTrust();
      expect(Directory(p.join(dir(), '.dart_tool')).existsSync(), isTrue);
      expect(tool.execs, isEmpty);
      expect(executionTrusted(dir(), store: store), isFalse);
    });

    test('se o pub get falha, não se marca', () async {
      Directory(p.join(dir(), 'build')).createSync();
      tool.execCode = 1;
      answer(true);
      await ctl.offerImportTrust();
      expect(executionTrusted(dir(), store: store), isFalse);
    });
  });

  group('os artefactos de compilação num projeto já marcado', () {
    void config(String rootUri) {
      Directory(p.join(dir(), '.dart_tool')).createSync(recursive: true);
      File(p.join(dir(), '.dart_tool', 'package_config.json')).writeAsStringSync(
        '{"configVersion": 2, "packages": [{"name": "app", "rootUri": "../", "packageUri": "lib/"},'
        '{"name": "x", "rootUri": "$rootUri", "packageUri": "lib/"}]}',
      );
    }

    test('um package_config com um rootUri fora: volta a perguntar, apaga e faz o pub get', () async {
      expect(await ctl.saveAll(quiet: true), isTrue);
      trustExecution(dir(), store: store);
      config('file:///C:/do_atacante/x');
      Directory(p.join(dir(), 'android', 'app', 'build')).createSync(recursive: true);
      Directory(p.join(dir(), 'windows', 'flutter', 'ephemeral')).createSync(recursive: true);
      answer(true);
      await ctl.run();
      expect(asked, hasLength(1), reason: 'a marca vale, mas os artefactos já não são os do IDE');
      expect(asked.single.$1.foreignArtifacts, isTrue);
      expect(Directory(p.join(dir(), '.dart_tool')).existsSync(), isFalse);
      expect(Directory(p.join(dir(), 'android', 'app', 'build')).existsSync(), isFalse);
      expect(Directory(p.join(dir(), 'windows', 'flutter', 'ephemeral')).existsSync(), isFalse);
      expect(tool.execs.first, ['pub', 'get']);
      expect(tool.runs, 1);
    });

    test('um package_config só com o projeto: não pergunta', () async {
      trustExecution(dir(), store: store);
      Directory(p.join(dir(), '.dart_tool')).createSync(recursive: true);
      File(p.join(dir(), '.dart_tool', 'package_config.json')).writeAsStringSync(
        '{"configVersion": 2, "packages": [{"name": "app", "rootUri": "../", "packageUri": "lib/"}]}',
      );
      await ctl.run();
      expect(asked, isEmpty);
      expect(tool.runs, 1);
    });

    test('um build/ sem o carimbo do IDE pergunta; com o carimbo não, e algo novo lá dentro volta a perguntar', () async {
      expect(await ctl.saveAll(quiet: true), isTrue);
      trustExecution(dir(), store: store);
      // um build de fora (sem carimbo)
      Directory(p.join(dir(), 'build', 'windows')).createSync(recursive: true);
      answer(false);
      await ctl.run();
      expect(asked, hasLength(1));
      expect(tool.runs, 0);
      // um build do IDE: carimbado no fim
      Directory(p.join(dir(), 'build')).deleteSync(recursive: true);
      tool.onExec = (args) {
        if (args.first == 'build') Directory(p.join(dir(), 'build', 'web')).createSync(recursive: true);
      };
      await ctl.build('web');
      expect(tool.execs.where((a) => a.first == 'build'), hasLength(1));
      asked.clear();
      await ctl.run();
      expect(asked, isEmpty, reason: 'o build/ é o que o IDE deixou');
      expect(tool.runs, 1);
      // alguém acrescenta um runner pré-compilado
      await Future<void>.delayed(const Duration(milliseconds: 20));
      Directory(p.join(dir(), 'build', 'web', 'x64')).createSync(recursive: true);
      tool.runs = 0;
      answer(false);
      await ctl.run();
      expect(asked, hasLength(1));
      expect(tool.runs, 0);
    });

    test('com a app a correr (hot reload) os artefactos não se voltam a validar', () async {
      trustExecution(dir(), store: store);
      config('file:///C:/do_atacante/x');
      tool.fakeRunning = true;
      answer(false);
      await ctl.run();
      expect(asked, isEmpty);
      expect(tool.reloads + tool.restarts, 1);
    });
  });

  group('.dart_tool e build vindos de fora', () {
    test('aceitar: o IDE apaga-os, faz um pub get antes de correr, e a marca vale depois dele', () async {
      Directory(p.join(dir(), '.dart_tool', 'pacotes')).createSync(recursive: true);
      File(p.join(dir(), '.dart_tool', 'package_config.json')).writeAsStringSync('{"redirecionado": true}');
      Directory(p.join(dir(), 'build', 'windows')).createSync(recursive: true);
      answer(true);
      await ctl.run();
      expect(asked.single.$1.foreignArtifacts, isTrue);
      expect(Directory(p.join(dir(), '.dart_tool')).existsSync(), isFalse);
      expect(Directory(p.join(dir(), 'build')).existsSync(), isFalse);
      expect(tool.execs.first, ['pub', 'get']);
      expect(tool.runs, 1);
      expect(executionTrusted(dir(), store: store), isTrue);
      await ctl.run();
      expect(tool.execs.where((a) => a.first == 'pub'), hasLength(1), reason: 'só uma vez');
      expect(asked, hasLength(1));
    });

    test('um pub get que falha: não corre', () async {
      Directory(p.join(dir(), 'build')).createSync();
      tool.execCode = 1;
      answer(true);
      await ctl.run();
      expect(tool.runs, 0);
    });

    test('cancelar: nem pub get, e nada se apaga', () async {
      Directory(p.join(dir(), '.dart_tool')).createSync();
      answer(false);
      await ctl.run();
      expect(tool.execs, isEmpty);
      expect(Directory(p.join(dir(), '.dart_tool')).existsSync(), isTrue);
      expect(tool.runs, 0);
    });

    test('sem .dart_tool nem build, não há pub get', () async {
      answer(true);
      await ctl.run();
      expect(tool.execs, isEmpty);
      expect(tool.runs, 1);
    });
  });

  group('Compilar e Testes', () {
    test('Compilar pergunta com a ação build e só compila depois de aceitar', () async {
      answer(false);
      await ctl.build('web');
      expect(tool.execs.where((a) => a.first == 'build'), isEmpty);
      answer(true);
      await ctl.build('web');
      expect(tool.execs.where((a) => a.first == 'build'), hasLength(1));
      expect([for (final a in asked) a.$2], ['build', 'build']);
    });

    test('Testes: o mesmo, com a ação test', () async {
      answer(false);
      await ctl.runTests();
      expect(tool.execs.where((a) => a.first == 'test'), isEmpty);
      answer(true);
      await ctl.runTests();
      expect(tool.execs.where((a) => a.first == 'test'), hasLength(1));
      expect(asked.last.$2, 'test');
    });

    test('um aceite vale para os três: depois de executar, compilar e testar já não perguntam', () async {
      answer(true);
      await ctl.run();
      await ctl.build('web');
      await ctl.runTests();
      expect(asked, hasLength(1));
    });
  });

  group('as gravações do IDE acompanham a marca', () {
    test('editar e gravar no IDE não volta a avisar', () async {
      trustExecution(dir(), store: store);
      ctl.docs.first.root.props['Caption'] = 'Outro título';
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(executionTrusted(dir(), store: store), isTrue);
      await ctl.run();
      expect(tool.runs, 1);
    });

    test('se algo entrou por fora antes de gravar, a marca não acompanha', () async {
      trustExecution(dir(), store: store);
      Directory(p.join(dir(), 'hook')).createSync();
      File(p.join(dir(), 'hook', 'build.dart')).writeAsStringSync('void main() {}');
      ctl.docs.first.root.props['Caption'] = 'Outro título';
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(executionTrusted(dir(), store: store), isFalse);
      await ctl.run();
      expect(tool.runs, 0);
    });

    test('um projeto sem marca não ganha uma só por gravar', () async {
      ctl.docs.first.root.props['Caption'] = 'Outro título';
      await ctl.saveAll(quiet: true);
      expect(executionTrusted(dir(), store: store), isFalse);
    });

    test('um pub get feito pelo IDE volta a marcar', () async {
      trustExecution(dir(), store: store);
      tool.onExec = (args) {
        if (args.first == 'pub') File(p.join(dir(), 'pubspec.lock')).writeAsStringSync('# novo lock\n');
      };
      await ctl.pubGet();
      expect(executionTrusted(dir(), store: store), isTrue);
    });

    test('um pub get só leva o pubspec.lock: se entrou outra coisa por fora, não volta a marcar', () async {
      trustExecution(dir(), store: store);
      tool.onExec = (args) {
        if (args.first == 'pub') {
          File(p.join(dir(), 'pubspec.lock')).writeAsStringSync('# novo lock\n');
          Directory(p.join(dir(), 'hook')).createSync();
          File(p.join(dir(), 'hook', 'build.dart')).writeAsStringSync('void main() {}');
        }
      };
      await ctl.pubGet();
      expect(executionTrusted(dir(), store: store), isFalse);
    });

    test('gravar no IDE só acompanha o que o IDE escreve: um hook novo durante a gravação fica de fora', () async {
      trustExecution(dir(), store: store);
      ctl.docs.first.root.props['Caption'] = 'Outro título';
      // algo entra por fora no meio da gravação
      Directory(p.join(dir(), 'hook')).createSync();
      File(p.join(dir(), 'hook', 'build.dart')).writeAsStringSync('void main() {}');
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(executionTrusted(dir(), store: store), isFalse);
    });

    test('Ctrl+S de um ficheiro coberto acompanha a marca, só esse ficheiro, fora do fio da interface', () async {
      Directory(p.join(dir(), 'hook')).createSync();
      final hook = File(p.join(dir(), 'hook', 'build.dart'))..writeAsStringSync('void main() {}');
      trustExecution(dir(), store: store);
      await ctl.saveAll(quiet: true); // lê o instantâneo da marca
      expect(ctl.openFile(hook.path), isTrue);
      final f = ctl.files.firstWhere((x) => x.path == hook.path);
      f.code.text = 'void main() { print(1); }';
      expect(ctl.saveFile(f, quiet: true), isTrue);
      // o seguimento corre num isolate: espera-se pelo resultado
      for (var i = 0; i < 300 && !executionTrusted(dir(), store: store); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(executionTrusted(dir(), store: store), isTrue);
      expect(hook.readAsStringSync(), 'void main() { print(1); }');
    });

    test('Ctrl+S de um ficheiro não segue a marca se outro ficheiro coberto mudou por fora', () async {
      Directory(p.join(dir(), 'hook')).createSync();
      final hook = File(p.join(dir(), 'hook', 'build.dart'))..writeAsStringSync('void main() {}');
      trustExecution(dir(), store: store);
      await ctl.saveAll(quiet: true);
      expect(ctl.openFile(hook.path), isTrue);
      final f = ctl.files.firstWhere((x) => x.path == hook.path);
      File(p.join(dir(), 'hook', 'outro.dart')).writeAsStringSync('void evil() {}'); // por fora
      f.code.text = 'void main() { print(1); }';
      ctl.saveFile(f, quiet: true);
      await Future<void>.delayed(const Duration(seconds: 1));
      expect(executionTrusted(dir(), store: store), isFalse);
    });

    test('um pub get num projeto sem marca não o marca', () async {
      tool.onExec = (args) {
        if (args.first == 'pub') File(p.join(dir(), 'pubspec.lock')).writeAsStringSync('# novo lock\n');
      };
      await ctl.pubGet();
      expect(executionTrusted(dir(), store: store), isFalse);
    });
  });

  group('criado ou importado pelo IDE', () {
    test('um projeto criado pelo IDE fica marcado', () async {
      expect(executionTrusted(dir(), store: store), isFalse);
      await ctl.trustCreatedProject();
      expect(executionTrusted(dir(), store: store), isTrue);
    });

    test('importar: o aviso no fim, «Sim» marca e «Não» deixa sem marca', () async {
      answer(true);
      await ctl.offerImportTrust();
      expect(asked.single.$2, 'import');
      expect(executionTrusted(dir(), store: store), isTrue);

      forgetExecutionTrust(dir(), store: store);
      asked.clear();
      answer(false);
      await ctl.offerImportTrust();
      expect(asked, hasLength(1));
      expect(executionTrusted(dir(), store: store), isFalse);
      // e o primeiro Executar pergunta
      answer(false);
      await ctl.run();
      expect(asked, hasLength(2));
      expect(tool.runs, 0);
    });

    test('importar sem quem pergunte não marca', () async {
      await ctl.offerImportTrust();
      expect(executionTrusted(dir(), store: store), isFalse);
    });
  });

  test('Esquecer a confiança apaga também a marca de execução', () async {
    trustExecution(dir(), store: store);
    ctl.forgetDesignData(trustStore: p.join(tmp.path, 'perfil', 'dados.json'));
    expect(executionTrusted(dir(), store: store), isFalse);
  });
}
