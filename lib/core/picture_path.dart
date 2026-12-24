/// Picture e BackgroundPicture usam o mesmo formato. Um recurso local pode
/// estar na raiz (por exemplo, capa.png). O runtime distingue a rede por "http".
bool validPicturePath(String path, {bool? network}) {
  if (path.isEmpty || path != path.trim() || RegExp(r'[\x00-\x1f\x7f]').hasMatch(path)) return false;
  final web = path.startsWith('http://') || path.startsWith('https://');
  if (network != null && web != network) return false;
  if (web) {
    final uri = Uri.tryParse(path);
    if (path.contains(r'\') || uri == null || uri.host.isEmpty) return false;
  } else if (path.startsWith('http') || path.startsWith('/') || path.contains(':')) {
    return false;
  }
  // Uri normaliza os segmentos "..". Verificá-los na entrada, também quando
  // vêm codificados, antes de entregar o caminho ao designer ou ao runtime.
  final raw = web ? path.split(RegExp('[?#]')).first : path;
  // Só os caracteres ASCII com significado no caminho. Um "%" literal e as
  // letras acentuadas são válidos num nome de ficheiro local.
  final decoded = raw.replaceAllMapped(RegExp(r'%([0-7][a-fA-F0-9])'), (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)));
  if (decoded.startsWith(r'\') || decoded.contains('\x00') || (web && decoded.contains(r'\'))) return false;
  if (!web && (decoded.startsWith('/') || decoded.contains(':'))) return false;
  return !decoded.replaceAll(r'\', '/').split('/').any((part) => part.trimRight() == '..');
}

/// O modelo conserva o valor literal do .rform. Só o espelho e o código
/// gerado vêem uma imagem vazia quando o caminho não pode ser usado.
String usablePicture(Object? value) => value is String && validPicturePath(value) ? value : '';
