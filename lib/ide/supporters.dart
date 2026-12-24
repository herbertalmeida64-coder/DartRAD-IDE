// Apoiantes do DartRAD IDE: os nomes do "Acerca de", lidos de dois ficheiros de texto do
// repositório (assets/apoiantes), um nome por linha, que o marketing entrega em cada build.
import 'package:flutter/services.dart';

/// O endereço da página de apoios (Ajuda ▸ Apoiar o DartRAD IDE…, a linha depois da primeira
/// compilação e o último ecrã do instalador). Decisão do produto de 05/12/2026. Com ele vazio, a
/// entrada do menu e a linha depois da primeira compilação não aparecem.
const kSupportUrl = 'https://buymeacoffee.com/vbcsoftsuite';

/// O ficheiro dos apoiantes, entregue pelo marketing em cada build: duas secções, [fundadores] (fecha na
/// 1.0) e [apoiantes], um nome por linha; # começa um comentário e as linhas vazias ignoram-se.
const kSupportersAsset = 'assets/apoiantes.txt';

/// As duas listas de apoiantes.
class SupporterLists {
  const SupporterLists({this.founders = const [], this.others = const []});
  final List<String> founders;
  final List<String> others;

  bool get isEmpty => founders.isEmpty && others.isEmpty;

  /// Lê o texto do ficheiro: os nomes pela ordem do ficheiro, cada um na secção onde está (os que
  /// vierem antes de qualquer secção contam como [apoiantes]).
  static SupporterLists parse(String text) {
    final founders = <String>[], others = <String>[];
    var into = others;
    for (final raw in text.split(RegExp(r'\r?\n'))) {
      final l = raw.trim();
      if (l.isEmpty || l.startsWith('#')) continue;
      final section = l.toLowerCase();
      if (section == '[fundadores]') {
        into = founders;
      } else if (section == '[apoiantes]') {
        into = others;
      } else {
        into.add(l);
      }
    }
    return SupporterLists(founders: founders, others: others);
  }

  /// Lê o ficheiro de [bundle]; se faltar, não há apoiantes.
  static Future<SupporterLists> load(AssetBundle bundle) async {
    try {
      return parse(await bundle.loadString(kSupportersAsset, cache: false));
    } catch (_) {
      return const SupporterLists();
    }
  }
}
