// A permissão INTERNET no AndroidManifest.xml principal (DECISÃO do Líder de 13/12). O flutter create só a
// põe nos manifestos de debug e de profile, por isso um APK release de um projeto do IDE ficava sem rede
// (um projeto real, por exemplo). O DartRAD acrescenta-a ao gravar, sempre.
import 'dart:io';

import 'package:dartrad_studio/core/android_queries.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';

/// O manifesto principal como o flutter create o escreve (encurtado): sem a INTERNET.
const _modelo = '''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="app"
        android:name="\${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity android:name=".MainActivity" android:exported="true">
        </activity>
    </application>
</manifest>
''';

final _internet = RegExp(r'<uses-permission\s+android:name="android\.permission\.INTERNET"\s*/>');

void main() {
  group('withInternetPermission', () {
    test('o manifesto do flutter create fica com a INTERNET, uma vez, antes da <application>', () {
      final r = withInternetPermission(_modelo)!;
      expect(_internet.allMatches(r), hasLength(1));
      expect(r.indexOf('android.permission.INTERNET'), lessThan(r.indexOf('<application')));
      expect(r.indexOf('android.permission.INTERNET'), greaterThan(r.indexOf('<manifest')));
      expect(r, contains('DartRAD'), reason: 'a linha vai marcada');
    });

    test('é idempotente: com a INTERNET já posta não há nada a mudar', () {
      expect(withInternetPermission(withInternetPermission(_modelo)!), isNull);
    });

    test('se o utilizador já a tem, não se mexe', () {
      final meu = _modelo.replaceFirst(
        '    <application',
        '    <uses-permission android:name="android.permission.INTERNET" />\n    <application',
      );
      expect(withInternetPermission(meu), isNull);
    });

    test('mantém os fins de linha CRLF', () {
      final crlf = _modelo.replaceAll('\n', '\r\n');
      final r = withInternetPermission(crlf)!;
      expect(r.replaceAll('\r\n', ''), isNot(contains('\n')));
      expect(_internet.allMatches(r), hasLength(1));
    });

    test('com aspas simples também conta como já posta (não duplica)', () {
      final meu = _modelo.replaceFirst(
        '    <application',
        "    <uses-permission android:name='android.permission.INTERNET'/>\n    <application",
      );
      expect(withInternetPermission(meu), isNull);
    });

    test('uma INTERNET comentada não conta, e um <manifest> num comentário antes da raiz não engana', () {
      final comentado = '<!-- <manifest antigo> -->\n${_modelo.replaceFirst(
        '    <application',
        '    <!-- <uses-permission android:name="android.permission.INTERNET"/> -->\n    <application',
      )}';
      final r = withInternetPermission(comentado)!;
      expect(r, startsWith('<!-- <manifest antigo> -->\n<manifest xmlns'));
      expect(_internet.allMatches(r), hasLength(2), reason: 'a comentada e a nossa');
      final raiz = r.indexOf('<manifest xmlns');
      expect(r.indexOf('<!-- DartRAD: rede'), greaterThan(r.indexOf('>', raiz)));
    });

    test('um > num atributo da raiz não parte a tag', () {
      final m = _modelo.replaceFirst('<manifest ', '<manifest package="a>b" ');
      final r = withInternetPermission(m)!;
      expect(r, startsWith('<manifest package="a>b" xmlns:android="http://schemas.android.com/apk/res/android">'));
    });

    test('sem <manifest> não se toca', () {
      expect(withInternetPermission('<qualquer coisa/>'), isNull);
    });
  });

  group('ao gravar (project_io)', () {
    late Directory tmp;
    late File manifesto;
    late ProjectIO io;
    RadProject proj() => RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1');

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('internet_gancho_');
      Directory('${tmp.path}/lib').createSync();
      Directory('${tmp.path}/android/app/src/main').createSync(recursive: true);
      File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: app\ndependencies:\n  flutter:\n    sdk: flutter\n');
      manifesto = File('${tmp.path}/android/app/src/main/AndroidManifest.xml');
      io = ProjectIO(FlutterTool('flutter'), '// runtime', unitSources: {'links': '// links'});
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<void> gravar({bool links = false}) {
      final f = CompModel(type: 'TForm', name: 'Form1');
      if (links) f.children.add(CompModel(type: 'TLinks', name: 'Links1'));
      return io.saveProject(proj(), [(root: f, code: 'class TForm1 {}')]);
    }

    test('um projeto sem componentes de rede também fica com a INTERNET no manifesto principal', () async {
      manifesto.writeAsStringSync(_modelo);
      await gravar();
      expect(_internet.allMatches(manifesto.readAsStringSync()), hasLength(1));
      await gravar();
      expect(_internet.allMatches(manifesto.readAsStringSync()), hasLength(1), reason: 'gravar outra vez');
    });

    test('com as <queries> do TLinks, as duas coisas ficam, uma vez cada', () async {
      manifesto.writeAsStringSync(_modelo);
      await gravar(links: true);
      await gravar(links: true);
      final t = manifesto.readAsStringSync();
      expect(_internet.allMatches(t), hasLength(1));
      expect(RegExp('<queries>').allMatches(t), hasLength(1));
      expect(radUnits['links']!.androidQueries, isNotEmpty);
    });
  });
}
