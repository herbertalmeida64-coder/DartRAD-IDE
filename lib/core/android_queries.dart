// O bloco <queries> do AndroidManifest.xml das unidades opcionais (por ex. a de links). No Android 11+ uma
// app só "vê" as outras apps que respondem às intenções declaradas aqui: é o que o canLaunchUrl do
// url_launcher precisa (o launchUrl, que o openUrl do DartRAD usa, abre sem elas).
//
// O DartRAD escreve um bloco seu, marcado, à parte das <queries> que o utilizador tenha: gravar outra vez
// não duplica (com fins de linha CRLF ou LF, e com o bloco reindentado), e sem unidades que o peçam o bloco
// sai e o manifesto fica como estava. Os valores vêm só das constantes de radUnits (meta.dart).
//
// No mesmo passo entra a permissão INTERNET (DECISÃO do Líder de 13/12): o flutter create só a põe nos
// manifestos de debug e de profile, e um APK release ficava sem rede. Entra SEMPRE, e não só quando o projeto
// usa componentes com rede: é uma permissão normal (o Android não pergunta nada ao utilizador) e saber ao
// certo quem usa a rede (imagens por URL, o TWidgetHost, pacotes do utilizador) seria frágil. Não sai: se o
// utilizador já a tiver (ou a nossa linha já lá estiver), não se mexe. Para a tirar de vez, o utilizador
// escreve `<uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>`: conta como
// presente e a nossa não volta (apagar só a nossa linha não chega: volta na gravação seguinte).
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'atomic_write.dart';
import 'flutter_tool.dart' show LineSink;
import 'meta.dart';

const _marcaInicio = '<!-- DartRAD: queries das unidades opcionais (gerado ao gravar; não editar) -->';
const _marcaFim = '<!-- fim DartRAD: queries -->';

/// O bloco do DartRAD, com a indentação e os fins de linha que já estiverem lá.
final RegExp _bloco = RegExp(r'[ \t]*<!-- DartRAD: queries[^\r\n]*-->[\s\S]*?<!-- fim DartRAD: queries -->[ \t]*(\r?\n)?');

final RegExp _acaoValida = RegExp(r'^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+)+$');
final RegExp _esquemaValido = RegExp(r'^[A-Za-z][A-Za-z0-9+.-]*$');

const _marcaInternet = '<!-- DartRAD: rede no APK release (o flutter create só a põe no debug e no profile) -->';

/// Uma `<uses-permission>` da INTERNET, nossa ou do utilizador.
final RegExp _temInternet = RegExp(r'''<uses-permission\b[^>]*android:name\s*=\s*["']android\.permission\.INTERNET["']''');

/// A abertura `<manifest …>` (os atributos podem ir em várias linhas, e um valor entre aspas pode ter `>`).
final RegExp _aberturaManifest = RegExp(r'''<manifest\b(?:[^>"']|"[^"]*"|'[^']*')*>''');

/// Os comentários `<!-- … -->` (um sem fim vai até ao fim do texto).
final RegExp _comentario = RegExp(r'<!--[\s\S]*?(?:-->|$)');

/// O teto do AndroidManifest.xml que se lê ao gravar (um manifesto maior salta-se, com uma nota).
const androidManifestMaxBytes = 1024 * 1024;

