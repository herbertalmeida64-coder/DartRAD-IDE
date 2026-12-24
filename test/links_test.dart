// Unidade opcional de links (TLinks, openUrl e share): o filtro dos esquemas, o url_launcher e o
// share_plus pelos canais simulados, e a infraestrutura (import no código gerado, ficheiro em lib/rad,
// pacotes no pubspec e as <queries> do Android).
import 'dart:io';

import 'package:dartrad_studio/core/android_queries.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/modo_programador.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_links.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, ShareResult, ShareResultStatus;
import 'package:flutter_test/flutter_test.dart';

const _urlChannel = MethodChannel('plugins.flutter.io/url_launcher');
const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> chamadas;
  Object? respostaUrl;
  Object? respostaShare;

  setUp(() {
    chamadas = [];
    respostaUrl = true;
    respostaShare = 'com.exemplo.app';
    Application.urlSchemes = {...Application.defaultUrlSchemes};
    messenger.setMockMethodCallHandler(_urlChannel, (c) async {
      chamadas.add(c);
      final r = respostaUrl;
      if (r is PlatformException) throw r;
      return r;
    });
    messenger.setMockMethodCallHandler(_shareChannel, (c) async {
      chamadas.add(c);
      final r = respostaShare;
      if (r is PlatformException) throw r;
      return r;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_urlChannel, null);
    messenger.setMockMethodCallHandler(_shareChannel, null);
    Application.urlSchemes = {...Application.defaultUrlSchemes};
  });

  group('openUrl', () {
    test('um https aceite vai ao url_launcher, para fora da app, e devolve o resultado dele', () async {
      expect(await openUrl('https://anglicanatenda.app/privacidade'), isTrue);
      expect(chamadas.single.method, 'launch');
      final a = chamadas.single.arguments as Map;
      expect(a['url'], 'https://anglicanatenda.app/privacidade');
      expect(a['useWebView'], isFalse, reason: 'abre fora da app (LaunchMode.externalApplication)');
      expect(a['useSafariVC'], isFalse);
    });

    test('o plugin a dizer que não abriu dá false', () async {
      respostaUrl = false;
      expect(await openUrl('https://exemplo.pt'), isFalse);
      expect(chamadas, hasLength(1));
    });

    test('um erro do plugin dá false, sem exceção', () async {
      respostaUrl = PlatformException(code: 'ACTIVITY_NOT_FOUND');
      expect(await openUrl('tel:+351912345678'), isFalse);
    });

    test('esquemas fora da lista não chegam ao plugin', () async {
      for (final u in ['javascript:alert(1)', 'file:///C:/Windows/win.ini', 'intent://x#Intent;end', 'ftp://a.b/c',
          'http://exemplo.pt']) {
        expect(await openUrl(u), isFalse, reason: u);
      }
      expect(chamadas, isEmpty);
    });

    test('os esquemas por omissão: https, mailto, tel e geo (http não)', () {
      expect(Application.defaultUrlSchemes, {'https', 'mailto', 'tel', 'geo'});
    });

    test('o esquema em maiúsculas conta como o mesmo', () async {
      expect(await openUrl('HTTPS://Exemplo.pt/A'), isTrue);
      expect(await openUrl('MailTo:igreja@exemplo.pt'), isTrue);
      expect(chamadas, hasLength(2));
    });

    test('Application.urlSchemes alarga a lista (por ex. whatsapp e http)', () async {
      expect(await openUrl('whatsapp://send?phone=351912345678'), isFalse);
      Application.urlSchemes = {...Application.defaultUrlSchemes, 'WhatsApp', 'http'};
      expect(await openUrl('whatsapp://send?phone=351912345678'), isTrue);
      expect(await openUrl('http://exemplo.pt'), isTrue);
      expect(chamadas, hasLength(2));
    });

    test('vazio, sem esquema ou com espaços por dentro: false; os espaços das pontas tiram-se', () async {
      for (final u in ['', '   ', 'exemplo.pt', '//exemplo.pt', 'https://exemplo.pt/a b', 'https://exe mplo.pt']) {
        expect(await openUrl(u), isFalse, reason: '"$u"');
      }
      expect(chamadas, isEmpty);
      expect(await openUrl('  https://exemplo.pt/a  '), isTrue);
      expect((chamadas.single.arguments as Map)['url'], 'https://exemplo.pt/a');
    });

    test('um https sem anfitrião não serve', () async {
      expect(await openUrl('https://'), isFalse);
      expect(await openUrl('https:///so-caminho'), isFalse);
      expect(chamadas, isEmpty);
    });
  });

  group('openUrl: o que as revisões pediram', () {
    test('os esquemas proibidos não abrem nem quando alguém os põe em Application.urlSchemes', () async {
      Application.urlSchemes = {...Application.defaultUrlSchemes, 'javascript', 'file', 'data', 'intent',
        'content', 'ms-settings', 'search-ms', ' FILE '};
      for (final u in ['javascript:alert(1)', 'file:///C:/x.exe', 'data:text/html,<b>x</b>', 'intent://x#Intent;end',
          'content://a/b', 'ms-settings:privacy', 'search-ms:query=x', 'FILE:///C:/x']) {
        expect(await openUrl(u), isFalse, reason: u);
      }
      expect(chamadas, isEmpty);
    });

    test('caracteres de controlo e invisíveis por dentro: false', () async {
      for (final u in ['https://exe\u0000mplo.pt', 'https://exemplo.pt/\u200b', 'https://exemplo\u00a0.pt',
          'https://exemplo.pt/\u007f', 'java\tscript:alert(1)']) {
        expect(await openUrl(u), isFalse, reason: u);
      }
      expect(chamadas, isEmpty);
    });

    test('tel com espaços no número abre sem eles; mailto, tel e geo vazios não', () async {
      expect(await openUrl('tel:+351 912 345 678'), isTrue);
      expect((chamadas.single.arguments as Map)['url'], 'tel:+351912345678');
      for (final u in ['tel:', 'mailto:', 'geo:', 'tel:   ']) {
        expect(await openUrl(u), isFalse, reason: u);
      }
      expect(chamadas, hasLength(1));
    });

    test('o esquema e o anfitrião vão ao plugin em minúsculas (como o Uri do Dart os normaliza)', () async {
      expect(await openUrl('HTTPS://Exemplo.PT/Caminho'), isTrue);
      expect((chamadas.single.arguments as Map)['url'], 'https://exemplo.pt/Caminho');
    });

    test('a lista de esquemas com espaços e maiúsculas também serve', () async {
      Application.urlSchemes = {' WhatsApp ', 'HTTPS'};
      expect(await openUrl('whatsapp://send?phone=351912345678'), isTrue);
      expect(await openUrl('https://exemplo.pt'), isTrue);
      expect(await openUrl('tel:+351912345678'), isFalse, reason: 'o tel saiu da lista');
    });

    test('um escape % que não é UTF-8 válido no nome de um parâmetro do mailto recusa-se, sem lançar', () async {
      for (final u in ['mailto:a@b.pt?%E2%28=1', 'mailto:a@b.pt?%FF=1', 'mailto:a@b.pt?subject=x&%C0=1']) {
        expect(radLinkUri(u), isNull, reason: u);
        expect(await radOpenUrlWith(u, (_) async => true), isFalse, reason: u);
      }
    });

    test('mailto, tel e geo nunca têm autoridade; o «;» também separa parâmetros do mailto', () {
      expect(radLinkUri('geo://u:p@h/0,0'), isNull);
      expect(radLinkUri('tel://u@h/123'), isNull);
      expect(radLinkUri('mailto://a@b.pt'), isNull);
      expect(radLinkUri('mailto:a@b.pt?subject=x;attach=C:/x'), isNull);
      expect(radLinkUri('mailto:a@b.pt?subject=ola'), isNotNull);
      expect(radLinkUri('tel:+351912345678'), isNotNull);
      expect(radLinkUri('geo:38.7,-9.1'), isNotNull);
    });

    test('userinfo: um endereço com utilizador antes do anfitrião (bom.pt@mau.pt) recusa-se', () {
      expect(radLinkUri('https://bom.pt@mau.pt/x'), isNull);
      expect(radLinkUri('https://utilizador:senha@exemplo.pt'), isNull);
      expect(radLinkUri('https://exemplo.pt/a@b'), isNotNull, reason: 'um @ no caminho não é userinfo');
      expect(radLinkUri('mailto:ana@exemplo.pt'), isNotNull, reason: 'o mailto tem o @ do endereço');
    });

    test('um MissingPluginException (por ex. sem o plugin) também dá false', () async {
      messenger.setMockMethodCallHandler(_urlChannel, null);
      expect(await openUrl('https://exemplo.pt'), isFalse);
    });
  });

  group('share', () {
    test('partilhado: srShared, com o texto e o assunto', () async {
      expect(await share('Devocional de hoje', subject: 'Tenda'), TShareResult.srShared);
      expect(chamadas.single.method, 'share');
      final a = chamadas.single.arguments as Map;
      expect(a['text'], 'Devocional de hoje');
      expect(a['subject'], 'Tenda');
    });

    test('a folha fechada sem escolher: srDismissed (não é uma falha)', () async {
      respostaShare = '';
      expect(await share('x'), TShareResult.srDismissed);
    });

    test('a plataforma não diz o que o utilizador fez: srOpened', () async {
      respostaShare = 'dev.fluttercommunity.plus/share/unavailable';
      expect(await share('x'), TShareResult.srOpened);
      respostaShare = null;
      expect(await share('x'), TShareResult.srOpened);
    });

    test('um erro do plugin: srFailed, sem exceção', () async {
      respostaShare = PlatformException(code: 'Share callback error');
      expect(await share('x'), TShareResult.srFailed);
    });

    test('texto vazio não abre a folha', () async {
      expect(await share(''), TShareResult.srFailed);
      expect(await share('   '), TShareResult.srFailed);
      expect(chamadas, isEmpty);
    });

    test('sem assunto, o assunto não vai ao plugin; a origem do iPad vai quando é dada', () async {
      expect(await share('x', origin: const Rect.fromLTWH(10, 20, 30, 40)), TShareResult.srShared);
      final a = chamadas.single.arguments as Map;
      expect(a.containsKey('subject'), isFalse);
      expect(a['originX'], 10);
      expect(a['originY'], 20);
      expect(a['originWidth'], 30);
      expect(a['originHeight'], 40);
    });

    test('um MissingPluginException também dá srFailed', () async {
      messenger.setMockMethodCallHandler(_shareChannel, null);
      expect(await share('x'), TShareResult.srFailed);
    });

    test('opened: true quando a folha chegou a abrir', () {
      expect(TShareResult.srShared.opened, isTrue);
      expect(TShareResult.srDismissed.opened, isTrue);
      expect(TShareResult.srOpened.opened, isTrue);
      expect(TShareResult.srFailed.opened, isFalse);
    });
  });

  // Da resposta do GPT 6.2 Astra (09/12), adaptados: a chamada ao sistema injetada prova a decisão sem o plugin.
  group('a decisão, com a chamada ao sistema injetada', () {
    test('um esquema recusado nunca chega ao sistema', () async {
      for (final url in ['javascript:alert(1)', 'file:///local', '/relativo', 'https:///sem-host',
          'https://a.exemplo/ola mundo', r'https://a.exemplo\@mau.pt', r'https:\\a.exemplo']) {
        var chamadas = 0;
        expect(await radOpenUrlWith(url, (_) async {
          chamadas++;
          return true;
        }), isFalse, reason: url);
        expect(chamadas, 0, reason: url);
      }
    });

    test('os esquemas aceites (e os acrescentados) seguem a resposta do sistema', () async {
      Application.urlSchemes = {...Application.defaultUrlSchemes, 'agenda'};
      for (final url in ['https://example.org', 'tel:+351123', 'geo:0,0', 'mailto:a@example.org', 'agenda:hoje']) {
        expect(await radOpenUrlWith(url, (_) async => true), isTrue, reason: url);
        expect(await radOpenUrlWith(url, (_) async => false), isFalse, reason: url);
        expect(await radOpenUrlWith(url, (_) async => throw PlatformException(code: 'x')), isFalse, reason: url);
      }
    });

    test('partilhar: o texto e o assunto chegam, e fechar a folha é srDismissed', () async {
      ShareParams? enviado;
      final r = await radShareWith('Leitura', (p) async {
        enviado = p;
        return const ShareResult('', ShareResultStatus.dismissed);
      }, subject: 'Hoje');
      expect(enviado?.text, 'Leitura');
      expect(enviado?.subject, 'Hoje');
      expect(enviado?.mailToFallbackEnabled, isTrue, reason: 'só conta na Web, onde o email é a saída');
      expect(r, TShareResult.srDismissed);
      var chamadas = 0;
      expect(await radShareWith(' ', (_) async {
        chamadas++;
        return const ShareResult('x', ShareResultStatus.success);
      }), TShareResult.srFailed);
      expect(chamadas, 0);
    });
  });

  group('TLinks', () {
    test('os métodos do componente são os mesmos que as funções', () async {
      final l = TLinks();
      expect(l.className, 'TLinks');
      expect(await l.openUrl('https://exemplo.pt'), isTrue);
      expect(await l.share('olá'), TShareResult.srShared);
      expect(chamadas.map((c) => c.method), ['launch', 'share']);
    });
  });

  group('infraestrutura', () {
    test('o TLinks é da unidade links: url_launcher, share_plus e as queries do Android', () {
      expect(radMeta['TLinks']!.nonVisual, isTrue);
      expect(radMeta['TLinks']!.unit, 'links');
      final u = radUnits['links']!;
      expect(u.file, 'dartrad_links.dart');
      expect(u.packages.keys, containsAll(['url_launcher', 'share_plus']));
      expect(u.androidQueries, isNotEmpty);
      expect(unitsUsedBy(['TButton', 'TLinks']), {'links'});
    });

    test('os dois pacotes contam como plugins para o Modo de programador do Windows', () {
      final tmp = Directory.systemTemp.createTempSync('links_plugins_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      Directory('${tmp.path}/windows').createSync();
      expect(projectPlugins(tmp.path, componentTypes: ['TLinks']), containsAll(['url_launcher', 'share_plus']));
    });

    test('o código gerado importa a unidade', () {
      final form = CompModel(type: 'TForm', name: 'Form1')..children.add(CompModel(type: 'TLinks', name: 'Links1'));
      final code = generateFormBase(form);
      expect(code, contains("import '../rad/dartrad_links.dart';"));
      expect(code, contains('links1 = TLinks()'));
    });

    test('gravar um projeto com TLinks põe a unidade em lib/rad e os pacotes no pubspec', () async {
      final tmp = Directory.systemTemp.createTempSync('links_proj_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      Directory('${tmp.path}/lib').createSync();
      File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: app\ndependencies:\n  flutter:\n    sdk: flutter\n');
      final io = ProjectIO(FlutterTool('flutter'), '// runtime', unitSources: {'links': '// links'});
      final form = CompModel(type: 'TForm', name: 'Form1')..children.add(CompModel(type: 'TLinks', name: 'Links1'));
      await io.saveProject(RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'),
          [(root: form, code: 'class TForm1 {}')]);
      expect(File('${tmp.path}/lib/rad/dartrad_links.dart').readAsStringSync(), '// links');
      final pubspec = File('${tmp.path}/pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('url_launcher:'));
      expect(pubspec, contains('share_plus:'));
    });
  });

  group('as <queries> do AndroidManifest', () {
    const manifesto = '''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:label="app">
    </application>
</manifest>
''';

    test('acrescenta o bloco antes do </manifest>, com VIEW https, DIAL tel, SENDTO mailto e VIEW geo', () {
      final r = withAndroidQueries(manifesto, radUnits['links']!.androidQueries)!;
      expect(r, contains('<queries>'));
      expect(r, contains('android:scheme="https"'));
      expect(RegExp(r'android.intent.action.DIAL"\s*/>\s*<data android:scheme="tel"').hasMatch(r), isTrue);
      expect(RegExp(r'android.intent.action.SENDTO"\s*/>\s*<data android:scheme="mailto"').hasMatch(r), isTrue);
      expect(r, contains('android:scheme="geo"'));
      expect(r.indexOf('<queries>'), greaterThan(r.indexOf('</application>')));
      expect(r.trimRight(), endsWith('</manifest>'));
    });

    test('é idempotente: gravar outra vez não duplica', () {
      final uma = withAndroidQueries(manifesto, radUnits['links']!.androidQueries)!;
      expect(withAndroidQueries(uma, radUnits['links']!.androidQueries), isNull, reason: 'null = nada a mudar');
    });

    test('mantém as <queries> do utilizador (o bloco do DartRAD é à parte e marcado)', () {
      const meu = '''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <queries><package android:name="com.whatsapp" /></queries>
    <application android:label="app"></application>
</manifest>
''';
      final r = withAndroidQueries(meu, radUnits['links']!.androidQueries)!;
      expect(r, contains('<package android:name="com.whatsapp" />'));
      expect(RegExp('<queries>').allMatches(r).length, 2);
      expect(r, contains('DartRAD: queries'));
    });

    test('sem unidades com queries, o bloco do DartRAD sai (e o resto fica igual)', () {
      final com = withAndroidQueries(manifesto, radUnits['links']!.androidQueries)!;
      expect(withAndroidQueries(com, const []), manifesto);
      expect(withAndroidQueries(manifesto, const []), isNull);
    });

    test('CRLF: o bloco sai com CRLF, gravar outra vez não duplica e tirar devolve o original', () {
      final crlf = manifesto.replaceAll('\n', '\r\n');
      final q = radUnits['links']!.androidQueries;
      final uma = withAndroidQueries(crlf, q)!;
      expect(uma.replaceAll('\r\n', ''), isNot(contains('\n')), reason: 'nenhum LF solto');
      expect(withAndroidQueries(uma, q), isNull);
      expect(withAndroidQueries(uma, const []), crlf);
    });

    test('o bloco reindentado pelo utilizador continua a ser reconhecido', () {
      final q = radUnits['links']!.androidQueries;
      final uma = withAndroidQueries(manifesto, q)!;
      final reindentado = uma.replaceAll('    <!-- DartRAD', '\t<!-- DartRAD').replaceAll('    <!-- fim', '  <!-- fim');
      final r = withAndroidQueries(reindentado, q)!;
      expect(RegExp('<queries>').allMatches(r).length, 1);
    });

    test('um bloco desatualizado é trocado (não acrescentado)', () {
      final velho = withAndroidQueries(manifesto, const [(action: 'android.intent.action.VIEW', scheme: 'sms')])!;
      final r = withAndroidQueries(velho, radUnits['links']!.androidQueries)!;
      expect(r, isNot(contains('"sms"')));
      expect(RegExp('<queries>').allMatches(r).length, 1);
    });

    test('dois blocos (por ex. de uma junção): saem os dois e fica um', () {
      final q = radUnits['links']!.androidQueries;
      final bloco = androidQueriesBlock(q);
      final dois = manifesto.replaceFirst('</manifest>', '$bloco$bloco</manifest>');
      final r = withAndroidQueries(dois, q)!;
      expect(RegExp('<queries>').allMatches(r).length, 1);
    });

    test('um marcador partido (o início sem o fim): não se toca no manifesto', () {
      const partido = '''<manifest>
    <!-- DartRAD: queries das unidades opcionais (gerado ao gravar; não editar) -->
    <queries></queries>
</manifest>
''';
      expect(withAndroidQueries(partido, radUnits['links']!.androidQueries), isNull);
    });

    test('tudo numa linha: o bloco entra antes do </manifest> e não antes do <manifest>', () {
      const umaLinha = '<manifest xmlns:android="x"><application/></manifest>';
      final q = radUnits['links']!.androidQueries;
      final r = withAndroidQueries(umaLinha, q)!;
      expect(r.indexOf('<queries>'), greaterThan(r.indexOf('<application/>')));
      expect(r.trimRight(), endsWith('</manifest>'));
      expect(withAndroidQueries(r, q), isNull);
    });

    test('uma ação ou um esquema que não pode ir num atributo XML dá ArgumentError', () {
      expect(() => androidQueriesBlock(const [(action: 'a" b', scheme: 'https')]), throwsArgumentError);
      expect(() => androidQueriesBlock(const [(action: 'android.intent.action.VIEW', scheme: 'x"/><y')]),
          throwsArgumentError);
    });

    test('um manifesto sem </manifest> não se toca', () {
      expect(withAndroidQueries('<manifest>', radUnits['links']!.androidQueries), isNull);
    });
  });
  // A Segurança ao 808d929 (09/12): o mailto sem anexos, a lista negra alargada e o gancho das <queries>.
  group('a Segurança: o mailto e a lista negra', () {
    test('mailto com attach ou attachment (alguns clientes anexam um ficheiro local) não abre', () async {
      for (final u in ['mailto:a@b.pt?attach=C:/Windows/win.ini', 'mailto:a@b.pt?subject=x&Attachment=/etc/passwd',
          'mailto:a@b.pt?ATTACH=x', 'mailto:a@b.pt?attach']) {
        expect(await openUrl(u), isFalse, reason: u);
      }
      expect(chamadas, isEmpty);
      expect(await openUrl('mailto:a@b.pt?subject=Ol%C3%A1&body=x'), isTrue);
    });

    test('hcp, smb, ldap, ldaps, jnlp e ftp na lista negra (ganham à lista do utilizador)', () async {
      const novos = ['hcp', 'smb', 'ldap', 'ldaps', 'jnlp', 'ftp'];
      expect(radBlockedUrlSchemes, containsAll(novos));
      Application.urlSchemes = {...Application.defaultUrlSchemes, ...novos};
      for (final e in novos) {
        expect(await openUrl('$e://servidor/x'), isFalse, reason: e);
      }
      expect(chamadas, isEmpty);
    });
  });

  group('o gancho das <queries> ao gravar (project_io)', () {
    late Directory tmp;
    late File manifesto;
    late ProjectIO io;
    late List<String> notas;
    RadProject proj() => RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1');
    CompModel form({bool links = true}) {
      final f = CompModel(type: 'TForm', name: 'Form1');
      if (links) f.children.add(CompModel(type: 'TLinks', name: 'Links1'));
      return f;
    }

    const original = '<manifest xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <application android:label="app"></application>\n</manifest>\n';

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('links_gancho_');
      Directory('${tmp.path}/lib').createSync();
      Directory('${tmp.path}/android/app/src/main').createSync(recursive: true);
      File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: app\ndependencies:\n  flutter:\n    sdk: flutter\n');
      manifesto = File('${tmp.path}/android/app/src/main/AndroidManifest.xml');
      io = ProjectIO(FlutterTool('flutter'), '// runtime', unitSources: {'links': '// links'});
      notas = [];
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<void> gravar({bool links = true}) =>
        io.saveProject(proj(), [(root: form(links: links), code: 'class TForm1 {}')], log: (l, _) => notas.add(l));

    test('gravar com o TLinks escreve o bloco no AndroidManifest.xml', () async {
      manifesto.writeAsStringSync(original);
      await gravar();
      final t = manifesto.readAsStringSync();
      expect(t, contains('<!-- DartRAD: queries'));
      expect(t, contains('android:scheme="tel"'));
      await gravar();
      expect(RegExp('<queries>').allMatches(manifesto.readAsStringSync()).length, 1, reason: 'gravar outra vez');
    });

    test('gravar sem o TLinks tira o bloco e o manifesto volta ao que era', () async {
      manifesto.writeAsStringSync(original);
      await gravar();
      await gravar(links: false);
      // (fica só a INTERNET, que entra sempre: android_internet_test)
      expect(manifesto.readAsStringSync(), withInternetPermission(original));
    });

    test('sem AndroidManifest.xml (por ex. um projeto só para Windows): nada se escreve nem se queixa', () async {
      await gravar();
      expect(manifesto.existsSync(), isFalse);
      expect(notas.where((n) => n.contains('AndroidManifest')), isEmpty);
    });

    test('o manifesto como ligação não se lê nem se escreve: o manifesto e o alvo ficam intactos, e fica uma nota',
        () async {
      final alvo = File('${tmp.path}/alvo.xml')..writeAsStringSync(original);
      try {
        Link(manifesto.path).createSync(alvo.path);
      } on FileSystemException catch (e) {
        markTestSkipped('este Windows não deixa criar ligações: ${e.osError?.message}');
        return;
      }
      await gravar();
      expect(alvo.readAsStringSync(), original);
      expect(FileSystemEntity.typeSync(manifesto.path, followLinks: false), FileSystemEntityType.link);
      expect(File(Link(manifesto.path).targetSync()).absolute.uri, File(alvo.path).absolute.uri);
      expect(notas.where((n) => n.contains('AndroidManifest')), hasLength(1));
    });

    test('um manifesto acima de 1 MB salta-se com uma nota', () async {
      final grande = original.replaceFirst('</manifest>', '<!-- ${'x' * (1024 * 1024)} -->\n</manifest>');
      manifesto.writeAsStringSync(grande);
      await gravar();
      expect(manifesto.readAsStringSync(), grande);
      expect(notas.where((n) => n.contains('AndroidManifest')), hasLength(1));
    });

    test('uma falha no passo não faz falhar a gravação: vai para o registo', () async {
      Directory(manifesto.path).createSync();
      await gravar();
      expect(File('${tmp.path}/lib/rad/dartrad_links.dart').existsSync(), isTrue, reason: 'o resto gravou-se');
      expect(notas.where((n) => n.contains('AndroidManifest')), hasLength(1));
    });

    test('um manifesto que não é UTF-8 dá nota e não se toca', () async {
      manifesto.writeAsBytesSync([0x3c, 0x6d, 0xff, 0xfe, 0x3e]);
      await gravar();
      expect(manifesto.readAsBytesSync(), [0x3c, 0x6d, 0xff, 0xfe, 0x3e]);
      expect(notas.where((n) => n.contains('AndroidManifest')), hasLength(1));
    });
  });
}
