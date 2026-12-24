// m5-ide-1-3-71 (D1-bis): o IDE pergunta ao PRÓPRIO Flutter que dispositivos Web há (`flutter devices --machine`) em
// vez de adivinhar pelo disco ou pelo registo (o Flutter só lista o Edge depois de ele ter sido aberto uma vez). Com o
// chrome na lista ⇒ -d chrome; com o edge ⇒ -d edge; nenhum, pergunta que falha ou que passa do tempo ⇒ web-server. O
// JSON vem de fora: só os ids «chrome» e «edge» (literais) de dispositivos Web e suportados contam, e nada do JSON
// entra no comando. O resultado fica em cache na sessão e renova-se quando uma execução falha.
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/run_target.dart';
import 'package:dartrad_studio/core/web_browser.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

const _caps =
    '"capabilities":{"hotReload":true,"hotRestart":true,"screenshot":false,"fastStart":false,"flutterExit":true,"hardwareRendering":true,"startPaused":true}';
const _windows =
    '{"name":"Windows (desktop)","id":"windows","isSupported":true,"targetPlatform":"windows-x64","emulator":false,"sdk":"Microsoft Windows [Version 10.0.26100.1742]",$_caps}';
const _chrome =
    '{"name":"Chrome (web)","id":"chrome","isSupported":true,"targetPlatform":"web-javascript","emulator":false,"sdk":"Google Chrome 141.0.7390.55",$_caps}';
const _edge =
    '{"name":"Edge (web)","id":"edge","isSupported":true,"targetPlatform":"web-javascript","emulator":false,"sdk":"Microsoft Edge 141.0.3537.71",$_caps}';
const _edgeNaoSuportado =
    '{"name":"Edge (web)","id":"edge","isSupported":false,"targetPlatform":"web-javascript","emulator":false,"sdk":"Microsoft Edge 141.0.3537.71",$_caps}';

/// A saída do `flutter devices --machine` (com as linhas de aviso que o Flutter por vezes escreve antes do JSON).
String _saida(List<String> itens) =>
    'Waiting for another flutter command to release the startup lock...\n[\n  ${itens.join(',\n  ')}\n]\n';

List<RunDevice> _lista(List<String> itens) => parseFlutterDevices(_saida(itens));

