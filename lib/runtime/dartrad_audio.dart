// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: ÁUDIO (TAudioPlayer).
// Só entra nos projetos que usam o componente: ao gravar, o DartRAD copia este
// ficheiro para lib/rad/ e acrescenta o pacote just_audio ao pubspec.yaml.
// =============================================================================
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart' as ja;

import 'dartrad.dart';

/// Estado do leitor.
enum TAudioState { asIdle, asLoading, asPlaying, asPaused, asCompleted, asError }

/// O que toca o som de facto. Por omissão é o just_audio; os testes trocam-no
/// por um falso (TAudioPlayer.engineFactory).
abstract class RadAudioEngine {
  Future<Duration?> load(String url, Map<String, String>? headers);
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);
  Stream<Duration> get positions;
  Stream<Duration?> get durations;

  /// (a tocar?, acabou?)
  Stream<(bool playing, bool completed)> get states;
  Future<void> dispose();
}

/// A chave do bundle de um endereço `asset:///assets/audio/hino.mp3` (com os %XX descodificados), ou null se o
/// endereço não é um asset. Um asset com anfitrião, query, fragmento, segmentos vazios, `.`, `..` ou a barra
/// invertida dá [FormatException] (o TAudioPlayer fica em asError). Vai pelo setAsset, que serve em todas as
/// plataformas (no Windows, o just_audio_windows).
String? radAudioAssetKey(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme != 'asset') return null;
  final partes = uri.pathSegments;
  if (uri.hasAuthority && (uri.host.isNotEmpty || uri.hasPort || uri.userInfo.isNotEmpty) ||
      uri.hasQuery ||
      uri.hasFragment ||
      partes.isEmpty ||
      partes.any((s) =>
          s.isEmpty || s == '.' || s == '..' || s.contains('/') || s.contains(':') || _segmentoMau.hasMatch(s))) {
    throw const FormatException('Caminho de asset de áudio inválido.');
  }
  return partes.join('/');
}

/// Num segmento de asset: controlo ou barra invertida (os espaços são legítimos num nome de ficheiro).
final RegExp _segmentoMau = RegExp(r'[\x00-\x1f\x7f\\]');

final RegExp _foraDoUrl = RegExp(r'[\s\x00-\x1f\x7f\\]');

/// O endereço web de [url] (https ou http, com anfitrião), ou [FormatException] para tudo o resto: file:
/// (no Windows o leitor abriria ficheiros locais, e um file://servidor/… liga-se por SMB e manda o hash NTLM),
/// content:, data:, ms-*, caminhos UNC (\\servidor\…), sem esquema, ou com espaços, barras invertidas ou
/// caracteres de controlo. Tocar ficheiros locais, se um dia for preciso, será uma propriedade explícita.
Uri radAudioWebUri(String url) {
  final t = url.trim();
  final u = _foraDoUrl.hasMatch(t) ? null : Uri.tryParse(t);
  if (u == null || !(u.scheme == 'https' || u.scheme == 'http') || u.host.isEmpty) {
    throw const FormatException('Origem de áudio não permitida: só https, http ou asset:///.');
  }
  return u;
}

/// O que o leitor pode carregar: um asset (pelo caminho validado) ou um endereço https/http com anfitrião.
/// Tudo o resto dá [FormatException] (o TAudioPlayer fica em asError).
void radAudioCheckSource(String url) {
  if (radAudioAssetKey(url) == null) radAudioWebUri(url);
}

class _JustAudioEngine implements RadAudioEngine {
  final _p = ja.AudioPlayer();

  @override
  Future<Duration?> load(String url, Map<String, String>? headers) {
    final asset = radAudioAssetKey(url);
    if (asset != null) return _p.setAsset(asset);
    return _p.setUrl(radAudioWebUri(url).toString(), headers: headers);
  }
  @override
  Future<void> play() => _p.play();
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> stop() => _p.stop();
  @override
  Future<void> seek(Duration position) => _p.seek(position);
  @override
  Future<void> setSpeed(double speed) => _p.setSpeed(speed);
  @override
  Stream<Duration> get positions => _p.positionStream;
  @override
  Stream<Duration?> get durations => _p.durationStream;
  @override
  Stream<(bool, bool)> get states =>
      _p.playerStateStream.map((s) => (s.playing, s.processingState == ja.ProcessingState.completed));
  @override
  Future<void> dispose() => _p.dispose();
}

