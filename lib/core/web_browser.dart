// m5-ide-1-3-71: que navegador o alvo Web (`flutter run -d chrome`) pode usar neste computador. Quem decide é o PRÓPRIO
// Flutter (a lista do `flutter devices --machine`): o IDE não adivinha pelo disco nem pelo registo (o Flutter só lista o
// Edge depois de ele ter sido aberto uma vez). Aqui também o endereço do `-d web-server`, que se abre no navegador por
// omissão: validado no texto cru, só http de localhost com porta.
import 'run_target.dart';

enum WebBrowser { chrome, edge }

/// O navegador do alvo Web que o PRÓPRIO Flutter lista (a lista do `flutter devices --machine`, já só com os
/// dispositivos suportados): o Chrome se está lá; senão o Edge; senão null. O JSON vem de fora e é só dados: contam
/// apenas os ids literais «chrome» e «edge» de dispositivos Web, e nada mais do JSON chega a um comando.
WebBrowser? chooseWebBrowser(List<RunDevice> devices) {
  bool listed(String id) => devices.any((d) => d.id == id && d.kind == 'web');
  if (listed('chrome')) return WebBrowser.chrome;
  if (listed('edge')) return WebBrowser.edge;
  return null;
}

final _ansi = RegExp(r'\x1B\[[0-9;?]*[ -/]*[@-~]');

/// O texto sem as sequências de escape ANSI (as cores da consola) que o Flutter pode pôr à volta das linhas.
String stripAnsi(String text) => text.replaceAll(_ansi, '');

final _served = RegExp(r'is being served at (\S+)');
final _servedShape = RegExp(r'^http://(localhost|127\.0\.0\.1|\[::1\]):([1-9][0-9]{0,4})/?$');

/// O endereço que o `flutter run -d web-server` anuncia («… is being served at http://localhost:PORTA»), para o
/// abrir no navegador. Só aceita http de localhost, 127.0.0.1 ou ::1, com porta, sem utilizador e sem caminho (a não
/// ser «/»), query nem fragmento (o Flutter imprime só http://localhost:PORTA): a linha vem de um programa que corre
/// código do projeto, e um endereço que ela escolha nunca se abre noutro sítio. As cores ANSI tiram-se antes.
Uri? servedWebUrl(String line) {
  final m = _served.firstMatch(stripAnsi(line));
  if (m == null) return null;
  // O texto cru primeiro (o Uri normaliza «/..» para «/»): só «http://host:porta» ou «http://host:porta/», sem mais nada.
  final shape = _servedShape.firstMatch(m[1]!);
  if (shape == null) return null;
  final port = int.parse(shape[2]!);
  if (port < 1 || port > 65535) return null;
  final u = Uri.tryParse(m[1]!);
  if (u == null || u.scheme != 'http' || u.userInfo.isNotEmpty || !u.hasPort || u.port <= 0) return null;
  if ((u.path.isNotEmpty && u.path != '/') || u.hasQuery || u.hasFragment) return null;
  const hosts = {'localhost', '127.0.0.1', '::1'};
  return hosts.contains(u.host) ? u : null;
}
