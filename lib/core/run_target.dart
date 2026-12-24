// O alvo do F9: onde corre a app (Windows, Chrome, um telemóvel ou um emulador ligado). A lista vem
// do `flutter devices --machine`; Windows e Chrome estão sempre presentes.
import 'dart:convert';

/// Um dispositivo onde o `flutter run` pode correr a app.
class RunDevice {
  const RunDevice(this.id, this.name, this.kind, {this.emulator = false});

  /// O que se passa ao `flutter run -d`.
  final String id;

  /// O nome a mostrar ("Windows", "Chrome", "Pixel 7").
  final String name;

  /// 'windows', 'web', 'android', 'ios', 'linux', 'macos' ou 'other'.
  final String kind;
  final bool emulator;

  bool get mobile => kind == 'android' || kind == 'ios';

  @override
  bool operator ==(Object other) => other is RunDevice && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => '$name ($id)';
}

/// O Windows, o alvo de sempre (por omissão).
const kWindowsDevice = RunDevice('windows', 'Windows', 'windows');

/// O Chrome (a app como página web).
const kChromeDevice = RunDevice('chrome', 'Chrome', 'web');

/// Os que estão sempre na lista, mesmo antes de se perguntar ao Flutter.
const kFixedDevices = [kWindowsDevice, kChromeDevice];

String _kindOf(String platform) {
  final p = platform.toLowerCase();
  if (p.startsWith('android')) return 'android';
  if (p.startsWith('ios')) return 'ios';
  if (p.startsWith('web')) return 'web';
  if (p.startsWith('windows')) return 'windows';
  if (p.startsWith('linux')) return 'linux';
  if (p.startsWith('darwin') || p.startsWith('macos')) return 'macos';
  return 'other';
}

/// A lista JSON dentro da saída do Flutter, que pode ter avisos antes e depois (até com parênteses retos): tenta cada
/// «[» como começo e cada «]» (do último para trás) como fim, até uma lista de objetos que se leia (uma lista vazia só
/// serve se não houver outra); null se nenhuma serve.
List<Object?>? _jsonListIn(String output) {
  final starts = [for (var i = output.indexOf('['); i >= 0; i = output.indexOf('[', i + 1)) i];
  final ends = [for (var i = output.lastIndexOf(']'); i >= 0; i = output.lastIndexOf(']', i - 1)) i];
  List<Object?>? empty;
  // (tetos: uma saída de avisos enorme não custa tempo a mais)
  for (final s in starts.take(40)) {
    for (final e in ends.take(40)) {
      if (e < s) break;
      try {
        final v = jsonDecode(output.substring(s, e + 1));
        if (v is! List) continue;
        if (v.isEmpty) {
          empty ??= v;
        } else if (v.every((d) => d is Map)) {
          return v;
        }
      } on FormatException {
        // este par não é o JSON: tenta o seguinte
      }
    }
  }
  return empty;
}

/// O maior tamanho (em caracteres) que se aceita da saída do `flutter devices --machine`: uma saída maior vem de algo
/// que não é o Flutter a listar dispositivos, e dá a lista vazia sem sequer a ler.
const maxFlutterDevicesOutput = 256 * 1024;

/// Lê a saída do `flutter devices --machine` (uma lista JSON; pode vir texto antes e depois, como avisos).
/// Devolve os dispositivos pela ordem do Flutter; uma saída que não se entende, ou maior que
/// [maxFlutterDevicesOutput], dá a lista vazia.
List<RunDevice> parseFlutterDevices(String output) {
  if (output.length > maxFlutterDevicesOutput) return const [];
  final list = _jsonListIn(output);
  if (list == null) return const [];
  return [
    for (final d in list)
      if (d is Map && d['id'] is String && (d['isSupported'] ?? true) == true)
        RunDevice(
          d['id'] as String,
          (d['name'] as String?) ?? d['id'] as String,
          _kindOf('${d['targetPlatform'] ?? ''}'),
          emulator: d['emulator'] == true,
        ),
  ];
}

/// Junta os fixos (Windows e Chrome, por esta ordem) com os que o Flutter encontrou, sem repetir.
List<RunDevice> mergeRunDevices(List<RunDevice> found) => [
  ...kFixedDevices,
  for (final d in found)
    if (!kFixedDevices.contains(d)) d,
];
