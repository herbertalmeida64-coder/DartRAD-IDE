// A verificação no Android: arranca o emulador (se não houver um aberto), compila o APK de
// depuração com o `gradlew --offline`, instala-o com o adb e tira uma captura de cada
// formulário (`adb exec-out screencap`), com o registo de erros do logcat.
//
// Nada se descarrega: antes do gradlew confirma-se que a distribuição do Gradle que o wrapper
// pede já está em cache (o wrapper descarregava-a antes de ler o --offline), e o Gradle
// corre com --offline (uma dependência que falte faz falhar, com o nome dela).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'comum.dart';

/// O AVD que a máquina tem (inventário de 08/12/2026).
const avdPorOmissao = 'Medium_Phone_API_37.0';

/// A pasta do Android SDK (ANDROID_HOME, ANDROID_SDK_ROOT ou a do Android Studio).
String? pastaSdk() {
  final env = Platform.environment;
  for (final d in [env['ANDROID_HOME'], env['ANDROID_SDK_ROOT'],
      if (env['LOCALAPPDATA'] case final l?) p.join(l, 'Android', 'Sdk')]) {
    if (d != null && d.isNotEmpty && Directory(d).existsSync()) return d;
  }
  return null;
}

class Android {
  Android(this.sdk, {this.registo});
  final String sdk;
  final void Function(String)? registo;

  String get adb => p.join(sdk, 'platform-tools', Platform.isWindows ? 'adb.exe' : 'adb');
  String get emulador => p.join(sdk, 'emulator', Platform.isWindows ? 'emulator.exe' : 'emulator');

  Process? _emuladorNosso;

  Future<Saida> _adb(List<String> args, {Duration limite = const Duration(seconds: 60)}) =>
      correr(adb, args, cwd: sdk, limite: limite);

  /// Um dispositivo pronto: o [pedido], o primeiro já ligado, ou o emulador [avd] arrancado
  /// agora (que [fechar] desliga no fim).
  /// O que o emulador escreve vai para [registoEmulador] (se dado), para se perceber um
  /// arranque que não acaba.
  /// Com [gpuSoftware], o emulador desenha por software; com [semJanela], arranca sem janela (ver
  /// [argumentosEmulador]).
  Future<String> dispositivo(
      {String? pedido,
      String avd = avdPorOmissao,
      String? registoEmulador,
      bool gpuSoftware = false,
      bool semJanela = false}) async {
    final ligados = dispositivosAdb((await _adb(['devices'])).texto);
    if ((gpuSoftware || semJanela) && (pedido != null || ligados.isNotEmpty)) {
      final opcoes = [if (gpuSoftware) opcaoGpuSoftware, if (semJanela) opcaoSemJanela].join(' e ');
      registo?.call('android: $opcoes sem efeito (usa-se um dispositivo já ligado; '
          'fecha-o para o emulador arrancar com ${gpuSoftware && semJanela ? 'elas' : 'ela'})');
    }
    if (pedido != null) {
      if (!ligados.contains(pedido)) throw FalhaPasso('adb devices', '$pedido não está ligado: $ligados');
      return pedido;
    }
    if (ligados.isNotEmpty) return ligados.first;
    final avds = await correr(emulador, ['-list-avds'], cwd: sdk, limite: const Duration(seconds: 30));
    if (!avds.texto.split(RegExp(r'\s+')).contains(avd)) {
      throw FalhaPasso('emulator -list-avds', 'o AVD $avd não existe:\n${avds.texto}');
    }
    registo?.call('android: a arrancar o emulador $avd'
        '${gpuSoftware ? ' (GPU por software)' : ''}${semJanela ? ' (sem janela)' : ''}');
    _emuladorNosso = await Process.start(
        emulador, argumentosEmulador(avd, gpuSoftware: gpuSoftware, semJanela: semJanela),
        environment: ambienteDoCorrer());
    final emu = _emuladorNosso!;
    final log = StringBuffer();
    void guardar(List<int> b) => log.write(const Utf8Decoder(allowMalformed: true).convert(b));
    final a = emu.stdout.listen(guardar);
    final b = emu.stderr.listen(guardar);
    var saiu = false;
    unawaited(emu.exitCode.then((_) => saiu = true));
    // O 1.º arranque a frio de uma imagem nova pode passar dos 6 min.
    const espera = Duration(minutes: 10);
    final limite = DateTime.now().add(espera);
    var ultimo = '';
    try {
      while (DateTime.now().isBefore(limite) && !saiu) {
        await Future<void>.delayed(const Duration(seconds: 3));
        final devices = (await _adb(['devices'])).texto;
        ultimo = 'adb devices:\n${devices.trim()}';
        for (final d in dispositivosAdb(devices)) {
          final boot = await _adb(['-s', d, 'shell', 'getprop', 'sys.boot_completed']);
          ultimo += '\n$d sys.boot_completed="${boot.texto.trim()}"';
          if (boot.texto.trim() == '1') {
            ultimo += '\n${await _desligarRede(d)}';
            return d;
          }
        }
      }
    } finally {
      if (registoEmulador != null) {
        File(registoEmulador)
          ..parent.createSync(recursive: true)
          ..writeAsStringSync('$log\n---\n$ultimo\n');
      }
    }
    await a.cancel();
    await b.cancel();
    await fechar();
    final motivo = saiu ? 'o emulador terminou antes de arrancar' : 'não acabou de arrancar em ${espera.inMinutes} min';
    final cauda = const LineSplitter().convert(log.toString());
    throw FalhaPasso('emulador $avd', '$motivo\n$ultimo\n\n${cauda.skip(cauda.length > 30 ? cauda.length - 30 : 0).join('\n')}');
  }