/// Leitor de áudio (por ex. o áudio do devocional): tocar/pausa, recuar e avançar
/// SkipSeconds, barra de posição e velocidade.
///
/// Em código:
///   audio1.url = post.audioUrl;                       // ou no inspetor (Url)
///   audio1.resolveUrl = (u) => api.signedUrl(u);      // URLs assinados (opcional)
///   await audio1.play();  audio1.pause();  audio1.seek(Duration(seconds: 30));
class TAudioPlayer extends TControl with TAutoHeight {
  @override
  String get className => 'TAudioPlayer';

  /// Para os testes: cria o motor (por omissão, o just_audio).
  static RadAudioEngine Function() engineFactory = _JustAudioEngine.new;

  /// Endereço do áudio (http/https).
  String get url => getProp('url', '');
  set url(String v) {
    if (v == url) return;
    putProp('url', v);
    _loaded = null;
    _state = TAudioState.asIdle;
    _position = Duration.zero;
    _duration = null;
    unawaited(_engine?.stop());
  }

  /// Título por cima dos botões ('' = nenhum).
  String get title => getProp('title', '');
  set title(String v) => putProp('title', v);

  /// Começa a tocar quando o formulário aparece.
  bool get autoPlay => getProp('autoPlay', false);
  set autoPlay(bool v) => putProp('autoPlay', v);

  /// Mostra o botão de velocidade (0,75× a 2×).
  bool get showSpeed => getProp('showSpeed', true);
  set showSpeed(bool v) => putProp('showSpeed', v);

  /// Quantos segundos recuam/avançam os botões ↺ e ↻.
  int get skipSeconds => getInt('skipSeconds', 15);
  set skipSeconds(int v) => putProp('skipSeconds', v);

  /// Cabeçalhos HTTP (por ex. autorização). Só em código, nunca no .rform.
  Map<String, String>? headers;

  /// Devolve o endereço a usar (por ex. um URL assinado). null = usar [url].
  Future<String> Function(String url)? resolveUrl;

  /// Acontece quando o estado muda (a tocar, pausa, acabou, erro): ver [state].
  TNotifyEvent? onStateChange;

  RadAudioEngine? _engine;

  /// Tira o gancho de fecho do guião --dartrad-drive (ver [radDriveOnClose]); null sem motor.
  void Function()? _unhookClose;

  /// O fecho do guião: pára e liberta o motor, para o processo não sair com o plugin vivo.
  Future<void> _closeForDrive(RadAudioEngine e) async {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    if (identical(_engine, e)) _engine = null;
    _unhookClose = null;
    try {
      await e.stop();
    } finally {
      await e.dispose();
    }
  }
  String? _loaded;
  final List<StreamSubscription<Object?>> _subs = [];
  TAudioState _state = TAudioState.asIdle;
  Duration _position = Duration.zero;
  Duration? _duration;
  double _speed = 1;

  TAudioState get state => _state;
  bool get playing => _state == TAudioState.asPlaying;
  Duration get position => _position;
  Duration? get duration => _duration;
  double get speed => _speed;

  void _setState(TAudioState s) {
    if (s == _state) return;
    _state = s;
    changed();
    onStateChange?.call(this);
  }

  RadAudioEngine _ensureEngine() {
    final existing = _engine;
    if (existing != null) return existing;
    final e = engineFactory();
    _subs
      ..add(e.positions.listen((p) {
        _position = p;
        changed();
      }))
      ..add(e.durations.listen((d) {
        _duration = d;
        changed();
      }))
      ..add(e.states.listen((s) {
        final (isPlaying, completed) = s;
        if (completed) {
          _setState(TAudioState.asCompleted);
        } else if (_state != TAudioState.asLoading || isPlaying) {
          _setState(isPlaying ? TAudioState.asPlaying : (_loaded == null ? TAudioState.asIdle : TAudioState.asPaused));
        }
      }));
    _unhookClose = radDriveOnClose(() => _closeForDrive(e));
    return _engine = e;
  }

