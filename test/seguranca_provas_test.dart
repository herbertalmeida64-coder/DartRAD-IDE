// Provas dos achados HIGH e MEDIUM da revisão de segurança 1.0.
//
// Cada teste descreve o comportamento seguro. Antes da correção (commit 38ac8a9) falhavam todos: era a
// prova dos achados H1 (escrita fora do projeto), M2 (runDevice no cmd) e H2 (PowerShell na Reciclagem).
// Os controlos positivos provam que o que é normal continua a funcionar.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/assistant_tools.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/project_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final Object _soWindows = Platform.isWindows ? false : 'só Windows';

/// Um flutter que não corre nada: só regista o F9.
class _FlutterFalso extends FlutterTool {
  _FlutterFalso() : super('flutter');
  String? arrancou;

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async => 0;

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async =>
      arrancou = device;
}

/// Cria `<tmp>/proj/P.radproj` e `<tmp>/proj/lib/forms/form1.rform` com o nome de raiz [rootName].
String _projeto(Directory tmp, {String rootName = 'Form1', String runDevice = 'windows', String name = 'P'}) {
  final formsDir = Directory(p.join(tmp.path, 'proj', 'lib', 'forms'))..createSync(recursive: true);
  final radproj = p.join(tmp.path, 'proj', 'P.radproj');
  File(radproj).writeAsStringSync(jsonEncode({
    'format': 'dartrad-project/1',
    'name': name,
    'title': 'P',
    'mainForm': 'Form1',
    'forms': ['Form1'],
    'runDevice': runDevice,
  }));
  final form = jsonDecode(encodeForm(newFormModel('Form1'))) as Map<String, Object?>;
  (form['form'] as Map)['name'] = rootName;
  File(p.join(formsDir.path, 'form1.rform')).writeAsStringSync(jsonEncode(form));
  return radproj;
}

