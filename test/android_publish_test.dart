// Publicar para Android: build.gradle (Kotlin e Groovy), key.properties, .gitignore, versão do
// pubspec e linha de comando do keytool. Nada aqui corre o keytool, o Gradle ou a rede.
//
// Os ficheiros de test/fixtures/android_publish vêm dos modelos reais do Flutter:
//  - app_build_gradle_kts.txt: `flutter create` do Flutter 3.47 no Windows (Kotlin DSL; lido com CRLF);
//  - app_build_gradle_groovy.txt: o modelo Groovy anterior à passagem para KTS (Flutter 3.24);
//  - app_build_gradle_groovy_antigo.txt: o modelo Groovy de 2023 (`signingConfig signingConfigs.debug`).
import 'dart:io';

import 'package:dartrad_studio/core/android_publish.dart';
import 'package:dartrad_studio/ui/publish_android_dialog.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Um ficheiro de exemplo. Os fins de linha ficam fixos ([crlf] ou LF), seja qual for o que o Git
/// pôs no disco: o `flutter create` no Windows escreve CRLF e os testes verificam que se mantêm.
String fixture(String name, {bool crlf = false}) {
  final lf = File('test/fixtures/android_publish/$name').readAsStringSync().replaceAll('\r\n', '\n');
  return crlf ? lf.replaceAll('\n', '\r\n') : lf;
}

int count(String s, String what) => what.allMatches(s).length;

/// As chavetas (fora de strings e comentários de linha) estão equilibradas.
bool balanced(String s) {
  var depth = 0;
  for (final line in s.split('\n')) {
    final code = line.replaceAll(RegExp(r'"[^"]*"'), '').replaceAll(RegExp(r"'[^']*'"), '').split('//').first;
    for (final ch in code.split('')) {
      if (ch == '{') depth++;
      if (ch == '}') depth--;
      if (depth < 0) return false;
    }
  }
  return depth == 0;
}

