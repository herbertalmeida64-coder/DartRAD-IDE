// m5-ide-1-3-71: o alvo Web (F9 com «Chrome») com a escolha do navegador já decidida (a sonda é trocada nos testes; a
// escolha pelo Flutter está em web_flutter_devices_test): com o Chrome, -d chrome; com o Edge, -d edge; sem nenhum,
// -d web-server e o endereço abre-se no navegador por omissão do Windows. Se a app termina com erro, a mensagem diz
// porquê. O projeto continua a guardar «chrome» como alvo.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/web_browser.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('servedWebUrl', () {
    test('lê o endereço de «is being served at»', () {
      expect(servedWebUrl('lib/main.dart is being served at http://localhost:8080'), Uri.parse('http://localhost:8080'));
      expect(servedWebUrl('x is being served at http://127.0.0.1:9/'), Uri.parse('http://127.0.0.1:9/'));
      expect(servedWebUrl('x is being served at http://[::1]:7'), Uri.parse('http://[::1]:7'));
    });

    test('só caminho vazio ou «/», sem query nem fragmento (o Flutter imprime só http://localhost:PORTA)', () {
      expect(servedWebUrl('x is being served at http://localhost:8080/'), isNotNull);
      for (final l in [
        'x is being served at http://localhost:8080/a/b',
        'x is being served at http://localhost:8080/?x=1',
        'x is being served at http://localhost:8080?x=1',
        'x is being served at http://localhost:8080/#f',
        'x is being served at http://localhost:8080#f',
        'x is being served at http://localhost:8080/..',
      ]) {
        expect(servedWebUrl(l), isNull, reason: l);
      }
    });

    test('valida o texto cru, antes de o Uri o normalizar (só http://host:porta ou http://host:porta/)', () {
      for (final l in [
        'x is being served at http://localhost:8080/..',
        'x is being served at http://localhost:8080/.',
        'x is being served at http://localhost:8080/./',
        'x is being served at http://localhost:8080//',
        'x is being served at http://localhost:8080/%2e%2e',
        'x is being served at http://localhost:8080.',
        'x is being served at http://localhost:8080,',
        'x is being served at http://localhost:0',
        'x is being served at http://localhost:99999',
        'x is being served at http://LOCALHOST:8080',
        'x is being served at http://localhost:08080x',
      ]) {
        expect(servedWebUrl(l), isNull, reason: l);
      }
      expect(servedWebUrl('x is being served at http://localhost:65535'), Uri.parse('http://localhost:65535'));
      expect(servedWebUrl('x is being served at http://localhost:1/'), Uri.parse('http://localhost:1/'));
    });

    test('tira as sequências ANSI antes de ler o endereço', () {
      expect(
        servedWebUrl('\u001b[32mlib/main.dart is being served at \u001b[1mhttp://localhost:8080\u001b[0m'),
        Uri.parse('http://localhost:8080'),
      );
      expect(servedWebUrl('x is being served at http://localhost:8\u001b[31m080'), Uri.parse('http://localhost:8080'));
    });

    test('recusa o que não é http de localhost com porta, sem utilizador', () {
      for (final l in [
        'x is being served at https://localhost:1',
        'x is being served at http://exemplo.com:80',
        'x is being served at http://localhost',
        'x is being served at http://localhost.evil.com:80',
        'x is being served at http://u:p@localhost:80',
        'x is being served at file:///C:/x',
        'nada a ver',
      ]) {
        expect(servedWebUrl(l), isNull, reason: l);
      }
    });
  });

  group('o F9 no alvo Web', () {
    late Directory dir;
    late _Tool tool;
    late StudioController ctl;

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('dartrad_edge');
      tool = _Tool();
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: tool);
      ctl.confirmExecutionTrust = (report, action) async => true;
      ctl.executionTrustStore =
          '${Directory.systemTemp.path}/confianca_edge_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json';
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      ctl.project!.runDevice = 'chrome';
    });
    tearDown(() {
      ideLanguage.value = 'pt';
      dir.deleteSync(recursive: true);
    });

    test('sem sonda (os testes) corre como está: chrome', () async {
      await ctl.run();
      expect(tool.started, 'chrome');
    });

    test('só o Edge: corre com -d edge, avisa e o projeto continua com «chrome»', () async {
      ctl.webBrowserProbe = () async => WebBrowser.edge;
      await ctl.run();
      expect(tool.started, 'edge');
      expect(ctl.messages.map((m) => m.text), contains('> flutter run -d edge'));
      expect(ctl.messages.map((m) => m.text), contains('O Chrome não foi encontrado: a app abre no Edge.'));
      expect(ctl.project!.runDevice, 'chrome');
    });

    test('com o Chrome: corre com -d chrome e não avisa de nada', () async {
      ctl.webBrowserProbe = () async => WebBrowser.chrome;
      await ctl.run();
      expect(tool.started, 'chrome');
      expect(ctl.messages.map((m) => m.text), isNot(contains('O Chrome não foi encontrado: a app abre no Edge.')));
    });

    test('nenhum dos dois: corre com -d web-server e diz que abre no navegador por omissão', () async {
      ctl.webBrowserProbe = () async => null;
      await ctl.run();
      expect(tool.started, 'web-server');
      expect(ctl.messages.map((m) => m.text), contains('> flutter run -d web-server'));
      expect(
        ctl.messages.map((m) => m.text),
        contains('Não encontrei um navegador que o Flutter possa usar (Chrome ou Edge): a app serve-se neste computador e abre-se no navegador por omissão.'),
      );
      expect(ctl.project!.runDevice, 'chrome');
    });

    test('em inglês', () async {
      ideLanguage.value = 'en';
      ctl.webBrowserProbe = () async => null;
      await ctl.run();
      expect(
        ctl.messages.map((m) => m.text),
        contains('No browser that Flutter can use (Chrome or Edge) was found: the app is served on this computer and opens in the default browser.'),
      );
    });

    group('o endereço do web-server', () {
      const served = r'lib\main.dart is being served at http://localhost:54321';

      test('abre-se uma vez no navegador por omissão', () async {
        final abertos = <Uri>[];
        ctl.webOpenUrl = (u) async {
          abertos.add(u);
          return true;
        };
        ctl.webBrowserProbe = () async => null;
        tool.lines = [(served, false), (served, false)];
        await ctl.run();
        expect(abertos, [Uri.parse('http://localhost:54321')]);
      });

      test('só endereços http de localhost com porta; o resto nunca se abre', () async {
        final abertos = <Uri>[];
        ctl.webOpenUrl = (u) async {
          abertos.add(u);
          return true;
        };
        ctl.webBrowserProbe = () async => null;
        tool.lines = [
          ('x is being served at https://localhost:1', false),
          ('x is being served at http://exemplo.com:80', false),
          ('x is being served at http://localhost', false),
          ('x is being served at http://localhost.evil.com:80', false),
          ('x is being served at http://u:p@localhost:80', false),
          ('x is being served at file:///C:/Windows/System32/calc.exe', false),
        ];
        await ctl.run();
        expect(abertos, isEmpty);
      });

      test('sem a função de abrir (os testes) não abre nada nem rebenta', () async {
        ctl.webBrowserProbe = () async => null;
        tool.lines = [(served, false)];
        await ctl.run();
        expect(tool.started, 'web-server');
      });

      test('uma linha com cores ANSI à volta do endereço também abre', () async {
        final abertos = <Uri>[];
        ctl.webOpenUrl = (u) async {
          abertos.add(u);
          return true;
        };
        ctl.webBrowserProbe = () async => null;
        tool.lines = [('\u001b[32mx is being served at http://localhost:54321\u001b[0m', false)];
        await ctl.run();
        expect(abertos, [Uri.parse('http://localhost:54321')]);
      });

      test('com o Chrome, a linha do endereço não abre nada', () async {
        final abertos = <Uri>[];
        ctl.webOpenUrl = (u) async {
          abertos.add(u);
          return true;
        };
        ctl.webBrowserProbe = () async => WebBrowser.chrome;
        tool.lines = [(served, false)];
        await ctl.run();
        expect(abertos, isEmpty);
      });
    });

    group('quando a app termina com erro', () {
      test('diz o código e o motivo (as últimas linhas de erro), em pt', () async {
        tool.lines = [('A compilar…', false), ('Error: Unable to start Chrome.', true), ('Application ended', true)];
        tool.exitCode = 1;
        await ctl.run();
        expect(
          ctl.messages.last.text,
          'Aplicação terminada com erro (código 1). Motivo: Error: Unable to start Chrome. · Application ended',
        );
        expect(ctl.messages.last.kind, MsgKind.warning);
      });

      test('em inglês', () async {
        ideLanguage.value = 'en';
        tool.lines = [('Error: Unable to start Chrome.', true)];
        tool.exitCode = 1;
        await ctl.run();
        expect(ctl.messages.last.text, 'Application ended with an error (code 1). Reason: Error: Unable to start Chrome.');
      });

      test('o motivo vem limpo de caracteres de controlo e curto, e só as 2 últimas linhas', () async {
        tool.lines = [('Error: primeira', true), ('Error: a\u001b[31mb${'x' * 400}', true), ('Error: terceira', true)];
        tool.exitCode = 2;
        await ctl.run();
        final t = ctl.messages.last.text;
        expect(t, startsWith('Aplicação terminada com erro (código 2). Motivo: '));
        expect(t, isNot(contains('primeira')));
        expect(t, isNot(contains('\u001b')));
        expect(t.length, lessThan(420));
      });

      test('o motivo vem sem ANSI, sem caracteres C1 e sem controlo de direção do texto (Trojan Source)', () async {
        tool.lines = [('Error: a\u001b[31mb\u202Ec\u0085d\u2066e\u200Bf\uFEFFg', true)];
        tool.exitCode = 1;
        await ctl.run();
        final t = ctl.messages.last.text;
        expect(t, startsWith('Aplicação terminada com erro (código 1). Motivo: Error: ab'));
        for (final c in ['\u001b', '[31m', '\u202E', '\u0085', '\u2066', '\u200B', '\uFEFF']) {
          expect(t, isNot(contains(c)), reason: c.codeUnits.toString());
        }
        expect(t, contains('c'));
        expect(t, contains('g'));
      });

      test('o motivo nunca traz caminhos absolutos nem a conta (como se vê em C:\\Users\\Maria Silva\\…)', () async {
        tool.lines = [
          (r'C:\Users\Maria Silva\proj\lib\main.dart:5:3: Error: boom', true),
          ('file:///C:/Users/Maria/proj/lib/main.dart:7:1: Error: bang', true),
        ];
        tool.exitCode = 1;
        await ctl.run();
        final t = ctl.messages.last.text;
        expect(t, startsWith('Aplicação terminada com erro (código 1). Motivo: '));
        expect(t, isNot(contains('Maria')));
        expect(t, isNot(contains('Silva')));
        expect(t, isNot(contains(r':\')));
        expect(t, contains('main.dart:5:3: Error: boom'));
        expect(t, contains('main.dart:7:1: Error: bang'));
      });

      test('a pasta do projeto vira «<projeto>»', () async {
        final d = ctl.project!.dir;
        tool.lines = [('$d${Platform.pathSeparator}lib${Platform.pathSeparator}main.dart:5:3: Error: boom', true)];
        tool.exitCode = 1;
        await ctl.run();
        final t = ctl.messages.last.text;
        expect(t, contains('<projeto>'));
        expect(t, isNot(contains(dir.path)));
      });

      test('sem nenhuma linha de erro, a mensagem de sempre', () async {
        tool.lines = [('A compilar…', false)];
        tool.exitCode = 1;
        await ctl.run();
        expect(ctl.messages.last.text, 'Aplicação terminada (código 1).');
      });

      test('código 0: a mensagem de sempre, mesmo com linhas de erro antes', () async {
        tool.lines = [('Error: aviso antigo', true)];
        tool.exitCode = 0;
        await ctl.run();
        expect(ctl.messages.last.text, 'Aplicação terminada (código 0).');
      });
    });

    test('o alvo Windows não consulta a sonda', () async {
      var chamadas = 0;
      ctl.webBrowserProbe = () async {
        chamadas++;
        return null;
      };
      ctl.project!.runDevice = 'windows';
      await ctl.run();
      expect(chamadas, 0);
      expect(tool.started, 'windows');
    });

    test('um alvo «edge» escolhido na lista não se mexe', () async {
      ctl.webBrowserProbe = () async => null;
      ctl.project!.runDevice = 'edge';
      await ctl.run();
      expect(tool.started, 'edge');
    });

    test('uma sonda que falha não impede de correr: segue como chrome', () async {
      ctl.webBrowserProbe = () async => throw const FileSystemException('sem acesso');
      await ctl.run();
      expect(tool.started, 'chrome');
    });
  });
}

class _Tool extends FlutterTool {
  _Tool() : super('flutter');
  String? started;

  /// As linhas (texto, é-erro) que o `flutter run` escreve e o código com que acaba (null: fica a correr).
  List<(String, bool)> lines = const [];
  int? exitCode;

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async {
    started = device;
    for (final (text, isError) in lines) {
      onLine(text, isError);
    }
    final code = exitCode;
    if (code != null) onExit(code);
  }
}
