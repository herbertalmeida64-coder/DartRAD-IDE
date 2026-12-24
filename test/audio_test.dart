// Unidade opcional de áudio: TAudioPlayer (com um motor falso) e a
// infraestrutura (import no código gerado, ficheiro em lib/rad e pacote no pubspec).
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/modo_programador.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Como o just_audio_windows: a duração chega pelo stream durante o load, e o load devolve null.
class _MotorSemDuracaoNoLoad extends FakeEngine {
  @override
  Future<Duration?> load(String url, Map<String, String>? headers) async {
    log.add('load $url');
    dur.add(const Duration(seconds: 3));
    await Future<void>.delayed(Duration.zero);
    return null;
  }
}

class FakeEngine implements RadAudioEngine {
  final log = <String>[];
  final pos = StreamController<Duration>.broadcast();
  final dur = StreamController<Duration?>.broadcast();
  final st = StreamController<(bool, bool)>.broadcast();

  @override
  Future<Duration?> load(String url, Map<String, String>? headers) async {
    log.add('load $url ${headers ?? {}}');
    return const Duration(minutes: 5);
  }

  @override
  Future<void> play() async {
    log.add('play');
    st.add((true, false));
  }

  @override
  Future<void> pause() async {
    log.add('pause');
    st.add((false, false));
  }

  @override
  Future<void> stop() async => log.add('stop');
  @override
  Future<void> seek(Duration position) async => log.add('seek ${position.inSeconds}');
  @override
  Future<void> setSpeed(double speed) async => log.add('speed $speed');
  @override
  Stream<Duration> get positions => pos.stream;
  @override
  Stream<Duration?> get durations => dur.stream;
  @override
  Stream<(bool, bool)> get states => st.stream;
  @override
  Future<void> dispose() async => log.add('dispose');
}

