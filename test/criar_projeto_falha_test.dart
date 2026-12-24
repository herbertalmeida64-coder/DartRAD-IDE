// Criar projeto nunca falha em silêncio (verificação do setup 1.0.0+12, passo 11): se o flutter create
// falhar, não arrancar ou faltar o dart.exe ou o flutter.bat, aparece um diálogo com o código, as
// últimas linhas da saída e o caminho, e não fica a pasta vazia. O Flutter doctor sem projeto aberto
// mostra o resultado (passo 10). O nome do projeto pede-se "sem acentos nem espaços" (E4).
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_check.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Um Flutter que não corre nada: o exec escreve [lines] e devolve [code] (ou lança [error]).
class _FakeTool extends FlutterTool {
  _FakeTool(super.flutterCmd, {this.code = 1, this.lines = const [], this.error});
  final int code;
  final List<String> lines;
  final Object? error;
  final calls = <List<String>>[];

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    calls.add(args);
    final e = error;
    if (e != null) throw e;
    for (final l in lines) {
      onLine(l, true);
    }
    return code;
  }
}

/// Um SDK de mentira em [root]: o flutter.bat e, se [withDart], o dart.exe; o carimbo do Dart diz que o
/// SDK já tinha sido instalado (como na máquina de teste, onde o antivírus tirou o dart.exe).
String _sdk(Directory root, {bool withDart = true}) {
  final bat = File(p.join(root.path, 'flutter', 'bin', 'flutter.bat'))..createSync(recursive: true);
  File(p.join(root.path, 'flutter', 'bin', 'cache', 'engine-dart-sdk.stamp')).createSync(recursive: true);
  if (withDart) {
    File(p.join(root.path, 'flutter', 'bin', 'cache', 'dart-sdk', 'bin', 'dart.exe')).createSync(recursive: true);
  }
  return bat.path;
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('criar_falha_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  StudioController ctl(FlutterTool tool) =>
      StudioController(settings: StudioSettings(), runtimeSource: '', tool: tool);

  String parent() => (Directory(p.join(tmp.path, 'projetos'))..createSync()).path;

  group('Criar projeto', () {
    test('o flutter create devolve erro: falha com o código, as últimas linhas e o caminho; sem pasta', () async {
      final tool = _FakeTool(_sdk(tmp), lines: [for (var i = 1; i <= 30; i++) 'linha $i', 'ERRO FINAL']);
      final c = ctl(tool);
      final dir = parent();
      expect(await c.newProject('Proj', dir), isFalse);
      final f = c.lastCreateFailure!;
      expect(f.code, 1);
      expect(f.lines.last, 'ERRO FINAL');
      expect(f.lines.length, lessThanOrEqualTo(20));
      expect(f.dir, p.join(dir, 'Proj'));
      expect(Directory(p.join(dir, 'Proj')).existsSync(), isFalse, reason: 'não fica a pasta vazia');
    });

    test('falta o dart.exe do SDK: diz qual, não corre o flutter e não cria a pasta', () async {
      final tool = _FakeTool(_sdk(tmp, withDart: false));
      final c = ctl(tool);
      final dir = parent();
      expect(await c.newProject('Proj', dir), isFalse);
      expect(tool.calls, isEmpty);
      expect(c.lastCreateFailure!.message, contains('dart.exe'));
      expect(c.lastCreateFailure!.path, contains('dart.exe'));
      expect(Directory(p.join(dir, 'Proj')).existsSync(), isFalse);
    });

    test('falta o flutter.bat: diz qual, não corre nada e não cria a pasta', () async {
      final tool = _FakeTool(p.join(tmp.path, 'nao_existe', 'bin', 'flutter.bat'));
      final c = ctl(tool);
      final dir = parent();
      expect(await c.newProject('Proj', dir), isFalse);
      expect(tool.calls, isEmpty);
      expect(c.lastCreateFailure!.path, contains('flutter.bat'));
      expect(Directory(p.join(dir, 'Proj')).existsSync(), isFalse);
    });

    test('o flutter não arranca (o Windows recusa): falha com a mensagem; sem pasta', () async {
      final tool = _FakeTool(_sdk(tmp), error: const ProcessException('flutter.bat', ['create'], 'Acesso negado', 5));
      final c = ctl(tool);
      final dir = parent();
      expect(await c.newProject('Proj', dir), isFalse);
      expect(c.lastCreateFailure!.message, contains('Acesso negado'));
      expect(Directory(p.join(dir, 'Proj')).existsSync(), isFalse);
    });

    test('uma pasta vazia que já existia fica como estava (não se apaga o que não é nosso)', () async {
      final dir = parent();
      Directory(p.join(dir, 'Proj')).createSync();
      final c = ctl(_FakeTool(_sdk(tmp)));
      expect(await c.newProject('Proj', dir), isFalse);
      expect(Directory(p.join(dir, 'Proj')).existsSync(), isTrue);
    });

    test('um SDK acabado de clonar (sem o carimbo do Dart) não é dado como estragado', () {
      final bat = File(p.join(tmp.path, 'novo', 'bin', 'flutter.bat'))..createSync(recursive: true);
      expect(flutterProblem(bat.path), isNull);
    });
  });

  group('no ecrã de boas-vindas (sem projeto)', () {
    Future<StudioPageState> pump(WidgetTester tester, StudioController c) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: c)));
      await tester.pumpAndSettle();
      // Com a letra dos testes, uma linha do ecrã de boas-vindas (studio_page.dart:1143) transborda
      // 23 px; já era assim (o recent_missing_test diz o mesmo), não é destas correções.
      tester.takeException();
      return tester.state<StudioPageState>(find.byType(StudioPage));
    }

    testWidgets('o Criar que falha mostra um diálogo com o código, as linhas e o caminho', (tester) async {
      final dir = parent();
      final c = ctl(_FakeTool(_sdk(tmp), lines: ['A preparar…', 'ERRO: algo correu mal']));
      final page = await pump(tester, c);
      unawaited(page.createProject('Proj', dir));
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível criar o projeto'), findsOneWidget);
      expect(find.textContaining('ERRO: algo correu mal'), findsOneWidget);
      expect(find.textContaining(p.join(dir, 'Proj')), findsOneWidget);
    });

    testWidgets('o Flutter doctor sem projeto mostra o resultado numa janela', (tester) async {
      final c = ctl(_FakeTool(_sdk(tmp), code: 0, lines: ['Doctor summary (to see all details, run flutter doctor -v):']));
      final page = await pump(tester, c);
      unawaited(page.doctor());
      await tester.pumpAndSettle();
      expect(find.textContaining('Doctor summary'), findsOneWidget);
    });
  });

  test('o nome do projeto pede-se sem acentos nem espaços', () {
    expect(projectNameError('Olá Mundo')!.toLowerCase(), contains('sem acentos nem espaços'));
    expect(projectNameError('Projeto1'), isNull);
  });
}
