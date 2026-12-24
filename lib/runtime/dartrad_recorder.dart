// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: GRAVAR ÁUDIO (TAudioRecorder).
// Só entra nos projetos que usam o componente: ao gravar, o DartRAD copia este
// ficheiro para lib/rad/ e acrescenta o pacote record ao pubspec.yaml.
// Grava AAC em .m4a (MPEG-4), que os servidores aceitam como "audio/mp4".
// =============================================================================
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart' as rec;

import 'dartrad.dart';

/// Estado da gravação.
enum TRecorderState { rsIdle, rsRecording, rsPaused }

/// Gravador de áudio (microfone). Não visual: desenha os teus botões e mostra
/// [elapsed] num TLabel no OnTick.
///
///   if (!await recorder1.start()) { showMessage('Sem acesso ao microfone.'); return; }
///   ...
///   final path = await recorder1.stop();   // ficheiro .m4a (null se falhou)
class TAudioRecorder extends TComponent {
  @override
  String get className => 'TAudioRecorder';

  /// Pára sozinho ao fim destes segundos (0 = sem limite).
  int get maxSeconds => getInt('maxSeconds', 0);
  set maxSeconds(int v) => putProp('maxSeconds', v);

  /// Qualidade em bits por segundo (64000 chega para voz).
  int get bitRate => getInt('bitRate', 64000);
  set bitRate(int v) => putProp('bitRate', v);

  /// Mono (voz: metade do tamanho) ou estéreo.
  bool get mono => getProp('mono', true);
  set mono(bool v) => putProp('mono', v);

  /// Acontece ~4 vezes por segundo durante a gravação ([elapsed], [level]).
  TNotifyEvent? onTick;

  /// Acontece quando começa, pausa, retoma ou pára.
  TNotifyEvent? onStateChange;

  rec.AudioRecorder? _rec;
  TRecorderState _state = TRecorderState.rsIdle;
  final _watch = Stopwatch();
  Timer? _ticker;
  StreamSubscription<rec.Amplitude>? _amp;
  double _level = 0;

  TRecorderState get state => _state;
  bool get recording => _state == TRecorderState.rsRecording;

  /// Tempo gravado (sem as pausas).
  Duration get elapsed => _watch.elapsed;

  /// Nível do som, de 0 (silêncio) a 1 (muito alto): para uma barra de volume.
  double get level => _level;

  void _setState(TRecorderState s) {
    _state = s;
    changed();
    onStateChange?.call(this);
  }

  /// Começa a gravar (pede autorização ao microfone na primeira vez). Devolve
  /// false se não houver autorização.
  Future<bool> start() async {
    final r = _rec ??= rec.AudioRecorder();
    if (!await r.hasPermission()) return false;
    final path = kIsWeb
        ? ''
        : '${Directory.systemTemp.path}${Platform.pathSeparator}gravacao_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await r.start(
      rec.RecordConfig(encoder: rec.AudioEncoder.aacLc, bitRate: bitRate, sampleRate: 44100, numChannels: mono ? 1 : 2),
      path: path,
    );
    _watch
      ..reset()
      ..start();
    _amp = r.onAmplitudeChanged(const Duration(milliseconds: 200)).listen((a) {
      // a.current vai de cerca de -60 dB (silêncio) a 0 dB.
      _level = ((a.current + 60) / 60).clamp(0.0, 1.0);
    });
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      onTick?.call(this);
      if (maxSeconds > 0 && _watch.elapsed.inSeconds >= maxSeconds) unawaited(stop());
    });
    _setState(TRecorderState.rsRecording);
    return true;
  }

  Future<void> pause() async {
    if (_state != TRecorderState.rsRecording) return;
    await _rec?.pause();
    _watch.stop();
    _setState(TRecorderState.rsPaused);
  }

  Future<void> resume() async {
    if (_state != TRecorderState.rsPaused) return;
    await _rec?.resume();
    _watch.start();
    _setState(TRecorderState.rsRecording);
  }

  Future<void> _cleanup() async {
    _watch.stop();
    _ticker?.cancel();
    _ticker = null;
    await _amp?.cancel();
    _amp = null;
    _level = 0;
  }

  /// Pára e devolve o ficheiro gravado (na web, um endereço blob:), ou null.
  Future<String?> stop() async {
    if (_state == TRecorderState.rsIdle) return null;
    final path = await _rec?.stop();
    await _cleanup();
    _setState(TRecorderState.rsIdle);
    return path;
  }

  /// Pára e deita fora a gravação.
  Future<void> cancel() async {
    if (_state == TRecorderState.rsIdle) return;
    await _rec?.cancel();
    await _cleanup();
    _setState(TRecorderState.rsIdle);
  }

  @override
  void destroying() {
    unawaited(cancel());
    unawaited(_rec?.dispose());
    _rec = null;
  }
}