  /// Desliga a rede do emulador [d] que arrancámos (só o nosso: um telemóvel ligado não se
  /// mexe). Primeiro o modo de avião, confirmado pelo `settings get global airplane_mode_on`;
  /// se não pegar, o wifi e os dados à parte. Se nada pegar, pára: a verificação promete a app
  /// sem rede. Devolve o que fez, que também vai para o registo.
  Future<String> _desligarRede(String d) async {
    final [aviao, wifi, dados] = comandosSemRede(d);
    final a = await _adb(aviao);
    final estado = await _adb(['-s', d, 'shell', 'settings', 'get', 'global', 'airplane_mode_on']);
    String feito;
    if (a.codigo == 0 && estado.texto.trim() == '1') {
      feito = 'android: rede desligada no emulador (modo de avião)';
    } else {
      final w = await _adb(wifi);
      final m = await _adb(dados);
      // O svc pode sair com 0 sem ter mudado nada: confirma-se pelo estado guardado. O svc é
      // assíncrono, por isso relê-se até 5 vezes, com 1 s entre cada.
      final [lerWifi, lerDados] = comandosEstadoRede(d);
      var wifiOn = '';
      var mobileData = '';
      for (var i = 0; i < 5; i++) {
        if (i > 0) await Future<void>.delayed(const Duration(seconds: 1));
        wifiOn = (await _adb(lerWifi)).texto;
        mobileData = (await _adb(lerDados)).texto;
        if (redeDesligada(wifiOn, mobileData)) break;
      }
      if (w.codigo != 0 || m.codigo != 0 || !redeDesligada(wifiOn, mobileData)) {
        throw FalhaPasso(
            'desligar a rede do emulador',
            'nem o modo de avião nem o svc pegaram (wifi_on="${wifiOn.trim()}", '
                'mobile_data="${mobileData.trim()}"):\n${a.texto}\n${w.texto}\n${m.texto}');
      }
      feito = 'android: rede desligada no emulador (svc wifi e data disable; o modo de avião não pegou)';
    }
    registo?.call(feito);
    return feito;
  }

  /// Compila o APK (só x86_64, o do emulador) com o [alvo] como ponto de entrada. Devolve o
  /// caminho do APK. Por omissão em depuração (com asserts: os overflows chegam ao logcat); com
  /// [release], em release — os artefactos do motor de depuração (io.flutter:*_debug) podem não
  /// estar na cache do Gradle, e os de release estão sempre que já se fez um APK release.
  /// Com [ambienteGradle] (em depuração: o repositório local do motor da descarga 1 B), o gradlew
  /// corre com esse ambiente.
  Future<String> compilar(String projeto, String flutter,
      {required String alvo, bool release = false, Map<String, String>? ambienteGradle}) async {
    final modo = release ? 'Release' : 'Debug';
    // Primeiro o Gradle do wrapper: se o --config-only chamar o gradlew, já não descarrega.
    final props = File(p.join(projeto, 'android', 'gradle', 'wrapper', 'gradle-wrapper.properties'));
    final dist = props.existsSync() ? distribuicaoGradle(props.readAsStringSync()) : null;
    if (dist == null) throw FalhaPasso('gradle-wrapper.properties', 'sem distributionUrl em ${props.path}');
    if (!gradleEmCache(dist, pastaGradle())) {
      throw PediriaDescarga('o Gradle $dist não está em ${pastaGradle()} (o wrapper ia descarregá-lo)');
    }
    final config = await correr(flutter, ['build', 'apk', '--config-only', '--no-pub'],
        cwd: projeto, limite: const Duration(minutes: 5), linha: registo);
    verificarPasso('flutter build apk --config-only', config);
    final gradlew = p.join(projeto, 'android', Platform.isWindows ? 'gradlew.bat' : 'gradlew');
    final build = await correr(
      gradlew,
      [
        'assemble$modo', '--offline', '-Ptarget=$alvo', '-Ptarget-platform=android-x64',
        // O Kotlin compila dentro do Gradle: não fica um daemon do Kotlin vivo no fim.
        '-Pkotlin.compiler.execution.strategy=in-process',
      ],
      cwd: p.join(projeto, 'android'),
      limite: const Duration(minutes: 25),
      linha: registo,
      trancarArtefactos: false,
      ambiente: ambienteGradle,
    );
    // O gradlew deixa os daemons do Gradle e do Kotlin vivos: param-se já, para não ficar nada.
    await correr(gradlew, ['--stop', '--offline'],
        cwd: p.join(projeto, 'android'),
        limite: const Duration(minutes: 1),
        trancarArtefactos: false,
        ambiente: ambienteGradle);
    verificarPasso('gradlew assemble$modo --offline', build);
    final nome = 'app-${modo.toLowerCase()}.apk';
    for (final apk in [
      p.join(projeto, 'build', 'app', 'outputs', 'flutter-apk', nome),
      p.join(projeto, 'android', 'app', 'build', 'outputs', 'apk', modo.toLowerCase(), nome),
    ]) {
      if (File(apk).existsSync()) return apk;
    }
    throw FalhaPasso('gradlew assemble$modo', 'compilou mas não encontro o $nome');
  }