ProjectIO _io() => ProjectIO(FlutterTool('flutter'), '// runtime');

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_seg_'));
  tearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // o Windows pode ainda ter um ficheiro preso; a pasta é temporária
    }
  });

  group('H1: um .rform não escreve fora da pasta do projeto', () {
    test('controlo: um projeto normal abre e grava dentro da pasta', () async {
      final radproj = _projeto(tmp);
      final (proj, forms) = await _io().openProject(radproj);
      await _io().saveProject(proj, forms);
      expect(File(p.join(tmp.path, 'proj', 'lib', 'forms', 'form1.dart')).existsSync(), isTrue);
    });

    // A variante com "\" só é caminho no Windows; noutros sistemas é um nome de ficheiro.
    for (final (nome, skip) in [
      (r'..\..\..\vitima\alvo', _soWindows),
      ('../../../vitima/alvo', false),
    ]) {
      test('nome de raiz "$nome": recusa o projeto e não escreve fora', () async {
        Directory(p.join(tmp.path, 'vitima')).createSync();
        final radproj = _projeto(tmp, rootName: nome);
        Object? erro;
        try {
          final (proj, forms) = await _io().openProject(radproj);
          await _io().saveProject(proj, forms);
        } on RadError catch (e) {
          erro = e;
        }
        final fora = Directory(p.join(tmp.path, 'vitima')).listSync().map((e) => p.basename(e.path)).toList();
        expect(fora, isEmpty, reason: 'o IDE escreveu fora do projeto: $fora');
        expect(erro, isA<RadError>(), reason: 'um nome de formulário inválido tem de dar RadError');
      }, skip: skip);
    }

    // Um caminho absoluto: p.join descarta a base. Uma correção que só filtre ".." não chega.
    test('nome de raiz absoluto: recusa o projeto', () async {
      final radproj = _projeto(tmp, rootName: p.join(tmp.path, 'vitima', 'alvo'));
      await expectLater(_io().openProject(radproj), throwsA(isA<RadError>()));
    });

    for (final mau in [r'\\servidor\partilha\x', 'Con', 'nul', 'a.b', '']) {
      test('nome do projeto "$mau": recusa (UNC, reservados do Windows, não identificadores)', () async {
        await expectLater(_io().openProject(_projeto(tmp, name: mau)), throwsA(isA<RadError>()));
      });
    }

    test('campos em falta ou de outro tipo dão RadError, não um erro cru', () async {
      final radproj = _projeto(tmp);
      final j = jsonDecode(File(radproj).readAsStringSync()) as Map<String, Object?>;
      for (final mudanca in <void Function(Map<String, Object?>)>[
        (m) => m['forms'] = 'Form1',
        (m) => m['forms'] = [1],
        (m) => m.remove('name'),
        (m) => m['runDevice'] = 3,
      ]) {
        final copia = Map<String, Object?>.from(j);
        mudanca(copia);
        File(radproj).writeAsStringSync(jsonEncode(copia));
        await expectLater(_io().openProject(radproj), throwsA(isA<RadError>()));
      }
    });

    test('ficheiros do formulário: nunca fora de lib/forms, mesmo sem passar pelo openProject', () {
      final proj = RadProject(dir: tmp.path, name: 'P', forms: ['Form1'], mainForm: 'Form1');
      expect(() => proj.userUnitFile('../../x'), throwsArgumentError);
      expect(p.isWithin(p.join(tmp.path, 'lib', 'forms'), proj.formFile('Form1')), isTrue);
    });

    test('isSafeFormName: identificadores sim, caminhos e reservados não', () {
      for (final ok in ['Form1', 'FormLogin', '_Privado', 'Com10', 'Console']) {
        expect(isSafeFormName(ok), isTrue, reason: ok);
      }
      for (final mau in ['..', r'a\b', 'a/b', 'C:', 'COM1', 'Lpt9', 'Aux', '1Form', 'a b', '']) {
        expect(isSafeFormName(mau), isFalse, reason: mau);
      }
    });
  });

  group('M2: runDevice do .radproj só aceita identificadores de dispositivo', () {
    for (final ok in ['windows', 'chrome', 'emulator-5554', 'R58M12ABC:5555', 'adb-R58M._adb-tls-connect._tcp']) {
      test('controlo: "$ok" é aceite', () async {
        final (proj, _) = await _io().openProject(_projeto(tmp, runDevice: ok));
        expect(proj.runDevice, ok);
      });
    }
    for (final mau in ['windows&calc', 'windows;calc', 'windows|calc', 'a b', 'win"dows', '^calc', '-d']) {
      test('"$mau" é recusado', () async {
        await expectLater(_io().openProject(_projeto(tmp, runDevice: mau)), throwsA(isA<RadError>()));
      });
    }
  });

  group('M1: o assistente só executa a app com o "sim" do utilizador', () {
    late _FlutterFalso flutter;
    late AssistantTools tools;
    late StudioController ctl;
    setUp(() {
      flutter = _FlutterFalso();
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: flutter);
      ctl.loadInMemory(RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      tools = AssistantTools(ctl, AssistantSettings()..storageFile = File(p.join(tmp.path, 'assistente.json')));
    });

    test('sem quem pergunte (API local sem IDE à frente, testes): recusa', () async {
      final r = await tools.run('executar_app', {});
      expect(r.error, isTrue);
      expect(flutter.arrancou, isNull);
    });

    test('o utilizador diz que não: recusa', () async {
      tools.confirmRun = () async => false;
      final r = await tools.run('executar_app', {});
      expect(r.error, isTrue);
      expect(r.text, contains('não autorizou'));
      expect(flutter.arrancou, isNull);
    });

    test('o utilizador diz que sim: executa, como o F9', () async {
      // Executar passa também pelo aviso de confiança do projeto (a marca de execução): aqui o utilizador confia.
      final perfil = Directory.systemTemp.createTempSync('dartrad_perfil_seg');
      addTearDown(() => perfil.deleteSync(recursive: true));
      ctl.executionTrustStore = p.join(perfil.path, 'confianca_execucao.json'); // fora do projeto, como no IDE
      ctl.confirmExecutionTrust = (report, action) async => true;
      var perguntas = 0;
      tools.confirmRun = () async {
        perguntas++;
        return true;
      };
      final r = await tools.run('executar_app', {});
      expect(r.error, isFalse);
      expect(perguntas, 1);
      expect(flutter.arrancou, 'windows');
    });
  });

  group('M3: num exe release só conta o LaLa instalado', () {
    test('as pastas de desenvolvimento (C:\\Projetos\\…) não contam em release', () {
      final exe = p.join(tmp.path, 'VBC SoftSuite', 'DartRAD Studio', 'dartrad_studio.exe');
      final dev = p.join(tmp.path, 'dev', 'LaLa'), old = p.join(tmp.path, 'old', 'Jarvis');
      File(p.join(dev, 'gui', 'rag.py')).createSync(recursive: true);
      File(p.join(old, 'gui', 'rag.py')).createSync(recursive: true);
      final instalado = p.join(tmp.path, 'VBC SoftSuite', 'LaLa');
      expect(AssistantSettings.defaultJarvisRoot(exe, dev, old, true), instalado,
          reason: 'sem LaLa instalado, a pasta onde o setup o põe; nunca a de desenvolvimento');
      expect(AssistantSettings.defaultJarvisRoot(exe, dev, old, false), dev, reason: 'em depuração, a de desenvolvimento');
      File(p.join(instalado, 'gui', 'rag.py')).createSync(recursive: true);
      expect(AssistantSettings.defaultJarvisRoot(exe, dev, old, true), instalado);
    });

    test('isDevRoot reconhece as pastas de desenvolvimento gravadas por versões antigas', () {
      expect(AssistantSettings.isDevRoot(r'C:\Projetos\Jarvis'), isTrue);
      expect(AssistantSettings.isDevRoot(r'c:\projetos\dartrad studio\lala\'), isTrue);
      expect(AssistantSettings.isDevRoot(r'C:\VBC SoftSuite\LaLa'), isFalse);
    });
  });

  // As cargas não podem ter ":" (inválido num nome de ficheiro do Windows): cada uma cria um ficheiro
  // vazio na pasta de trabalho do processo (a raiz do pacote quando corre pelo flutter test).
  // Os ficheiros eliminados vão para a Reciclagem do utilizador.
  group('H2: eliminar não corre PowerShell vindo do nome', () {
    const marca = 'dartrad_h2_prova';
    final casos = <String, String>{
      'aspas tipográficas ‘ ’':
          'a\u2019, \u2018OnlyErrorDialogs\u2019, \u2018SendToRecycleBin\u2019); New-Item -Name $marca -ItemType File -Force; (\u2018b.txt',
      r'subexpressão $( )': 'a \$(New-Item -Name $marca -ItemType File -Force) b.txt',
      'ponto e vírgula e aspa simples': "a'; New-Item -Name $marca -ItemType File -Force; 'b.txt",
    };
    for (final pasta in [false, true]) {
      for (final caso in casos.entries) {
        test('${pasta ? 'pasta' : 'ficheiro'} com ${caso.key}, dentro de uma pasta com espaços', () async {
          final m = File(p.join(Directory.current.path, marca));
          if (m.existsSync()) m.deleteSync();
          final dir = Directory(p.join(tmp.path, 'pasta com espaços'))..createSync();
          final alvo = p.join(dir.path, caso.value);
          if (pasta) {
            Directory(alvo).createSync();
            File(p.join(alvo, 'dentro.txt')).writeAsStringSync('x');
          } else {
            File(alvo).writeAsStringSync('x');
          }
          expect(FileSystemEntity.typeSync(alvo), isNot(FileSystemEntityType.notFound),
              reason: 'o nome de teste tem de ser válido');
          final resultado = await moveToRecycleBin(alvo);
          final injetado = m.existsSync();
          if (injetado) m.deleteSync();
          expect(injetado, isFalse, reason: 'o nome correu como comando do PowerShell');
          expect(resultado, isNull, reason: 'a eliminação tem de funcionar');
          expect(FileSystemEntity.typeSync(alvo), FileSystemEntityType.notFound);
        }, skip: _soWindows);
      }
    }
  });
}
