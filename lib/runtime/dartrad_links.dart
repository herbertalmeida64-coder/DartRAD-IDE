// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: LINKS (TLinks, openUrl e share).
// Só entra nos projetos que usam o componente: ao gravar, o DartRAD copia este
// ficheiro para lib/rad/ e acrescenta os pacotes url_launcher e share_plus ao
// pubspec.yaml.
// =============================================================================
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart' as sp;
import 'package:url_launcher/url_launcher.dart' as ul;

import 'dartrad.dart';

/// O que aconteceu a uma partilha.
enum TShareResult {
  /// O utilizador escolheu para onde partilhar.
  srShared,

  /// A folha abriu e o utilizador fechou-a sem escolher. Não é uma falha.
  srDismissed,

  /// A folha abriu, mas a plataforma não diz o que o utilizador fez (Windows, Web, Android antigo).
  srOpened,

  /// Não abriu: texto vazio, ou a plataforma não a abriu.
  srFailed;

  /// Se a folha de partilha chegou a abrir.
  bool get opened => this != TShareResult.srFailed;
}

/// Esquemas que o openUrl nunca abre, mesmo que estejam em [Application.urlSchemes]: correm código,
/// abrem ficheiros locais ou outras apps por dentro (no Windows, o url_launcher usa o ShellExecute).
const Set<String> radBlockedUrlSchemes = {
  'javascript', 'vbscript', 'file', 'data', 'blob', 'about', 'intent', 'content', 'android-app', 'jar',
  'search-ms', 'shell', 'res', 'its', 'mk', 'mhtml', 'hcp', 'smb', 'ldap', 'ldaps', 'jnlp', 'ftp',
};

final RegExp _espaco = RegExp(r'\s');
final RegExp _controlo = RegExp(r'[\x00-\x1f\x7f\\\u200b-\u200f\u2028\u2029\ufeff]');

/// O endereço [url] pronto a abrir, ou null se não serve:
/// - vazio, sem esquema, com espaços, caracteres de controlo ou invisíveis, ou a barra invertida por dentro (os espaços das pontas tiram-se;
///   num `tel:` os espaços do número também);
/// - um esquema fora de [Application.urlSchemes] (sem diferença de maiúsculas) ou proibido
///   ([radBlockedUrlSchemes], incluindo os `ms-…`);
/// - um http(s) sem anfitrião, ou com utilizador antes dele (bom.pt@mau.pt), ou um mailto/tel/geo vazio.
Uri? radLinkUri(String url) {
  var t = url.trim();
  if (t.toLowerCase().startsWith('tel:')) t = t.replaceAll(_espaco, '');
  if (t.isEmpty || _espaco.hasMatch(t) || _controlo.hasMatch(t)) return null;
  final u = Uri.tryParse(t);
  if (u == null || !u.hasScheme) return null;
  final esquema = u.scheme.toLowerCase();
  if (radBlockedUrlSchemes.contains(esquema) || esquema.startsWith('ms-')) return null;
  final aceites = {for (final s in Application.urlSchemes) s.trim().toLowerCase()};
  if (!aceites.contains(esquema)) return null;
  if ((esquema == 'https' || esquema == 'http') && u.host.isEmpty) return null;
  // https://bom.pt@mau.pt vai a mau.pt: o utilizador antes do anfitrião é o truque clássico, recusa-se.
  if ((esquema == 'https' || esquema == 'http') && u.userInfo.isNotEmpty) return null;
  if ((esquema == 'mailto' || esquema == 'tel' || esquema == 'geo') && (u.path.isEmpty || u.hasAuthority)) return null;
  // Alguns clientes de email anexam o ficheiro local de um attach= ou attachment= (a Segurança, 09/12).
  if (esquema == 'mailto' && _temAnexo(u)) return null;
  return u;
}

bool _temAnexo(Uri u) {
  // O RFC 6068 separa os parâmetros por «&»; o «;» também se trata como separador (alguns clientes aceitam-no).
  for (final par in u.query.split(RegExp('[&;]'))) {
    final String nome;
    try {
      nome = Uri.decodeQueryComponent(par.split('=').first).trim().toLowerCase();
    } on FormatException {
      return true; // um escape que não é UTF-8 válido: recusa-se (não lança)
    } on ArgumentError {
      return true;
    }
    if (nome == 'attach' || nome == 'attachment') return true;
  }
  return false;
}