void main() {
  group('build.gradle.kts (flutter create)', () {
    final src = fixture('app_build_gradle_kts.txt', crlf: true);

    test('lê o key.properties e assina o release com ele', () {
      final r = patchAppGradle(src, kotlin: true);
      expect(r.status, GradlePatchStatus.patched);
      final t = r.text;
      // Os imports no topo (com `java.util.Properties()` o Gradle Kotlin falha: `java` é a extensão).
      expect(t, startsWith('import java.io.FileInputStream\r\nimport java.util.Properties\r\n\r\nplugins {'));
      expect(t, contains('val keystoreProperties = Properties()'));
      expect(t, isNot(contains('java.util.Properties()')));
      expect(t, contains('val keystorePropertiesFile = rootProject.file("key.properties")'));
      expect(t, contains('keystoreProperties.load(FileInputStream(keystorePropertiesFile))'));
      expect(t, contains('    signingConfigs {\r\n        create("release") {\r\n'));
      expect(t, contains('keyAlias = keystoreProperties["keyAlias"] as String?'));
      expect(t, contains('storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }'));
      expect(
        t,
        isNot(contains('signingConfig = signingConfigs.getByName("debug")')),
        reason: 'a linha do modelo foi substituída',
      );
      expect(
        t,
        contains(
          'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") '
          'else signingConfigs.getByName("debug")',
        ),
      );
      // A ordem: plugins, leitura do key.properties, android { signingConfigs, buildTypes }.
      expect(t.indexOf('plugins {'), lessThan(t.indexOf('val keystoreProperties')));
      expect(t.indexOf('val keystoreProperties'), lessThan(t.indexOf('android {')));
      expect(t.indexOf('signingConfigs {'), lessThan(t.indexOf('buildTypes {')));
      expect(t.indexOf('android {'), lessThan(t.indexOf('signingConfigs {')));
      // O resto fica igual e as chavetas batem certo.
      expect(t, contains('namespace = "com.exemplo.tmpl_app"'));
      expect(t, contains('kotlin {\r\n    compilerOptions {'));
      expect(t, contains('flutter {\r\n    source = "../.."\r\n}'));
      expect(balanced(t), isTrue);
      expect(t.contains(RegExp(r'[^\r]\n')), isFalse, reason: 'mantém os fins de linha CRLF');
    });

    test('correr duas vezes não duplica nada', () {
      final once = patchAppGradle(src, kotlin: true).text;
      final twice = patchAppGradle(once, kotlin: true);
      expect(twice.status, GradlePatchStatus.alreadyPatched);
      expect(twice.text, once);
      expect(count(once, 'signingConfigs {'), 1);
      expect(count(once, 'create("release")'), 1);
      expect(count(once, 'val keystoreProperties ='), 1);
      expect(count(once, 'import java.util.Properties'), 1);
    });

    test('imports que já existem não se repetem', () {
      final withImport = 'import java.util.Properties\r\n$src';
      final t = patchAppGradle(withImport, kotlin: true).text;
      expect(count(t, 'import java.util.Properties'), 1);
      expect(count(t, 'import java.io.FileInputStream'), 1);
    });

    test('sem buildTypes nem signingConfigs: cria os dois dentro do android', () {
      const kts = 'plugins {\n    id("com.android.application")\n}\n\nandroid {\n    namespace = "a.b"\n}\n';
      final t = patchAppGradle(kts, kotlin: true).text;
      expect(t.indexOf('signingConfigs {'), lessThan(t.indexOf('buildTypes {')));
      expect(t, contains('    buildTypes {\n        release {\n            signingConfig = if'));
      expect(t.trimRight(), endsWith('}'));
      expect(balanced(t), isTrue);
    });

    test('com signingConfigs só de debug: acrescenta o release lá dentro', () {
      final withDebug = src.replaceFirst(
        '    buildTypes {',
        '    signingConfigs {\r\n        getByName("debug") {\r\n        }\r\n    }\r\n\r\n    buildTypes {',
      );
      final t = patchAppGradle(withDebug, kotlin: true).text;
      expect(count(t, 'signingConfigs {'), 1);
      expect(t, contains('signingConfigs {\r\n        create("release") {'));
      expect(t, contains('getByName("debug") {'));
      expect(balanced(t), isTrue);
    });

    test('assinatura release feita à mão (sem key.properties): não lhe toca', () {
      final custom = src.replaceFirst(
        '    buildTypes {',
        '    signingConfigs {\r\n        create("release") {\r\n            storeFile = file("x.jks")\r\n        }\r\n    }\r\n    buildTypes {',
      );
      final r = patchAppGradle(custom, kotlin: true);
      expect(r.status, GradlePatchStatus.customSigning);
      expect(r.text, custom);
    });

    test('o que está em comentários e strings não engana o leitor', () {
      const kts =
          '// android { isto é um comentário }\n'
          'val x = "android { também não }"\n'
          'android {\n    buildTypes {\n        release {\n            // signingConfig = nada\n'
          '            signingConfig = signingConfigs.getByName("debug") // a do modelo\n        }\n    }\n}\n';
      final t = patchAppGradle(kts, kotlin: true).text;
      expect(t, contains('// android { isto é um comentário }'));
      expect(t, contains('"android { também não }"'));
      expect(t, contains('// signingConfig = nada'));
      expect(t, contains('signingConfigs.getByName("debug") // a do modelo'));
      expect(t, contains('signingConfig = if (keystorePropertiesFile.exists())'));
      expect(t.indexOf('val keystoreProperties'), greaterThan(t.indexOf('val x =')));
    });

    test('estrutura desconhecida: recusa com uma mensagem clara', () {
      expect(
        () => patchAppGradle('plugins { id("x") }\n', kotlin: true),
        throwsA(isA<AndroidPublishError>().having((e) => e.message, 'message', contains('android { }'))),
      );
    });
  });

  group('build.gradle (Groovy)', () {
    test('modelo Groovy do Flutter 3.24', () {
      final src = fixture('app_build_gradle_groovy.txt');
      final r = patchAppGradle(src, kotlin: false);
      expect(r.status, GradlePatchStatus.patched);
      final t = r.text;
      expect(t, contains('def keystoreProperties = new Properties()'));
      expect(t, contains("def keystorePropertiesFile = rootProject.file('key.properties')"));
      expect(t, contains('keystoreProperties.load(new FileInputStream(keystorePropertiesFile))'));
      expect(t, contains('    signingConfigs {\n        release {\n'));
      expect(t, contains("keyAlias = keystoreProperties['keyAlias']"));
      expect(t, contains("storeFile = keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null"));
      expect(
        t,
        contains('signingConfig = keystorePropertiesFile.exists() ? signingConfigs.release : signingConfigs.debug'),
      );
      expect(t, isNot(contains('signingConfig = signingConfigs.debug')));
      expect(t.indexOf('signingConfigs {'), lessThan(t.indexOf('buildTypes {')));
      expect(t.indexOf('plugins {'), lessThan(t.indexOf('def keystoreProperties')));
      expect(balanced(t), isTrue);

      final again = patchAppGradle(t, kotlin: false);
      expect(again.status, GradlePatchStatus.alreadyPatched);
      expect(again.text, t);
    });

    test('modelo Groovy antigo (signingConfig sem =)', () {
      final src = fixture('app_build_gradle_groovy_antigo.txt');
      final t = patchAppGradle(src, kotlin: false).text;
      expect(t, isNot(contains('signingConfig signingConfigs.debug')));
      expect(count(t, 'signingConfig = keystorePropertiesFile.exists()'), 1);
      expect(t, contains('def localProperties = new Properties()'), reason: 'o resto fica');
      expect(t.indexOf('def flutterVersionName'), lessThan(t.indexOf('def keystoreProperties')));
      expect(t, contains('dependencies {}'));
      expect(balanced(t), isTrue);
      expect(patchAppGradle(t, kotlin: false).text, t);
    });

    test('release com getByName(\'release\') e sem signingConfig: acrescenta a linha', () {
      const g = "android {\n  buildTypes {\n    getByName('release') {\n      minifyEnabled false\n    }\n  }\n}\n";
      final t = patchAppGradle(g, kotlin: false).text;
      expect(t, contains("getByName('release') {\n      signingConfig = keystorePropertiesFile.exists()"));
      expect(t, contains('  signingConfigs {\n    release {\n      keyAlias'), reason: 'usa a indentação do ficheiro');
      expect(t, contains('minifyEnabled false'));
      expect(balanced(t), isTrue);
    });
  });

  test('escrever o build.gradle guarda uma cópia do original (só a primeira)', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_publicar');
    addTearDown(() => tmp.delete(recursive: true));
    final f = File(p.join(tmp.path, 'android', 'app', 'build.gradle.kts'))..createSync(recursive: true);
    final original = fixture('app_build_gradle_kts.txt', crlf: true);
    f.writeAsStringSync(original);
    expect(findAppGradle(tmp.path)?.kotlin, isTrue);
    final patch = patchAppGradle(original, kotlin: true);
    writeGradlePatch(f.path, patch);
    expect(File('${f.path}$gradleBackupSuffix').readAsStringSync(), original);
    expect(f.readAsStringSync(), patch.text);
    // Segunda vez: nada muda e a cópia continua a ser o original.
    writeGradlePatch(f.path, patchAppGradle(f.readAsStringSync(), kotlin: true));
    expect(File('${f.path}$gradleBackupSuffix').readAsStringSync(), original);
    expect(f.readAsStringSync(), patch.text);
  });

  group('key.properties', () {
    test('o conteúdo da documentação do Flutter', () {
      final t = keyPropertiesContent(
        const SigningProps(
          storeFile: r'C:\Users\ana\upload-keystore.jks',
          keyAlias: 'upload',
          storePassword: 'segredo1',
          keyPassword: 'segredo2',
        ),
      );
      expect(
        t,
        'storePassword=segredo1\n'
        'keyPassword=segredo2\n'
        'keyAlias=upload\n'
        'storeFile=C:/Users/ana/upload-keystore.jks\n',
      );
    });

    test('carateres especiais são escapados e voltam iguais', () {
      const props = SigningProps(
        storeFile: r'D:\chaves\minha app\ç.jks',
        keyAlias: 'upload',
        storePassword: r' a\b=c:d#e!ção',
        keyPassword: 'x',
      );
      final t = keyPropertiesContent(props);
      expect(t, contains(r'storePassword=\ a\\b=c:d#e!\u00e7\u00e3o'));
      expect(t.codeUnits.every((c) => c < 0x80), isTrue, reason: 'o Gradle lê o ficheiro em ISO-8859-1');
      final back = parseProperties(t);
      expect(back['storePassword'], props.storePassword);
      expect(back['storeFile'], 'D:/chaves/minha app/ç.jks');
      expect(back['keyAlias'], 'upload');
    });
  });

  group('.gitignore', () {
    test('acrescenta o key.properties e a keystore de dentro do projeto, uma só vez', () {
      final root = p.join(Directory.systemTemp.path, 'proj');
      final entries = signingGitignoreEntries(root, p.join(root, 'android', 'upload-keystore.jks'));
      expect(entries, ['/android/key.properties', '/android/.*.tmp', '/android/upload-keystore.jks']);
      final original = fixture('gitignore_raiz.txt', crlf: true);
      final t = ensureGitignoreEntries(original, entries);
      expect(t, startsWith(original));
      expect(t, contains('$gitignoreHeader\r\n/android/key.properties\r\n/android/.*.tmp\r\n/android/upload-keystore.jks\r\n'));
      expect(ensureGitignoreEntries(t, entries), t, reason: 'idempotente');
      expect(ensureGitignoreEntries(t, ['android/key.properties']), t, reason: 'com ou sem a barra inicial');
    });

    test('keystore fora do projeto: só o key.properties; .gitignore vazio também serve', () {
      final root = p.join(Directory.systemTemp.path, 'proj');
      final entries = signingGitignoreEntries(root, p.join(Directory.systemTemp.path, 'chaves', 'a.jks'));
      expect(entries, ['/android/key.properties', '/android/.*.tmp']);
      expect(ensureGitignoreEntries('', entries), '$gitignoreHeader\n/android/key.properties\n/android/.*.tmp\n');
    });
  });

  group('versão do pubspec', () {
    test('ler e escrever', () {
      final src = fixture('pubspec.txt', crlf: true);
      final v = readPubspecVersion(src);
      expect(v.name, '1.0.0');
      expect(v.build, 1);
      final out = writePubspecVersion(src, const AppVersion('1.2.3', 45));
      expect(readPubspecVersion(out).toString(), '1.2.3+45');
      expect(out.replaceFirst('version: 1.2.3+45', 'version: 1.0.0+1'), src, reason: 'o resto fica igual');
    });

    test('sem linha version: assume 1.0.0+1 e acrescenta-a depois da descrição', () {
      const src = 'name: app\ndescription: "Uma app"\n\nenvironment:\n  sdk: ^3.5.0\n';
      expect(readPubspecVersion(src).toString(), '1.0.0+1');
      final out = writePubspecVersion(src, const AppVersion('2.0.0', 7));
      expect(out, 'name: app\ndescription: "Uma app"\nversion: 2.0.0+7\n\nenvironment:\n  sdk: ^3.5.0\n');
    });

    test('versões sem número de compilação ou com comentário', () {
      expect(readPubspecVersion('version: 3.1.0\n').toString(), '3.1.0+1');
      expect(readPubspecVersion('version: 3.1.0+9 # nota\n').toString(), '3.1.0+9');
      expect(writePubspecVersion('version: 3.1.0+9 # nota\n', const AppVersion('3.1.1', 10)), 'version: 3.1.1+10\n');
    });

    test('validação', () {
      expect(validateVersionName('1.2.3'), isNull);
      expect(validateVersionName('1.2'), isNull);
      expect(validateVersionName('1.2.3-beta'), isNotNull);
      expect(validateVersionName(''), isNotNull);
      expect(validateBuildNumber('12'), isNull);
      expect(validateBuildNumber('0'), isNotNull);
      expect(validateBuildNumber('abc'), isNotNull);
    });
  });

  group('keytool', () {
    const k = NewKeystore(
      path: r'C:\Users\ana\chaves\minha app.jks',
      alias: 'upload',
      password: 'NaoEhReal-123',
      name: 'Ana Silva',
      organisation: 'Igreja, Lda.',
      country: 'pt',
      validityYears: 30,
    );

    test('a linha de comando do -genkeypair não leva as palavras-passe', () {
      final args = keytoolGenKeyArgs(k);
      expect(args.take(2), ['-genkeypair', '-v']);
      expect(args.sublist(args.indexOf('-keystore'), args.indexOf('-keystore') + 2), [
        '-keystore',
        r'C:\Users\ana\chaves\minha app.jks',
      ]);
      expect(args[args.indexOf('-keyalg') + 1], 'RSA');
      expect(args[args.indexOf('-keysize') + 1], '2048');
      expect(args[args.indexOf('-validity') + 1], '${30 * 365}');
      expect(args[args.indexOf('-alias') + 1], 'upload');
      expect(args[args.indexOf('-dname') + 1], r'CN=Ana Silva, O=Igreja\, Lda., C=PT');
      expect(args[args.indexOf('-storepass:env') + 1], keytoolStorePassEnv);
      expect(args[args.indexOf('-keypass:env') + 1], keytoolKeyPassEnv);
      expect(args.any((a) => a.contains(k.password)), isFalse);
      final env = keytoolPasswordEnv(k.password, k.password);
      expect(env, {keytoolStorePassEnv: k.password, keytoolKeyPassEnv: k.password});
      final shown = keytoolDisplay('keytool.exe', args);
      expect(shown, contains(r'"C:\Users\ana\chaves\minha app.jks"'));
      expect(shown, isNot(contains(k.password)));
    });

    test('-list para confirmar uma keystore existente', () {
      expect(keytoolCheckArgs('a.jks', 'upload'), [
        '-list',
        '-keystore',
        'a.jks',
        '-alias',
        'upload',
        '-storepass:env',
        keytoolStorePassEnv,
      ]);
    });

    test('dname sem organização nem país e com carateres a escapar', () {
      expect(
        keytoolDname(const NewKeystore(path: 'x', alias: 'a', password: 'p', name: '#1 "A+B"')),
        r'CN=\#1 \"A\+B\"',
      );
    });

    test('onde procurar o keytool: JAVA_HOME, Android Studio, PATH', () {
      final found = <String>{};
      String? find(Map<String, String> env, Set<String> files, {String? onPath}) => findKeytool(
        environment: env,
        exists: (f) {
          found.add(f);
          return files.contains(f);
        },
        which: () => onPath,
        windows: true,
      );
      const studio = r'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe';
      expect(find({'JAVA_HOME': r'C:\jdk'}, {r'C:\jdk\bin\keytool.exe', studio}), r'C:\jdk\bin\keytool.exe');
      expect(find({'JAVA_HOME': r'C:\jdk'}, {studio}), studio);
      expect(find({}, {}, onPath: r'C:\outro\keytool.exe'), r'C:\outro\keytool.exe');
      expect(find({}, {}), isNull);
    });

    test('as palavras-passe saem das linhas de saída', () {
      expect(redactSecrets('erro com NaoEhReal-123 aqui', ['NaoEhReal-123', '']), 'erro com **** aqui');
    });
  });

  test('o comando e o ficheiro de saída', () {
    expect(flutterBuildArgs(AndroidOutput.appBundle), ['build', 'appbundle', '--release']);
    expect(flutterBuildArgs(AndroidOutput.apk), ['build', 'apk', '--release']);
    expect(
      androidOutputFile('proj', AndroidOutput.appBundle),
      p.join('proj', 'build', 'app', 'outputs', 'bundle', 'release', 'app-release.aab'),
    );
    expect(
      androidOutputFile('proj', AndroidOutput.apk),
      p.join('proj', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
    );
  });

  test('o Android SDK: variável de ambiente ou local.properties', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_sdk');
    addTearDown(() => tmp.delete(recursive: true));
    final sdk = Directory(p.join(tmp.path, 'sdk'))..createSync();
    expect(findAndroidSdk(tmp.path, environment: {'ANDROID_HOME': sdk.path}), sdk.path);
    File(p.join(tmp.path, 'android', 'local.properties'))
      ..createSync(recursive: true)
      ..writeAsStringSync('sdk.dir=${sdk.path.replaceAll('\\', '\\\\').replaceAll(':', '\\:')}\n');
    expect(findAndroidSdk(tmp.path, environment: {}), sdk.path);
    File(p.join(tmp.path, 'android', 'local.properties')).deleteSync();
    expect(findAndroidSdk(tmp.path, environment: {'ANDROID_HOME': p.join(tmp.path, 'nao_existe')}), isNull);
    expect(
      mentionsMissingAndroidSdk('[!] No Android SDK found. Try setting the ANDROID_HOME environment variable.'),
      isTrue,
    );
    expect(mentionsMissingAndroidSdk('Running Gradle task \'bundleRelease\'...'), isFalse);
  });

  test('o que o diálogo propõe: versão do pubspec e a keystore do key.properties (sem palavras-passe)', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_publicar_def');
    addTearDown(() => tmp.delete(recursive: true));
    File(p.join(tmp.path, 'pubspec.yaml')).writeAsStringSync('name: minha_app\nversion: 2.1.0+12\n');
    final home = p.join(tmp.path, 'casa');
    var d = readPublishDefaults(tmp.path, home: home);
    expect(d.version.toString(), '2.1.0+12');
    expect(d.existing, isFalse);
    expect(d.alias, 'upload');
    expect(d.keystorePath, p.join(home, 'keystores', 'minha_app-upload-keystore.jks'));
    expect(d.newKeystorePath, d.keystorePath);

    File(p.join(tmp.path, 'android', 'key.properties'))
      ..createSync(recursive: true)
      ..writeAsStringSync('storePassword=x\nkeyPassword=y\nkeyAlias=chave\nstoreFile=../../chaves/a.jks\n');
    d = readPublishDefaults(tmp.path, home: home);
    expect(d.existing, isTrue);
    expect(d.alias, 'chave');
    expect(d.keystorePath, p.join(tmp.path, 'chaves', 'a.jks'), reason: 'relativo a android/app, como no Gradle');
  });

  group('o diálogo', () {
    const defaults = AndroidPublishDefaults(
      version: AppVersion('1.4.0', 9),
      keystorePath: r'C:\casa\keystores\app-upload-keystore.jks',
      alias: 'upload',
      existing: false,
      newKeystorePath: r'C:\casa\keystores\app-upload-keystore.jks',
    );

    Future<Future<AndroidPublishRequest?>> open(WidgetTester tester, AndroidPublishDefaults d) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final result = showPublishAndroidDialog(ctx, d);
      await tester.pumpAndSettle();
      return result;
    }

    Finder field(String label) => find.widgetWithText(TextField, label);

    testWidgets('criar nova: valida e devolve o pedido', (tester) async {
      final result = await open(tester, defaults);
      expect(find.text('1.4.0'), findsOneWidget, reason: 'a versão vem do pubspec');
      expect(find.text('9'), findsOneWidget);

      await tester.tap(find.text('Publicar'));
      await tester.pump();
      expect(find.textContaining('Escreve o teu nome'), findsOneWidget);

      await tester.enterText(field('Nome (CN)'), 'Ana Silva');
      await tester.enterText(field('Palavra-passe'), 'abc123');
      await tester.enterText(field('Confirmar a palavra-passe'), 'abc124');
      await tester.tap(find.text('Publicar'));
      await tester.pump();
      expect(find.textContaining('não são iguais'), findsOneWidget);

      await tester.enterText(field('Confirmar a palavra-passe'), 'abc123');
      await tester.enterText(field('Número de compilação'), '10');
      await tester.tap(find.text('APK'));
      await tester.pump();
      await tester.tap(find.text('Publicar'));
      await tester.pumpAndSettle();
      final r = (await result)!;
      expect(r.create, isNotNull);
      expect(r.create!.name, 'Ana Silva');
      expect(r.create!.validityYears, 30);
      expect(r.create!.country, 'PT');
      expect(r.storePassword, 'abc123');
      expect(r.keyPassword, 'abc123');
      expect(r.keystorePath, defaults.keystorePath);
      expect(r.version.toString(), '1.4.0+10');
      expect(r.output, AndroidOutput.apk);
      expect(tester.takeException(), isNull);
    });

    testWidgets('usar existente: as palavras-passe nunca vêm preenchidas', (tester) async {
      final result = await open(
        tester,
        const AndroidPublishDefaults(
          version: AppVersion('2.0.0', 3),
          keystorePath: r'C:\chaves\a.jks',
          alias: 'chave',
          existing: true,
          newKeystorePath: r'C:\casa\keystores\app-upload-keystore.jks',
        ),
      );
      expect(find.text(r'C:\chaves\a.jks'), findsOneWidget);
      expect(find.text('chave'), findsOneWidget);
      final pass = tester.widget<TextField>(field('Palavra-passe da keystore'));
      expect(pass.controller!.text, isEmpty);
      expect(pass.obscureText, isTrue);

      await tester.tap(find.text('Publicar'));
      await tester.pump();
      expect(find.textContaining('Escreve a palavra-passe da keystore'), findsOneWidget);

      await tester.enterText(field('Palavra-passe da keystore'), 'segredo');
      await tester.tap(find.text('Publicar'));
      await tester.pumpAndSettle();
      final r = (await result)!;
      expect(r.create, isNull);
      expect(r.keystorePath, r'C:\chaves\a.jks');
      expect(r.alias, 'chave');
      expect(r.keyPassword, 'segredo', reason: 'vazio = a mesma');
      expect(r.output, AndroidOutput.appBundle);
    });
  });
}