/// Põe no android/app/src/main/AndroidManifest.xml do projeto em [dir] o bloco das [queries] (ou tira-o, sem
/// nenhuma) e a permissão INTERNET (ver [withInternetPermission]). As condições da Segurança (09/12): só se lê um ficheiro normal (uma ligação ou junção não se lê
/// nem se escreve: nota no [log]); acima de [androidManifestMaxBytes] salta-se com nota; uma falha não faz
/// falhar a gravação (vai para o [log]); grava-se só pelo writeProjectTextAsync e só quando há mudança.
Future<void> syncAndroidQueries(String dir, List<AndroidQuery> queries, {LineSink? log}) async {
  final caminho = p.join(dir, 'android', 'app', 'src', 'main', 'AndroidManifest.xml');
  void nota(String s) => log?.call('AndroidManifest.xml: $s', false);
  try {
    final tipo = FileSystemEntity.typeSync(caminho, followLinks: false);
    if (tipo == FileSystemEntityType.notFound) return;
    if (tipo != FileSystemEntityType.file) {
      nota('não é um ficheiro normal ($tipo); a INTERNET e as <queries> do DartRAD não se escrevem.');
      return;
    }
    final f = File(caminho);
    if (await f.length() > androidManifestMaxBytes) {
      nota('tem mais de 1 MB; a INTERNET e as <queries> do DartRAD não se escrevem.');
      return;
    }
    final antes = utf8.decode(await f.readAsBytes());
    final comQueries = withAndroidQueries(antes, queries) ?? antes;
    final novo = withInternetPermission(comQueries) ?? comQueries;
    if (novo != antes) await f.writeProjectTextAsync(dir, novo);
  } on Exception catch (e) {
    nota('a INTERNET e as <queries> do DartRAD não se atualizaram ($e).');
  } on ArgumentError catch (e) {
    nota('a INTERNET e as <queries> do DartRAD não se atualizaram (${e.message}).');
  }
}

/// O `android:allowBackup` na abertura da `<application>` (um atributo, com qualquer valor).
final RegExp _temAllowBackup = RegExp(r'\bandroid:allowBackup\s*=');

/// A abertura `<application …>` (os atributos podem ir em várias linhas, e um valor entre aspas pode ter `>`).
final RegExp _aberturaApplication = RegExp(r'''<application\b(?:[^>"']|"[^"]*"|'[^']*')*>''');

/// O [manifest] com `android:allowBackup="false"` na `<application>`, ou null se não há nada a mudar: já
/// tem o atributo (com QUALQUER valor: o do programador nunca se toca; um true mantém-se) ou não há
/// `<application>`. Procura-se sem os comentários, como na INTERNET. Mantém os fins de linha do manifesto.
String? withAllowBackupFalse(String manifest) {
  final semComentarios = manifest.replaceAllMapped(_comentario, (m) => ' ' * m[0]!.length);
  final abertura = _aberturaApplication.firstMatch(semComentarios);
  if (abertura == null) return null;
  if (_temAllowBackup.hasMatch(semComentarios.substring(abertura.start, abertura.end))) return null;
  final depoisDoNome = abertura.start + '<application'.length;
  final eol = manifest.contains('\r\n') ? '\r\n' : '\n';
  // Os atributos em linhas à parte (como o flutter create): o nosso entra à frente, com a mesma indentação.
  final linha = RegExp(r'^(\r?\n)([ \t]+)').firstMatch(manifest.substring(depoisDoNome));
  final inserir = linha == null ? ' android:allowBackup="false"' : '$eol${linha[2]}android:allowBackup="false"';
  return manifest.substring(0, depoisDoNome) + inserir + manifest.substring(depoisDoNome);
}

/// Põe `android:allowBackup="false"` no AndroidManifest.xml principal do projeto em [dir], SÓ ao CRIAR o
/// projeto (o Gravar de um projeto que já existe não chama isto: se o acrescentasse, uma app já publicada
/// deixava de fazer a cópia de segurança dos dados dos utilizadores dela depois de uma atualização). As
/// mesmas guardas da INTERNET (09/12): só um ficheiro normal, teto de [androidManifestMaxBytes], e uma
/// falha não faz falhar a criação (vai para o [log]).
Future<void> syncAndroidAllowBackup(String dir, {LineSink? log}) async {
  final caminho = p.join(dir, 'android', 'app', 'src', 'main', 'AndroidManifest.xml');
  void nota(String s) => log?.call('AndroidManifest.xml: $s', false);
  try {
    final tipo = FileSystemEntity.typeSync(caminho, followLinks: false);
    if (tipo == FileSystemEntityType.notFound) return;
    if (tipo != FileSystemEntityType.file) {
      nota('não é um ficheiro normal ($tipo); o android:allowBackup não se escreve.');
      return;
    }
    final f = File(caminho);
    if (await f.length() > androidManifestMaxBytes) {
      nota('tem mais de 1 MB; o android:allowBackup não se escreve.');
      return;
    }
    final antes = utf8.decode(await f.readAsBytes());
    final novo = withAllowBackupFalse(antes);
    if (novo != null) await f.writeProjectTextAsync(dir, novo);
  } on Exception catch (e) {
    nota('o android:allowBackup não se atualizou ($e).');
  }
}