void main() {
  late FakeEngine engine;
  setUp(() {
    engine = FakeEngine();
    TAudioPlayer.engineFactory = () => engine;
  });

  testWidgets('tocar, pausa, avançar, posição e o fim (motor falso)', (tester) async {
    final f = TForm()..titleBar = false;
    final scroll = f.add(TScrollBox()..align = TAlign.alClient);
    final audio = scroll.add(TAudioPlayer()
      ..url = 'https://media.test/devocional.m4a'
      ..title = 'Devocional de hoje');
    audio.headers = {'apikey': 'demo'};
    audio.resolveUrl = (u) async => '$u?assinado=1';
    final states = <TAudioState>[];
    audio.onStateChange = (s) => states.add((s as TAudioPlayer).state);
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
    await tester.pumpAndSettle();

    expect(find.text('Devocional de hoje'), findsOneWidget);
    expect(find.text('1×'), findsOneWidget);
    await tester.tap(find.byTooltip('Ouvir'));
    await tester.pumpAndSettle();
    expect(engine.log.first, 'load https://media.test/devocional.m4a?assinado=1 {apikey: demo}');
    expect(audio.playing, isTrue);
    expect(states, containsAllInOrder([TAudioState.asLoading, TAudioState.asPlaying]));
    expect(find.text('5:00'), findsOneWidget);

    engine.pos.add(const Duration(seconds: 65));
    await tester.pumpAndSettle();
    expect(find.text('1:05'), findsOneWidget);
    await tester.tap(find.byTooltip('+ 15 s'));
    await tester.pumpAndSettle();
    expect(engine.log, contains('seek 80'));

    await tester.tap(find.byTooltip('Pausa'));
    await tester.pumpAndSettle();
    expect(audio.state, TAudioState.asPaused);

    engine.st.add((false, true));
    await tester.pumpAndSettle();
    expect(audio.state, TAudioState.asCompleted);
  });

  test('código gerado importa a unidade só onde é usada', () {
    final withAudio = CompModel.fromJson({
      'type': 'TForm',
      'name': 'FormDevotional',
      'children': [
        {'type': 'TAudioPlayer', 'name': 'AudioDevotional', 'props': {'Title': 'Ouvir'}},
      ],
    });
    expect(generateFormBase(withAudio), contains("import '../rad/dartrad_audio.dart';"));
    expect(generateFormBase(CompModel.fromJson({'type': 'TForm', 'name': 'Form1'})), isNot(contains('dartrad_audio')));
  });

  test('gravar: lib/rad/dartrad_audio.dart e just_audio no pubspec, só quando usado', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_audio');
    addTearDown(() => tmp.delete(recursive: true));
    final pubspec = File('${tmp.path}/pubspec.yaml')
      ..writeAsStringSync('name: x\n\ndependencies:\n  flutter:\n    sdk: flutter\n\nflutter:\n  uses-material-design: true\n');
    final proj = RadProject(dir: tmp.path, name: 'X', forms: ['Form1'], mainForm: 'Form1');
    final io = ProjectIO(FlutterTool('flutter'), '// runtime', unitSources: ProjectIO.unitSourcesFrom('.'));
    final plain = CompModel.fromJson({'type': 'TForm', 'name': 'Form1'});
    await io.saveProject(proj, [(root: plain, code: '')]);
    expect(File('${tmp.path}/lib/rad/dartrad_audio.dart').existsSync(), isFalse);
    expect(pubspec.readAsStringSync(), isNot(contains('just_audio')));

    final withAudio = CompModel.fromJson({
      'type': 'TForm',
      'name': 'Form1',
      'children': [
        {'type': 'TAudioPlayer', 'name': 'Audio1'},
      ],
    });
    await io.saveProject(proj, [(root: withAudio, code: '')]);
    await io.saveProject(proj, [(root: withAudio, code: '')]);
    expect(File('${tmp.path}/lib/rad/dartrad_audio.dart').readAsStringSync(), contains('class TAudioPlayer'));
    final t = pubspec.readAsStringSync();
    expect(RegExp('just_audio:').allMatches(t).length, 1, reason: 'só uma vez');
    expect(t, contains('dependencies:\n  just_audio: ^0.10.6'));

    final noUnits = ProjectIO(FlutterTool('flutter'), '');
    expect(() => noUnits.saveProject(proj, [(root: withAudio, code: '')]), throwsA(isA<RadError>()));
  });

  // Da resposta do GPT 6.2 Astra (09/12), adaptados: o asset vai pelo setAsset com o caminho validado.
  test('radAudioAssetKey: a chave do bundle de um asset:///, null para o resto, e os caminhos maus recusados', () {
    expect(radAudioAssetKey('asset:///assets/audio/tom.mp3'), 'assets/audio/tom.mp3');
    expect(radAudioAssetKey('asset:///assets/audio/uma%20voz.mp3'), 'assets/audio/uma voz.mp3');
    expect(radAudioAssetKey('https://example.org/radio?canal=1'), isNull);
    expect(radAudioAssetKey('file:///C:/a.mp3'), isNull);
    for (final mau in ['asset://maquina/a.mp3', 'asset:///', 'asset:///a//b.mp3', 'asset:///a.mp3?x=1',
        'asset:///a.mp3#f', 'asset:///a%2Fb.mp3', 'asset:///a%5Cb.mp3']) {
      expect(() => radAudioAssetKey(mau), throwsFormatException, reason: mau);
    }
  });

  test('no Windows toca pelo just_audio_windows: entra com o TAudioPlayer e conta como plugin', () {
    expect(radUnits['audio']!.packages, {'just_audio': '^0.10.6', 'just_audio_windows': '^0.2.4'});
    final tmp = Directory.systemTemp.createTempSync('audio_plugins_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    Directory('${tmp.path}/windows').createSync();
    expect(projectPlugins(tmp.path, componentTypes: ['TAudioPlayer']), contains('just_audio_windows'));
    expect(projectPlugins(tmp.path, componentTypes: ['TButton']), isNot(contains('just_audio_windows')));
  });

  // O MEDIUM da Segurança ao b7f88be: no Windows o leitor abriria o que viesse (file://servidor/… por SMB, que
  // manda o hash NTLM, e file:///C:/… lê ficheiros locais). Só passam https, http com anfitrião e asset:///.
  group('a origem do áudio', () {
    const recusados = [
      'file://servidor/x/a.mp3',
      'file:///C:/Windows/media/a.mp3',
      'content://media/external/audio/1',
      r'\\servidor\partilha\a.mp3',
      'a.mp3',
      '/sons/a.mp3',
      '',
      'data:audio/mpeg;base64,AAAA',
      'ms-appdata:///local/a.mp3',
      'https:///sem-anfitriao.mp3',
      'https://exemplo.pt/a b.mp3',
    ];

    test('radAudioWebUri recusa tudo o que não é https ou http com anfitrião', () {
      for (final u in recusados) {
        expect(() => radAudioWebUri(u), throwsFormatException, reason: u);
      }
      expect(radAudioWebUri('https://media.test/devocional.m4a').host, 'media.test');
      expect(radAudioWebUri('HTTP://127.0.0.1:8080/tom.mp3').scheme, 'http');
    });

    test('radAudioCheckSource: o asset validado e o https passam', () {
      radAudioCheckSource('asset:///assets/audio/tom.mp3');
      radAudioCheckSource('https://media.test/devocional.m4a');
      expect(() => radAudioCheckSource('file:///C:/x.mp3'), throwsFormatException);
    });

    test('o asset: o .. que o Uri normaliza fica dentro do bundle; o codificado, o C:, a barra final e o controlo não',
        () {
      expect(radAudioAssetKey('asset:///../x.mp3'), 'x.mp3', reason: 'o Uri do Dart tira o .. (fica no bundle)');
      expect(radAudioAssetKey('ASSET:///assets/x.mp3'), 'assets/x.mp3', reason: 'o esquema normaliza-se');
      expect(radAudioAssetKey('asset:///a/%2e%2e/b.mp3'), 'b.mp3', reason: 'também normalizado');
      for (final mau in ['asset:///C:/x.mp3', 'asset:///a/', 'asset:///a%00b.mp3',
          'asset://:80/a.mp3', 'asset://u@/a.mp3']) {
        expect(() => radAudioAssetKey(mau), throwsFormatException, reason: mau);
      }
    });

    test('o TAudioPlayer não chega a carregar uma origem recusada: fica em asError', () async {
      for (final u in recusados.where((u) => u.isNotEmpty)) {
        engine = FakeEngine();
        TAudioPlayer.engineFactory = () => engine;
        final a = TAudioPlayer()..url = u;
        await a.play();
        expect(a.state, TAudioState.asError, reason: u);
        expect(engine.log.where((l) => l.startsWith('load')), isEmpty, reason: u);
      }
    });

    test('nem depois do resolveUrl: um endereço assinado que vire file: também é recusado', () async {
      final a = TAudioPlayer()
        ..url = 'https://media.test/a.mp3'
        ..resolveUrl = (_) async => 'file://servidor/x/a.mp3';
      await a.play();
      expect(a.state, TAudioState.asError);
      expect(engine.log.where((l) => l.startsWith('load')), isEmpty);
    });

    // A prova no Windows (09/12): o just_audio_windows manda a duração pelo stream e o load devolve null; o
    // TAudioPlayer escrevia esse null por cima, e a duração e a barra ficavam a 0:00.
    test('a duração do stream não se perde quando o load devolve null (o just_audio_windows)', () async {
      final motor = _MotorSemDuracaoNoLoad();
      TAudioPlayer.engineFactory = () => motor;
      final a = TAudioPlayer()..url = 'asset:///assets/audio/tom.mp3';
      await a.play();
      expect(a.duration, const Duration(seconds: 3));
      motor.dur.add(const Duration(seconds: 4));
      await Future<void>.delayed(Duration.zero);
      expect(a.duration, const Duration(seconds: 4), reason: 'o stream continua a mandar');
    });

    test('um load que devolve a duração continua a contar (Android e Web)', () async {
      final a = TAudioPlayer()..url = 'https://media.test/a.mp3';
      await a.play();
      expect(a.duration, const Duration(minutes: 5));
    });

    test('https e asset continuam a carregar', () async {
      final a = TAudioPlayer()..url = 'asset:///assets/audio/tom.ogg';
      await a.play();
      expect(engine.log.first, startsWith('load asset:///assets/audio/tom.ogg'));
      expect(a.state, isNot(TAudioState.asError));
    });
  });
}
