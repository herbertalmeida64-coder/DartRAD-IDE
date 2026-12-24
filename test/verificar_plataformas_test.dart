// A verificação na Web e no Android (m6-plataformas-1-3-1): as partes que não precisam de
// máquina — o lançador que escolhe o formulário, as verificações que impedem descargas e a
// leitura dos registos. Os guiões em si (build, Edge, emulador) só correm com a máquina.
import 'dart:io';

import 'package:dartrad_studio/core/meta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/plataformas/comum.dart';

const _mainGerado = '''
// Gerado pelo DartRAD Studio.
import 'package:flutter/material.dart';
import 'rad/dartrad.dart';
import 'forms/form_lista.dart';
import 'forms/form_ficha.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  Application.themeMode = TThemeMode.tmLight;
  Application.run(
    title: 'Clientes',
    mainForm: () => TFormLista(),
    args: args,
  );
}
''';

void main() {
  group('lançador', () {
    test('troca só o formulário principal e guarda o tema e os imports do main gerado', () {
      final l = lancadorDe(_mainGerado, ['FormLista', 'FormFicha'])!;
      expect(l, contains("import 'forms/form_ficha.dart';"));
      expect(l, contains('Application.themeMode = TThemeMode.tmLight;'));
      expect(l, contains('mainForm: _dartradFormulario(args),'));
      expect(l, isNot(contains('mainForm: () => TFormLista(),')));
      expect(l, contains("'FormFicha': () => TFormFicha(),"));
      expect(l, contains("'FormLista': () => TFormLista(),"));
      expect(l, contains(marcadorPronto));
      expect(l, contains('--dartrad-form'));
      expect(l, contains('defaultRouteName'));
    });

    test('sem o mainForm de um main gerado: null (não inventa um lançador)', () {
      expect(lancadorDe('void main() {}', ['Form1']), isNull);
    });

    test('um nome de formulário fora do padrão não entra no código gerado', () {
      expect(() => lancadorDe(_mainGerado, ["Form1'; x();//"]), throwsArgumentError);
    });

    test('só abre sozinho um formulário cujo construtor não pede argumentos', () {
      const semConstrutor = 'class TFormSobre extends TFormSobreBase {\n  void x() {}\n}\n';
      const comArgs = 'class TFormFicha extends TFormFichaBase {\n  TFormFicha(this.tabela, this.indice);\n'
          '  void y() => TFormFicha(a, b).show();\n}\n';
      const opcionais = 'class TFormA extends TFormABase {\n  TFormA({this.titulo = \'\'});\n}\n';
      const obrigatorios = 'class TFormB extends TFormBBase {\n  TFormB({required this.id});\n}\n';
      const vazio = 'class TFormC extends TFormCBase {\n  TFormC() : super();\n}\n';
      expect(abreSozinho(semConstrutor, 'FormSobre'), isTrue);
      expect(abreSozinho(comArgs, 'FormFicha'), isFalse);
      expect(abreSozinho(opcionais, 'FormA'), isTrue);
      expect(abreSozinho(obrigatorios, 'FormB'), isFalse);
      expect(abreSozinho(vazio, 'FormC'), isTrue);
    });

    test('o formulário escolhido vem da rota ou do argumento, e o principal se não houver', () {
      expect(formularioPedido('/FormFicha', const []), 'FormFicha');
      expect(formularioPedido('/', const ['--dartrad-form', 'FormFicha']), 'FormFicha');
      expect(formularioPedido('/', const []), isNull);
    });
  });

  group('sem descargas', () {
    test('o ambiente aponta os artefactos do Flutter para uma porta fechada, sem mudar o servidor do pub', () {
      expect(ambienteSemRede['FLUTTER_STORAGE_BASE_URL'], startsWith('http://127.0.0.1:'));
      // O pub guarda a cache por servidor: outro PUB_HOSTED_URL partia o pub get --offline.
      expect(ambienteSemRede.containsKey('PUB_HOSTED_URL'), isFalse);
    });

    test('o correr só usa a shell para os .bat e .cmd (o flutter e o gradlew), não para o adb nem o emulador', () {
      expect(precisaShell(r'C:\flutter\bin\flutter.bat'), isTrue);
      expect(precisaShell(r'C:\p\android\gradlew.BAT'), isTrue);
      expect(precisaShell(r'C:\x\y.cmd'), isTrue);
      expect(precisaShell(r'C:\Sdk\platform-tools\adb.exe'), isFalse);
      expect(precisaShell(r'C:\Sdk\emulator\emulator.exe'), isFalse);
    });

    test('o ambiente do correr tira a pasta atual da procura dos programas (os filhos dos .bat)', () {
      for (final e in [
        ambienteDoCorrer(),
        ambienteDoCorrer(trancarArtefactos: false),
        ambienteDoCorrer(ambiente: const {'FLUTTER_STORAGE_BASE_URL': 'file:///x'}),
      ]) {
        if (Platform.isWindows) expect(e['NoDefaultCurrentDirectoryInExePath'], '1');
      }
      expect(ambienteDoCorrer()['FLUTTER_STORAGE_BASE_URL'], ambienteSemRede['FLUTTER_STORAGE_BASE_URL']);
      expect(ambienteDoCorrer(trancarArtefactos: false).containsKey('FLUTTER_STORAGE_BASE_URL'), isFalse);
      expect(ambienteDoCorrer(ambiente: const {'FLUTTER_STORAGE_BASE_URL': 'file:///x'})['FLUTTER_STORAGE_BASE_URL'],
          'file:///x');
    });

    test('o matarArvore chama o taskkill do System32, pelo caminho completo', () {
      final (exe, args) = comandoMatarArvore(1234);
      if (Platform.isWindows) {
        expect(p.isAbsolute(exe), isTrue);
        expect(p.basename(exe).toLowerCase(), 'taskkill.exe');
        expect(p.dirname(exe).toLowerCase(), endsWith(r'\system32'));
      }
      expect(args, ['/PID', '1234', '/T', '/F']);
    });

    test('só aceita como captura um PNG', () {
      expect(ehPng([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]), isTrue);
      expect(ehPng('error: device offline'.codeUnits), isFalse);
      expect(ehPng(const []), isFalse);
    });

    test('lê a versão do Gradle do wrapper', () {
      const props = 'distributionBase=GRADLE_USER_HOME\n'
          r'distributionUrl=https\://services.gradle.org/distributions/gradle-9.3.1-all.zip'
          '\n';
      expect(distribuicaoGradle(props), 'gradle-9.3.1-all');
      expect(distribuicaoGradle('nada=1'), isNull);
    });

    test('o Gradle conta como em cache só com a marca .ok do wrapper', () {
      final home = Directory.systemTemp.createTempSync('gradle_home_');
      addTearDown(() => home.deleteSync(recursive: true));
      final dist = Directory(p.join(home.path, 'wrapper', 'dists', 'gradle-9.3.1-all', 'abc'))
        ..createSync(recursive: true);
      expect(gradleEmCache('gradle-9.3.1-all', home.path), isFalse, reason: 'só a pasta');
      File(p.join(dist.path, 'gradle-9.3.1-all.zip.ok')).writeAsStringSync('');
      expect(gradleEmCache('gradle-9.3.1-all', home.path), isTrue);
      expect(gradleEmCache('gradle-8.0-all', home.path), isFalse);
    });

    test('reconhece a falha do --offline e diz o que falta', () {
      const out = '> Could not resolve all files for configuration\n'
          '   > No cached version of com.android.tools.build:gradle:8.1.0 available for offline mode.\n';
      expect(faltaEmCache(out), contains('com.android.tools.build:gradle:8.1.0'));
      expect(faltaEmCache('BUILD SUCCESSFUL in 40s'), isNull);
    });
  });

  group('marcador', () {
    const limite = Duration(seconds: 90);
    test('pronto só com o nome do formulário pedido', () {
      final c = Captura('FormFicha')..marcarPronto('I/flutter: $marcadorPronto FormFicha\n', limite);
      expect(c.pronto, isTrue);
      expect(c.erros, isEmpty);
    });

    test('se abriu o principal, a rota não chegou: erro, não pronto', () {
      final c = Captura('FormFicha')..marcarPronto('I/flutter: $marcadorPronto (principal)\n', limite);
      expect(c.pronto, isFalse);
      expect(c.erros.single, contains('principal'));
    });

    test('sem marcador: erro com o limite', () {
      final c = Captura('FormFicha')..marcarPronto('', limite);
      expect(c.pronto, isFalse);
      expect(c.erros.single, contains('90 s'));
    });
  });

  group('Android', () {
    test('lê o applicationId e o namespace do build.gradle(.kts)', () {
      const kts = 'android {\n    namespace = "com.dartrad.clientes"\n'
          '    defaultConfig {\n        applicationId = "com.dartrad.clientes"\n';
      expect(applicationIdDe(kts), 'com.dartrad.clientes');
      expect(namespaceDe(kts), 'com.dartrad.clientes');
      const groovy = "android {\n  namespace 'a.b'\n  defaultConfig {\n    applicationId 'a.b.c'\n";
      expect(applicationIdDe(groovy), 'a.b.c');
      expect(namespaceDe(groovy), 'a.b');
    });

    test('o emulador arranca a frio e sem rede; o --gpu-software junta -gpu swiftshader_indirect', () {
      const base = ['-avd', 'X', '-no-snapshot', '-no-boot-anim', '-no-audio', '-dns-server', '127.0.0.1'];
      expect(argumentosEmulador('X'), base);
      expect(argumentosEmulador('X', gpuSoftware: true), [...base, '-gpu', 'swiftshader_indirect']);
      expect(gpuSoftwarePedido(['verificar', 'p', '--android', '--gpu-software']), isTrue);
      expect(gpuSoftwarePedido(['verificar', 'p', '--android']), isFalse);
      expect(gpuSoftwarePedido(['--gpu-softwares']), isFalse);
    });

    test('o --sem-janela junta -no-window; as capturas vêm do adb, não da janela', () {
      const base = ['-avd', 'X', '-no-snapshot', '-no-boot-anim', '-no-audio', '-dns-server', '127.0.0.1'];
      expect(argumentosEmulador('X', semJanela: true), [...base, '-no-window']);
      expect(argumentosEmulador('X', gpuSoftware: true, semJanela: true),
          [...base, '-gpu', 'swiftshader_indirect', '-no-window']);
      expect(semJanelaPedido(['verificar', 'p', '--android', '--sem-janela']), isTrue);
      expect(semJanelaPedido(['verificar', 'p', '--android']), isFalse);
      expect(semJanelaPedido(['--sem-janelas']), isFalse);
      // A captura é o framebuffer do dispositivo, pelo adb: não depende de haver janela.
      expect(argumentosScreencap('emulator-5554'), ['-s', 'emulator-5554', 'exec-out', 'screencap', '-p']);
    });

    test('depois do arranque o emulador fica sem rede: modo de avião, e o wifi e os dados como recurso', () {
      expect(comandosSemRede('emulator-5554'), [
        ['-s', 'emulator-5554', 'shell', 'cmd', 'connectivity', 'airplane-mode', 'enable'],
        ['-s', 'emulator-5554', 'shell', 'svc', 'wifi', 'disable'],
        ['-s', 'emulator-5554', 'shell', 'svc', 'data', 'disable'],
      ]);
    });

    test('depois do svc, a rede só conta como desligada com o wifi_on e o mobile_data a 0', () {
      expect(comandosEstadoRede('emulator-5554'), [
        ['-s', 'emulator-5554', 'shell', 'settings', 'get', 'global', 'wifi_on'],
        ['-s', 'emulator-5554', 'shell', 'settings', 'get', 'global', 'mobile_data'],
      ]);
      expect(redeDesligada('0\n', '0\r\n'), isTrue);
      expect(redeDesligada('1', '0'), isFalse);
      expect(redeDesligada('0', '1'), isFalse);
      expect(redeDesligada('null', '0'), isFalse, reason: 'sem valor não prova nada');
      expect(redeDesligada('', ''), isFalse);
    });

    test('sem o Android SDK, a mensagem manda pôr o ANDROID_HOME (o LOCALAPPDATA pode ser o temporário)', () {
      expect(semSdk, contains('ANDROID_HOME'));
      expect(semSdk, contains('LOCALAPPDATA'));
    });

    test('os dispositivos prontos do adb devices', () {
      const out = 'List of devices attached\nemulator-5554\tdevice\nR58M\tunauthorized\n\n';
      expect(dispositivosAdb(out), ['emulator-5554']);
    });

    test('linhas de erro do registo, sem o aviso da rota inicial que o lançador provoca', () {
      expect(linhaDeErro('E/flutter ( 1234): [ERROR] Unhandled Exception: boom'), isTrue);
      expect(linhaDeErro('══╡ EXCEPTION CAUGHT BY RENDERING LIBRARY ╞══'), isTrue);
      expect(linhaDeErro('I/flutter ( 1234): A RenderFlex overflowed by 12 pixels'), isTrue);
      expect(linhaDeErro('I/flutter ( 1234): Could not navigate to initial route.'), isFalse);
      expect(linhaDeErro('I/flutter ( 1234): $marcadorPronto FormLista'), isFalse);
    });
  });

  group('projeto dos componentes', () {
    test('um formulário por componente visível que se põe sozinho num formulário', () {
      final r = formulariosDosComponentes(radComponents, comUnidades: false);
      final tipos = [for (final f in r.incluidos) f.tipo];
      expect(tipos, contains('TButton'));
      expect(tipos, isNot(contains('TTabSheet')), reason: 'só existe dentro de um TPageControl');
      expect(tipos, isNot(contains('TNavItem')), reason: 'só existe dentro de uma TNavigationBar');
      for (final m in radComponents.where((m) => m.unit != null)) {
        expect(tipos, isNot(contains(m.type)), reason: '${m.type}: pede um pacote (fica no outro projeto)');
      }
      final fora = {for (final s in r.fora) s.tipo: s.motivo};
      expect(fora['TTabSheet'], isNotNull);
      expect(fora.keys, containsAll([for (final m in radComponents.where((m) => m.nonVisual && m.unit == null)) m.type]));
      // Cada componente fica num caso: incluído ou fora com o motivo.
      expect(r.incluidos.length + r.fora.length, radComponents.length);
    });

    test('com unidades: só os componentes dos pacotes à parte', () {
      final r = formulariosDosComponentes(radComponents, comUnidades: true);
      expect(r.incluidos, isNotEmpty);
      expect(r.incluidos.every((f) => radMeta[f.tipo]!.unit != null), isTrue);
    });

    test('o formulário de cada componente tem o nome, as medidas de criação e o texto', () {
      final r = formulariosDosComponentes(radComponents, comUnidades: false);
      final b = r.incluidos.firstWhere((f) => f.tipo == 'TButton');
      expect(b.formulario, 'FormButton');
      final json = b.modelo().toJson();
      expect(json['type'], 'TForm');
      final filho = (json['children']! as List).single as Map;
      expect(filho['type'], 'TButton');
      expect((filho['props'] as Map)['Width'], radMeta['TButton']!.width.toInt());
    });
  });
}