void main() {
  group('chooseWebBrowser (com saídas do flutter devices --machine)', () {
    test('com o Chrome e o Edge listados ⇒ chrome', () {
      expect(chooseWebBrowser(_lista([_windows, _chrome, _edge])), WebBrowser.chrome);
    });

    test('só o Edge listado (Windows só com o Edge, já aberto uma vez) ⇒ edge', () {
      expect(chooseWebBrowser(_lista([_windows, _edge])), WebBrowser.edge);
    });

    test('o Edge instalado mas nunca aberto (o Flutter não o lista) ⇒ null (web-server)', () {
      expect(chooseWebBrowser(_lista([_windows])), isNull);
    });

    test('o Edge listado mas não suportado ⇒ null', () {
      expect(chooseWebBrowser(_lista([_windows, _edgeNaoSuportado])), isNull);
    });

    test('JSON estragado, vazio ou sem lista ⇒ null', () {
      for (final lixo in ['', 'nada a ver', '[ {"id": "edge" ', '{"id":"edge"}', '[1,2,3]', '[null]', '[{"id": 7}]']) {
        expect(chooseWebBrowser(parseFlutterDevices(lixo)), isNull, reason: lixo);
      }
    });

    test('só os ids literais «chrome» e «edge» de dispositivos Web contam (o resto do JSON é dados)', () {
      const hostil1 = '{"name":"x","id":"edge&calc","isSupported":true,"targetPlatform":"web-javascript"}';
      const hostil2 = '{"name":"x","id":"Edge","isSupported":true,"targetPlatform":"web-javascript"}';
      const hostil3 = '{"name":"x","id":"chrome","isSupported":true,"targetPlatform":"android-arm64"}';
      const hostil4 = '{"name":"edge","id":"web-server","isSupported":true,"targetPlatform":"web-javascript"}';
      const hostil5 = '{"name":"chrome","id":"chrome ","isSupported":true,"targetPlatform":"web-javascript"}';
      expect(chooseWebBrowser(_lista([_windows, hostil1, hostil2, hostil3, hostil4, hostil5])), isNull);
    });
  });

  group('a saída REAL do flutter devices --machine (um PC com o Edge e sem o Chrome)', () {
    // Tal como o Flutter a escreveu: o JSON primeiro e o texto da telemetria (do primeiro arranque) DEPOIS.
    final real = File('test/fixtures/flutter_devices_real_pc.txt').readAsStringSync();

    test('o JSON lê-se: windows e edge, sem chrome ⇒ edge', () {
      final lista = parseFlutterDevices(real);
      expect([for (final d in lista) d.id], ['windows', 'edge']);
      expect(lista.last.kind, 'web');
      expect(chooseWebBrowser(lista), WebBrowser.edge);
    });

    test('com texto com «]» e «[x]» a seguir ao JSON continua a ler-se', () {
      expect(chooseWebBrowser(parseFlutterDevices('$real\nVeja [a página] e [x]]\n')), WebBrowser.edge);
    });

    test('com um aviso «[x]» antes do JSON também', () {
      expect(chooseWebBrowser(parseFlutterDevices('Aviso [x] antes\n$real')), WebBrowser.edge);
    });

    test('no controlador: o F9 do alvo «chrome» corre com -d edge, e o .radproj fica como está', () async {
      final dir = Directory.systemTemp.createTempSync('dartrad_real');
      addTearDown(() => dir.deleteSync(recursive: true));
      final tool = _Tool()..found = parseFlutterDevices(real);
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: tool);
      ctl.confirmExecutionTrust = (report, action) async => true;
      ctl.executionTrustStore =
          '${Directory.systemTemp.path}/confianca_real_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json';
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      ctl.project!.runDevice = 'chrome';
      ctl.webBrowserProbe = ctl.webBrowserFromFlutter;
      await ctl.run();
      expect(tool.started, 'edge');
      expect(ctl.project!.runDevice, 'chrome');
    });
  });

  group('teto de tamanho da saída do flutter devices', () {
    test('uma saída acima de 256 KB dá a lista vazia (⇒ web-server), mesmo com JSON bom lá dentro', () {
      expect(maxFlutterDevicesOutput, 256 * 1024);
      final enorme = '${_saida([_windows, _chrome])}${'x' * (maxFlutterDevicesOutput + 1)}';
      expect(parseFlutterDevices(enorme), isEmpty);
    });

    test('abaixo do teto lê-se na mesma', () {
      final cabe = '${_saida([_windows, _chrome])}${'x' * 1000}';
      expect(chooseWebBrowser(parseFlutterDevices(cabe)), WebBrowser.chrome);
    });

    test('no limite exato ainda se lê', () {
      final base = _saida([_windows, _edge]);
      final noLimite = base + 'y' * (maxFlutterDevicesOutput - base.length);
      expect(noLimite.length, maxFlutterDevicesOutput);
      expect(chooseWebBrowser(parseFlutterDevices(noLimite)), WebBrowser.edge);
    });
  });

  group('parseFlutterDevices com avisos à volta do JSON', () {
    test('uma linha de aviso com «[x]» antes do JSON não estraga a lista', () {
      final saida = 'Warning: o canal [stable] mudou [x]\n${_saida([_windows, _chrome])}';
      expect(chooseWebBrowser(parseFlutterDevices(saida)), WebBrowser.chrome);
    });

    test('um aviso com «]» depois do JSON também não', () {
      final saida = '${_saida([_windows, _edge])}Veja [a documentação] em https://docs.flutter.dev/x]\n';
      expect(chooseWebBrowser(parseFlutterDevices(saida)), WebBrowser.edge);
    });

    test('avisos com parênteses retos antes e depois', () {
      final saida = '[!] aviso\n${_saida([_windows, _chrome])}[✓] fim [ok]\n';
      expect(chooseWebBrowser(parseFlutterDevices(saida)), WebBrowser.chrome);
    });

    test('só avisos, sem JSON: lista vazia', () {
      expect(parseFlutterDevices('Warning: [x] [y]\nnada'), isEmpty);
    });
  });

  group('o F9 no alvo Web, perguntando ao Flutter', () {
    late Directory dir;
    late _Tool tool;
    late StudioController ctl;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dartrad_webdev');
      tool = _Tool();
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: tool);
      ctl.confirmExecutionTrust = (report, action) async => true;
      ctl.executionTrustStore =
          '${Directory.systemTemp.path}/confianca_webdev_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json';
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      ctl.project!.runDevice = 'chrome';
      ctl.webBrowserProbe = ctl.webBrowserFromFlutter;
    });
    tearDown(() {
      ideLanguage.value = 'pt';
      dir.deleteSync(recursive: true);
    });

    test('com o Chrome listado: -d chrome, e o .radproj fica com «chrome»', () async {
      tool.found = _lista([_windows, _chrome, _edge]);
      await ctl.run();
      expect(tool.started, 'chrome');
      expect(ctl.project!.runDevice, 'chrome');
    });

    test('só o Edge listado: -d edge e a nota', () async {
      tool.found = _lista([_windows, _edge]);
      await ctl.run();
      expect(tool.started, 'edge');
      expect(ctl.messages.map((m) => m.text), contains('O Chrome não foi encontrado: a app abre no Edge.'));
    });

    test('nenhum listado: web-server com a mensagem acertada (pt)', () async {
      tool.found = _lista([_windows]);
      await ctl.run();
      expect(tool.started, 'web-server');
      expect(
        ctl.messages.map((m) => m.text),
        contains(
          'Não encontrei um navegador que o Flutter possa usar (Chrome ou Edge): a app serve-se neste computador e abre-se no navegador por omissão.',
        ),
      );
    });

    test('diz nas Mensagens que está a perguntar ao Flutter, só quando pergunta (não com a cache)', () async {
      tool.found = _lista([_windows, _chrome]);
      await ctl.run();
      final aviso = ctl.messages.where((m) => m.text == 'A procurar um navegador para a Web…');
      expect(aviso, hasLength(1));
      await ctl.run();
      expect(ctl.messages.where((m) => m.text == 'A procurar um navegador para a Web…'), hasLength(1));
    });

    test('a mensagem de procura em inglês', () async {
      ideLanguage.value = 'en';
      tool.found = _lista([_windows, _chrome]);
      await ctl.run();
      expect(ctl.messages.map((m) => m.text), contains('Looking for a browser for the web…'));
    });

    test('o alvo Windows não diz que procura navegador', () async {
      ctl.project!.runDevice = 'windows';
      await ctl.run();
      expect(ctl.messages.map((m) => m.text), isNot(contains('A procurar um navegador para a Web…')));
    });

    test('nenhum listado: a mesma mensagem em inglês', () async {
      ideLanguage.value = 'en';
      tool.found = _lista([_windows]);
      await ctl.run();
      expect(
        ctl.messages.map((m) => m.text),
        contains(
          'No browser that Flutter can use (Chrome or Edge) was found: the app is served on this computer and opens in the default browser.',
        ),
      );
    });

    test('a pergunta falha (o flutter não arranca): web-server', () async {
      tool.error = const ProcessException('flutter', ['devices']);
      await ctl.run();
      expect(tool.started, 'web-server');
    });

    test('a pergunta passa do tempo: web-server, sem esperar para sempre', () async {
      ctl.webDevicesTimeout = const Duration(milliseconds: 50);
      tool.never = true;
      await ctl.run().timeout(const Duration(seconds: 10));
      expect(tool.started, 'web-server');
    });

    test('a saída que não se entende dá web-server', () async {
      tool.found = parseFlutterDevices('isto não é JSON');
      await ctl.run();
      expect(tool.started, 'web-server');
    });

    test('cache na sessão: duas execuções, uma só pergunta', () async {
      tool.found = _lista([_windows, _chrome]);
      await ctl.run();
      tool.started = null;
      await ctl.run();
      expect(tool.started, 'chrome');
      expect(tool.perguntas, 1);
    });

    test('a cache renova-se quando uma execução falha', () async {
      tool.found = _lista([_windows, _edge]);
      tool.exitCode = 1;
      await ctl.run();
      expect(tool.perguntas, 1);
      tool.found = _lista([_windows, _chrome]);
      tool.exitCode = null;
      await ctl.run();
      expect(tool.perguntas, 2);
      expect(tool.started, 'chrome');
    });

    test('uma execução que acaba bem não renova a cache', () async {
      tool.found = _lista([_windows, _chrome]);
      tool.exitCode = 0;
      await ctl.run();
      await ctl.run();
      expect(tool.perguntas, 1);
    });

    test('o resultado nulo (falha ou tempo) não fica em cache: a próxima execução Web pergunta outra vez', () async {
      tool.error = const ProcessException('flutter', ['devices']);
      await ctl.run();
      expect(tool.started, 'web-server');
      expect(tool.perguntas, 1);
      tool.error = null;
      tool.found = _lista([_windows, _chrome]);
      tool.started = null;
      await ctl.run();
      expect(tool.perguntas, 2);
      expect(tool.started, 'chrome');
    });

    test('«nenhum navegador listado» também não fica em cache', () async {
      tool.found = _lista([_windows]);
      await ctl.run();
      expect(tool.started, 'web-server');
      tool.found = _lista([_windows, _edge]);
      await ctl.run();
      expect(tool.perguntas, 2);
      expect(tool.started, 'edge');
    });

    test('a cache vale só para o projeto aberto: reabrir o projeto pergunta outra vez', () async {
      tool.found = _lista([_windows, _chrome]);
      await ctl.run();
      expect(tool.perguntas, 1);
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      ctl.project!.runDevice = 'chrome';
      tool.found = _lista([_windows, _edge]);
      await ctl.run();
      expect(tool.perguntas, 2);
      expect(tool.started, 'edge');
    });

    test('o alvo Windows nunca pergunta ao Flutter pelos navegadores', () async {
      ctl.project!.runDevice = 'windows';
      tool.found = _lista([_windows]);
      await ctl.run();
      expect(tool.perguntas, 0);
      expect(tool.started, 'windows');
    });

    test('um alvo «edge» escolhido na lista não pergunta nada', () async {
      ctl.project!.runDevice = 'edge';
      await ctl.run();
      expect(tool.perguntas, 0);
      expect(tool.started, 'edge');
    });
  });
}

class _Tool extends FlutterTool {
  _Tool() : super('flutter');
  List<RunDevice> found = const [];
  Object? error;
  bool never = false;
  int perguntas = 0;
  String? started;
  int? exitCode;

  @override
  Future<List<RunDevice>> devices() async {
    perguntas++;
    if (never) return Completer<List<RunDevice>>().future;
    final e = error;
    if (e != null) throw e;
    return found;
  }

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async {
    started = device;
    final code = exitCode;
    if (code != null) onExit(code);
  }
}