void _diagnostico(String o, String esquema, Object e) {
  // Só em depuração, e nunca o endereço nem o texto (podem ter dados do utilizador).
  if (kDebugMode) debugPrint('DartRAD $o: falhou ($esquema, ${e is Exception ? 'exceção' : 'erro'})');
}

/// A chamada ao sistema do openUrl. Sem o canLaunchUrl: dá false no Android 11+ sem as `<queries>`, mesmo
/// quando o launchUrl abriria.
Future<bool> _launchExterna(Uri u) => ul.launchUrl(u, mode: ul.LaunchMode.externalApplication);

/// O openUrl com a chamada ao sistema dada: os testes provam a decisão sem o plugin.
@visibleForTesting
Future<bool> radOpenUrlWith(String url, Future<bool> Function(Uri) launch) async {
  final u = radLinkUri(url);
  if (u == null) return false;
  try {
    return await launch(u);
  } on Exception catch (e) {
    _diagnostico('openUrl', u.scheme, e);
    return false;
  }
}

/// Um retângulo no meio do ecrã: o iPad pede a origem da folha de partilha (sem ela a partilha falha).
Rect? _origemPorOmissao() {
  final ctx = radNavigatorKey.currentContext;
  final box = ctx?.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  final centro = box.localToGlobal(box.size.center(Offset.zero));
  return Rect.fromCenter(center: centro, width: 1, height: 1);
}

/// O share com o envio dado: os testes provam a decisão sem o plugin. O mailToFallbackEnabled fica como vem
/// (true): só conta na Web, onde, sem a Web Share API, o email é a única saída.
@visibleForTesting
Future<TShareResult> radShareWith(String text, Future<sp.ShareResult> Function(sp.ShareParams) send,
    {String? subject, Rect? origin}) async {
  if (text.trim().isEmpty) return TShareResult.srFailed;
  try {
    final r = await send(
      sp.ShareParams(text: text, subject: subject, sharePositionOrigin: origin ?? _origemPorOmissao()),
    );
    switch (r.status) {
      case sp.ShareResultStatus.success:
        return TShareResult.srShared;
      case sp.ShareResultStatus.dismissed:
        return TShareResult.srDismissed;
      case sp.ShareResultStatus.unavailable:
        return TShareResult.srOpened;
    }
  } on Exception catch (e) {
    _diagnostico('share', 'texto', e);
    return TShareResult.srFailed;
  }
}

/// Abre [url] fora da app: o navegador, o telefone (tel:), o email (mailto:) ou o mapa (geo:).
/// Só os esquemas de [Application.urlSchemes] (e nunca os de [radBlockedUrlSchemes]); devolve false,
/// sem exceção, se o endereço não serve ou se o sistema não o abriu. Valida só o esquema: se o endereço
/// vem de fora (de um servidor, do utilizador), confere também o anfitrião (`radLinkUri(url)?.host`).
Future<bool> openUrl(String url) => radOpenUrlWith(url, _launchExterna);

/// Abre a folha de partilha do sistema com [text] (e o [subject], para o email, se a plataforma o usar).
/// [origin] é o ponto de onde a folha sai no iPad (por omissão, o meio do ecrã). Partilha só texto que o
/// utilizador possa ver: ele escolhe o destino sem rever o conteúdo todo.
Future<TShareResult> share(String text, {String? subject, Rect? origin}) =>
    radShareWith(text, sp.SharePlus.instance.share, subject: subject, origin: origin);

/// Abrir links e partilhar (não visual). Põe um no formulário para o projeto levar a unidade de links;
/// depois, em código: `await links1.openUrl('https://…')` ou `await links1.share('texto')`.
/// Os esquemas aceites estão em [Application.urlSchemes] (por omissão https, mailto, tel e geo).
class TLinks extends TComponent {
  @override
  String get className => 'TLinks';

  /// Ver a função de topo [openUrl].
  Future<bool> openUrl(String url) => radOpenUrlWith(url, _launchExterna);

  /// Ver a função de topo [share].
  Future<TShareResult> share(String text, {String? subject, Rect? origin}) =>
      radShareWith(text, sp.SharePlus.instance.share, subject: subject, origin: origin);
}
