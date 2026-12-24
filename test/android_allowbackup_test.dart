// android:allowBackup="false" por omissão nos projetos NOVOS (m4-importador-1-1-50, DECISÃO do Líder de
// 14/12). O flutter create não o escreve e por omissão o Android guarda cópia de segurança dos dados da app.
// O IDE põe-no só ao criar o projeto: o Gravar de um projeto que já existe não o acrescenta, e um valor já
// escrito pelo programador (um true, por exemplo) nunca se toca.
import 'dart:io';

import 'package:dartrad_studio/core/android_queries.dart';
import 'package:dartrad_studio/core/codegen.dart' show initialUserUnit;
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// O manifesto principal como o flutter create o escreve (encurtado): sem allowBackup.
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

final _backup = RegExp(r'android:allowBackup\s*=');

void main() {
  group('withAllowBackupFalse', () {
    test('o manifesto do flutter create ganha allowBackup="false" na <application>, uma vez', () {
      final r = withAllowBackupFalse(_modelo)!;
      expect(_backup.allMatches(r), hasLength(1));
      expect(r, contains('android:allowBackup="false"'));
      final app = r.indexOf('<application');
      expect(r.indexOf('android:allowBackup'), greaterThan(app));
      expect(r.indexOf('android:allowBackup'), lessThan(r.indexOf('<activity')));
      // O resto fica igual: tirando o atributo, volta-se ao original.
      expect(r.replaceFirst(RegExp(r'\n?\s*android:allowBackup="false"'), ''), _modelo);
    });

    test('é idempotente', () {
      expect(withAllowBackupFalse(withAllowBackupFalse(_modelo)!), isNull);
    });

    test('um valor do programador nunca se toca: true, false, aspas simples, com espaços', () {
      for (final v in ['android:allowBackup="true"', 'android:allowBackup="false"', "android:allowBackup='true'", 'android:allowBackup = "true"']) {
        final meu = _modelo.replaceFirst('android:label="app"', 'android:label="app"\n        $v');
        expect(withAllowBackupFalse(meu), isNull, reason: v);
      }
    });

    test('um atributo só num comentário não conta, e a nossa linha entra', () {
      final comentado = _modelo.replaceFirst('    <application', '    <!-- android:allowBackup="true" -->\n    <application');
      final r = withAllowBackupFalse(comentado)!;
      expect(r, contains('android:allowBackup="false"'));
      expect(r, contains('<!-- android:allowBackup="true" -->'));
    });

    test('mantém os fins de linha CRLF', () {
      final r = withAllowBackupFalse(_modelo.replaceAll('\n', '\r\n'))!;
      expect(r.replaceAll('\r\n', ''), isNot(contains('\n')));
      expect(_backup.allMatches(r), hasLength(1));
    });

    test('a <application> numa só linha, ou com um > num valor, não parte a tag', () {
      const numa = '<manifest xmlns:android="x"><application android:label="a>b" android:name="n"></application></manifest>';
      final r = withAllowBackupFalse(numa)!;
      expect(r, startsWith('<manifest xmlns:android="x"><application '));
      expect(r, contains('android:label="a>b"'));
      expect(r, contains('android:allowBackup="false"'));
    });

    test('sem <application> não há nada a mudar', () {
      expect(withAllowBackupFalse('<manifest xmlns:android="x"></manifest>'), isNull);
    });

    test('uma <application> num comentário antes da real não engana', () {
      final m = _modelo.replaceFirst('    <application', '    <!-- <application antigo> -->\n    <application');
      final r = withAllowBackupFalse(m)!;
      expect(r, contains('<!-- <application antigo> -->'));
      expect(_backup.allMatches(r), hasLength(1));
      expect(r.indexOf('android:allowBackup'), greaterThan(r.indexOf('<!-- <application antigo> -->')));
    });
  });

  group('syncAndroidAllowBackup (as guardas)', () {
    late Directory tmp;
    late String manifesto;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('dartrad_backup_');
      manifesto = p.join(tmp.path, 'android', 'app', 'src', 'main', 'AndroidManifest.xml');
      File(manifesto).createSync(recursive: true);
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    test('escreve num manifesto normal', () async {
      File(manifesto).writeAsStringSync(_modelo);
      await syncAndroidAllowBackup(tmp.path);
      expect(File(manifesto).readAsStringSync(), contains('android:allowBackup="false"'));
    });

    test('um true do programador mantém-se, byte a byte', () async {
      final meu = _modelo.replaceFirst('android:label="app"', 'android:label="app"\n        android:allowBackup="true"');
      File(manifesto).writeAsStringSync(meu);
      await syncAndroidAllowBackup(tmp.path);
      expect(File(manifesto).readAsStringSync(), meu);
    });

    test('acima de 1 MB salta-se com uma nota, sem falhar', () async {
      final grande = _modelo.replaceFirst('</manifest>', '<!-- ${'x' * (androidManifestMaxBytes + 10)} -->\n</manifest>');
      File(manifesto).writeAsStringSync(grande);
      final notas = <String>[];
      await syncAndroidAllowBackup(tmp.path, log: (l, _) => notas.add(l));
      expect(File(manifesto).readAsStringSync(), grande);
      expect(notas.single, contains('1 MB'));
    });

    test('um manifesto que não é ficheiro normal (uma pasta) salta-se com uma nota, sem falhar', () async {
      File(manifesto).deleteSync();
      Directory(manifesto).createSync();
      final notas = <String>[];
      await syncAndroidAllowBackup(tmp.path, log: (l, _) => notas.add(l));
      expect(notas.single, contains('não é um ficheiro normal'));
    });

    test('sem manifesto (projeto sem Android) não faz nada', () async {
      File(manifesto).deleteSync();
      await syncAndroidAllowBackup(tmp.path);
      expect(File(manifesto).existsSync(), isFalse);
    });

    test('um manifesto com bytes inválidos não falha a gravação: fica uma nota', () async {
      File(manifesto).writeAsBytesSync([0xFF, 0xFE, 0x3C, 0x00]);
      final notas = <String>[];
      await syncAndroidAllowBackup(tmp.path, log: (l, _) => notas.add(l));
      expect(notas, hasLength(1));
    });
  });

  group('o Gravar de um projeto que já existe não acrescenta o atributo', () {
    late Directory tmp;

    setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_backup_'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('saveProject deixa o manifesto antigo sem allowBackup', () async {
      final manifesto = File(p.join(tmp.path, 'android', 'app', 'src', 'main', 'AndroidManifest.xml'))..createSync(recursive: true);
      manifesto.writeAsStringSync(withInternetPermission(_modelo)!);
      final antes = manifesto.readAsBytesSync();
      final io = ProjectIO(FlutterTool('flutter'), '// runtime');
      final proj = RadProject(dir: tmp.path, name: 'Velho', forms: ['Form1'], mainForm: 'Form1');
      await io.saveProject(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
      // (o Gravar pode acrescentar a INTERNET e as <queries>; o allowBackup, nunca)
      expect(manifesto.readAsStringSync(), isNot(contains('allowBackup')));
      expect(manifesto.readAsBytesSync(), antes, reason: 'sem unidades de rede, igual byte a byte');
    });
  });
}