/// O bloco do DartRAD com as [queries], ou '' sem nenhuma. [eol] é o fim de linha do manifesto.
/// Uma ação ou um esquema com caracteres que não podem ir num atributo XML dão [ArgumentError].
String androidQueriesBlock(List<AndroidQuery> queries, {String eol = '\n'}) {
  if (queries.isEmpty) return '';
  for (final q in queries) {
    if (!_acaoValida.hasMatch(q.action)) throw ArgumentError.value(q.action, 'action', 'ação inválida');
    if (!_esquemaValido.hasMatch(q.scheme)) throw ArgumentError.value(q.scheme, 'scheme', 'esquema inválido');
  }
  final linhas = <String>[
    '    $_marcaInicio',
    '    <queries>',
    for (final q in queries) ...[
      '        <intent>',
      '            <action android:name="${q.action}" />',
      '            <data android:scheme="${q.scheme}" />',
      '        </intent>',
    ],
    '    </queries>',
    '    $_marcaFim',
  ];
  return '${linhas.join(eol)}$eol';
}

/// O [manifest] com o bloco do DartRAD para as [queries] (antes do `</manifest>`), ou null se não há
/// nada a mudar: já está igual, o manifesto não tem `</manifest>`, ou um marcador do DartRAD está partido
/// (o início sem o fim; aí não se toca no ficheiro). Com [queries] vazias tira o bloco.
String? withAndroidQueries(String manifest, List<AndroidQuery> queries) {
  final semBloco = manifest.replaceAll(_bloco, '');
  if (semBloco.contains('<!-- DartRAD: queries') || semBloco.contains(_marcaFim)) return null;
  final fecho = semBloco.lastIndexOf('</manifest>');
  if (fecho < 0) return null;
  final eol = manifest.contains('\r\n') ? '\r\n' : '\n';
  final bloco = androidQueriesBlock(queries, eol: eol);
  final inicioLinha = semBloco.lastIndexOf('\n', fecho) + 1;
  final String novo;
  if (semBloco.substring(inicioLinha, fecho).trim().isEmpty) {
    // O </manifest> está sozinho na linha: o bloco entra logo antes dela.
    novo = semBloco.substring(0, inicioLinha) + bloco + semBloco.substring(inicioLinha);
  } else {
    // Há mais coisas na linha do </manifest> (por ex. tudo numa linha): o bloco entra logo antes dele.
    novo = bloco.isEmpty ? semBloco : semBloco.substring(0, fecho) + eol + bloco + semBloco.substring(fecho);
  }
  return novo == manifest ? null : novo;
}

/// O [manifest] com a permissão INTERNET logo a seguir à abertura `<manifest …>`, numa linha marcada do
/// DartRAD, ou null se não há nada a mudar: já lá está uma (nossa ou do utilizador) ou não há `<manifest`.
String? withInternetPermission(String manifest) {
  // (procura-se sem os comentários, trocados por espaços do mesmo tamanho para as posições não mudarem: uma
  // INTERNET comentada não conta, e um <manifest> num comentário antes da raiz não engana)
  final semComentarios = manifest.replaceAllMapped(_comentario, (m) => ' ' * m[0]!.length);
  if (_temInternet.hasMatch(semComentarios)) return null;
  final abertura = _aberturaManifest.firstMatch(semComentarios);
  if (abertura == null) return null;
  final eol = manifest.contains('\r\n') ? '\r\n' : '\n';
  final linhas = '$eol    $_marcaInternet$eol    <uses-permission android:name="android.permission.INTERNET"/>';
  return manifest.substring(0, abertura.end) + linhas + manifest.substring(abertura.end);
}