  /// Toca (carrega o áudio na primeira vez; depois de acabar, recomeça).
  Future<void> play() async {
    if (url.isEmpty) return;
    final e = _ensureEngine();
    try {
      if (_loaded != url) {
        _setState(TAudioState.asLoading);
        radAudioCheckSource(url);
        final real = resolveUrl == null ? url : await resolveUrl!(url);
        // Outra vez depois do resolveUrl: o endereço assinado também tem de ser https, http ou asset.
        radAudioCheckSource(real);
        // No Windows (just_audio_windows) o load devolve null e a duração chega pelo stream de durações, às
        // vezes antes de o load acabar: um null aqui não apaga a que já veio.
        final d = await e.load(real, headers);
        if (d != null) _duration = d;
        _loaded = url;
      } else if (_state == TAudioState.asCompleted) {
        await e.seek(Duration.zero);
      }
      unawaited(e.play());
      _setState(TAudioState.asPlaying);
    } catch (erro) {
      // Só em depuração, e nunca o endereço (pode ter dados assinados).
      if (kDebugMode) debugPrint('DartRAD TAudioPlayer: não tocou (${erro is Exception ? 'exceção' : 'erro'})');
      _setState(TAudioState.asError);
    }
  }

  Future<void> pause() async {
    await _engine?.pause();
    if (_state == TAudioState.asPlaying) _setState(TAudioState.asPaused);
  }

  Future<void> stop() async {
    await _engine?.stop();
    _position = Duration.zero;
    _setState(TAudioState.asIdle);
  }

  Future<void> seek(Duration p) async {
    final d = _duration;
    final clamped = p < Duration.zero ? Duration.zero : (d != null && p > d ? d : p);
    _position = clamped;
    changed();
    await _engine?.seek(clamped);
  }

  /// Recua (negativo) ou avança [seconds].
  Future<void> skip(int seconds) => seek(_position + Duration(seconds: seconds));

  Future<void> setSpeed(double s) async {
    _speed = s;
    changed();
    await _engine?.setSpeed(s);
  }

  @override
  void loaded() {
    if (autoPlay && url.isNotEmpty) unawaited(play());
  }

  @override
  void destroying() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    _unhookClose?.call();
    _unhookClose = null;
    unawaited(_engine?.dispose());
    _engine = null;
    _loaded = null;
    _state = TAudioState.asIdle;
  }

  static String _fmt(Duration d) {
    final m = d.inMinutes, s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget createWidget(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final design = RadDesign.maybeOf(context) != null;
    final total = _duration ?? Duration.zero;
    final pos = total == Duration.zero ? Duration.zero : (_position > total ? total : _position);
    final loading = _state == TAudioState.asLoading;
    void run(Future<void> Function() f) {
      if (!design) unawaited(f());
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(color: color ?? s.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title.isNotEmpty) Text(title, style: theme.textTheme.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
        Row(children: [
          IconButton(
            tooltip: '− $skipSeconds s',
            icon: const Icon(Icons.replay),
            onPressed: () => run(() => skip(-skipSeconds)),
          ),
          loading
              ? const SizedBox(width: 40, height: 40, child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 3)))
              : IconButton.filled(
                  tooltip: playing ? 'Pausa' : 'Ouvir',
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                  onPressed: () => run(playing ? pause : play),
                ),
          IconButton(
            tooltip: '+ $skipSeconds s',
            icon: const Icon(Icons.forward),
            onPressed: () => run(() => skip(skipSeconds)),
          ),
          Expanded(
            child: Slider(
              value: total.inMilliseconds == 0 ? 0 : pos.inMilliseconds / total.inMilliseconds,
              onChanged: total == Duration.zero || design
                  ? null
                  : (v) => run(() => seek(Duration(milliseconds: (v * total.inMilliseconds).round()))),
              semanticFormatterCallback: (_) => '${_fmt(pos)} de ${_fmt(total)}',
            ),
          ),
          if (showSpeed)
            PopupMenuButton<double>(
              tooltip: 'Velocidade',
              initialValue: _speed,
              onSelected: (v) => run(() => setSpeed(v)),
              itemBuilder: (_) => [
                for (final v in const [0.75, 1.0, 1.25, 1.5, 2.0]) PopupMenuItem(value: v, child: Text('${_speedText(v)}×')),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Text('${_speedText(_speed)}×', style: theme.textTheme.labelLarge),
              ),
            ),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_fmt(pos), style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
          Text(_state == TAudioState.asError ? 'Não foi possível tocar o áudio.' : _fmt(total),
              style: theme.textTheme.bodySmall?.copyWith(color: _state == TAudioState.asError ? s.error : s.onSurfaceVariant)),
        ]),
      ]),
    );
  }

  static String _speedText(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v'.replaceAll('.', ',');
}