  /// Instala o [apk] e abre cada formulário, com a captura em `saida/<formulário>.png` e o
  /// registo em `saida/<formulário>.log`.
  Future<List<Captura>> capturar({
    required String dispositivo,
    required String apk,
    required String applicationId,
    required String namespace,
    required List<String> formularios,
    required String saida,
    Duration limitePorFormulario = const Duration(seconds: 90),
  }) async {
    Directory(saida).createSync(recursive: true);
    final inst = await _adb(['-s', dispositivo, 'install', '-r', '-t', apk], limite: const Duration(minutes: 5));
    if (inst.codigo != 0) throw FalhaPasso('adb install', inst.texto);
    final resultados = <Captura>[];
    for (final f in formularios) {
      try {
        resultados.add(await _capturarUm(dispositivo, applicationId, namespace, f, saida, limitePorFormulario));
      } on Exception catch (e) {
        // Um formulário que corre mal não leva os outros: fica com o erro no relatório.
        resultados.add(Captura(f)..erros.add('falhou: $e'));
      }
    }
    await _adb(['-s', dispositivo, 'shell', 'am', 'force-stop', applicationId]);
    return resultados;
  }

  Future<Captura> _capturarUm(
    String d,
    String appId,
    String namespace,
    String formulario,
    String saida,
    Duration limite,
  ) async {
    final r = Captura(formulario);
    registo?.call('android: $formulario');
    await _adb(['-s', d, 'shell', 'am', 'force-stop', appId]);
    await _adb(['-s', d, 'logcat', '-c']);
    final inicio = await _adb([
      '-s', d, 'shell', 'am', 'start', '-W', //
      '-n', '$appId/$namespace.MainActivity', '--es', 'route', '/$formulario',
    ]);
    if (inicio.codigo != 0) r.erros.add('am start: ${inicio.texto.trim()}');
    final fim = DateTime.now().add(limite);
    var log = '';
    while (DateTime.now().isBefore(fim)) {
      await Future<void>.delayed(const Duration(seconds: 1));
      log = (await _adb(['-s', d, 'logcat', '-d', '-v', 'brief', 'flutter:V', 'AndroidRuntime:E', '*:S'])).texto;
      if (log.contains(marcadorPronto)) break;
      // A app caiu: não vale a pena esperar o resto do limite.
      if (log.contains('FATAL EXCEPTION')) break;
    }
    r.marcarPronto(log, limite);
    r.erros.addAll(log.split('\n').where(linhaDeErro).map((l) => l.trim()));
    File(p.join(saida, '$formulario.log')).writeAsStringSync(log);
    final png = await _screencap(d);
    if (png != null) {
      r.ficheiro = (File(p.join(saida, '$formulario.png'))..writeAsBytesSync(png)).path;
    } else {
      r.erros.add('o screencap não deu um PNG');
    }
    return r;
  }

  /// O ecrã em PNG (`adb exec-out screencap -p`, lido em bytes), ou null. Com limite de
  /// 30 s: se passar, o adb morre.
  Future<List<int>?> _screencap(String d) async {
    final proc = await Process.start(adb, argumentosScreencap(d));
    unawaited(proc.stderr.drain<void>());
    final bytes = proc.stdout.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
    final codigo = await proc.exitCode.timeout(const Duration(seconds: 30), onTimeout: () async {
      await matarArvore(proc.pid);
      return -1;
    });
    if (codigo != 0) return null;
    final png = await bytes.timeout(const Duration(seconds: 5), onTimeout: () => const <int>[]);
    return ehPng(png) ? png : null;
  }

  /// Desliga o emulador se foi este guião que o arrancou.
  Future<void> fechar() async {
    final e = _emuladorNosso;
    if (e == null) return;
    _emuladorNosso = null;
    for (final d in dispositivosAdb((await _adb(['devices'])).texto)) {
      if (d.startsWith('emulator-')) await _adb(['-s', d, 'emu', 'kill']);
    }
    await e.exitCode.timeout(const Duration(seconds: 30), onTimeout: () async {
      await matarArvore(e.pid);
      return -1;
    });
    // O adb ainda o mostra "offline" uns segundos: um emulador novo arrancado logo a seguir
    // (o projeto seguinte) terminava antes de arrancar. Espera-se até sair da lista (até 60 s).
    final limite = DateTime.now().add(const Duration(seconds: 60));
    while (DateTime.now().isBefore(limite) &&
        (await _adb(['devices'])).texto.contains('emulator-')) {
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }
}
