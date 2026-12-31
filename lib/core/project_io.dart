// Criar, abrir e gravar projetos DartRAD (ficheiros no disco).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'codegen.dart';
import 'flutter_tool.dart';
import 'git_local.dart' show gitTrustKey;
import 'meta.dart';
import 'model.dart';
import 'picture_path.dart';
import 'project_assets.dart';
import 'modelos.dart';
import 'route_map.dart';
import 'runtime_license.dart';
import 'modelos_en.dart';
import 'sample.dart';
import 'android_queries.dart';
import 'atomic_write.dart';
import '../l10n/marcas.dart';

class RadError implements Exception, ComMarcas {
  RadError(this.modelo, [this.valores = const []]);

  /// O texto em português com marcas {0}…; o ecrã traduz-no (trf, ou como valor de um trf).
  @override
  final String modelo;
  @override
  final List<Object?> valores;

  /// O texto em português, já preenchido.
  String get message => preencheMarcas(modelo, valores);
  @override
  String toString() => message;
}

/// Avisa sem alterar o formulário antigo, mesmo depois do primeiro recurso válido.
bool _usesProjectImages(CompModel root, LineSink? log) {
  var used = false;
  for (final c in [root, ...root.descendants]) {
    for (final key in const ['Picture', 'BackgroundPicture']) {
      final path = c.props[key];
      if (path == null || path == '') continue;
      if (usablePicture(path).isEmpty) {
        log?.call('A imagem de ${c.name}.$key não foi carregada porque o caminho é inválido.', true);
        continue;
      }
      if (path is String && path.startsWith('assets/')) used = true;
    }
  }
  return used;
}

/// Um formulário pronto a gravar: o desenho e o código do programador.
typedef FormSource = ({CompModel root, String code});

class ProjectIO {
  ProjectIO(this.tool, this.runtimeSource, {this.unitSources = const {}});

  final FlutterTool tool;
  final String runtimeSource;

  /// Código das unidades opcionais (nome da unidade → conteúdo do ficheiro). Os outros
  /// ficheiros de uma unidade (RadUnit.extra) vão pelo nome do ficheiro.
  /// Nas ferramentas de linha de comandos: ProjectIO.unitSourcesFrom(pastaDoDartRAD).
  final Map<String, String> unitSources;

  /// Lê o código das unidades opcionais de lib/runtime/ do DartRAD.
  static Map<String, String> unitSourcesFrom(String dartradDir) => {
        for (final e in radUnits.entries)
          if (File(p.join(dartradDir, 'lib', 'runtime', e.value.file)).existsSync())
            e.key: File(p.join(dartradDir, 'lib', 'runtime', e.value.file)).readAsStringSync(),
        for (final u in radUnits.values)
          for (final x in u.extra)
            if (File(p.join(dartradDir, 'lib', 'runtime', x)).existsSync())
              x: File(p.join(dartradDir, 'lib', 'runtime', x)).readAsStringSync(),
      };

  static final nameRe = RegExp(r'^[A-Za-z][A-Za-z0-9_]*$');

  /// Cria a pasta, corre `flutter create` e escreve os ficheiros do projeto.
  /// Com [template], os formulários e os ficheiros extra vêm do modelo.
  Future<(RadProject, List<FormSource>)> createProject({
    required String name,
    required String parentDir,
    required LineSink log,
    bool sample = false,
    bool gallery = false,
    ProjectTemplate? template,
    String style = 'material',
    String lang = 'pt',
  }) async {
    if (!nameRe.hasMatch(name)) {
      throw RadError(
          'Nome inválido: "{0}". Usa letras, números e _ (a começar por letra).', [name]);
    }
    final dir = p.join(parentDir, name);
    final d = Directory(dir);
    if (d.existsSync() && d.listSync().isNotEmpty) {
      throw RadError('A pasta já existe e não está vazia: {0}', [dir]);
    }
    d.createSync(recursive: true);
    final pkg = packageNameFor(name);
    log('> flutter create --platforms=windows,android,web $pkg', false);
    final code = await tool.exec([
      'create',
      '--platforms=windows,android,web',
      '--project-name',
      pkg,
      '--org',
      'com.dartrad',
      '--description',
      lang == 'en' ? 'DartRAD project $name' : 'Projeto DartRAD $name',
      '.',
    ], dir, log);
    if (code != 0) throw RadError('flutter create falhou (código {0}).', [code]);
    // Só num projeto NOVO: a cópia de segurança do Android desligada por omissão (m4-importador-1-1-50).
    await syncAndroidAllowBackup(dir, log: log);
    final t = File(p.join(dir, 'test', 'widget_test.dart'));
    if (t.existsSync()) t.deleteSync();
    // Os procedimentos de evento sobrepõem métodos abstratos da classe base;
    // sem @override para não partir quando um evento é desligado no inspetor.
    File(p.join(dir, 'analysis_options.yaml')).writeProjectText(dir, 
        'include: package:flutter_lints/flutter.yaml\n\n'
        'linter:\n'
        '  rules:\n'
        '    annotate_overrides: false\n');

    if (template != null) {
      final forms = formsNaLingua(template.build(), lang);
      final proj = RadProject(
          dir: dir,
          name: name,
          forms: template.formNames(forms),
          mainForm: template.mainForm,
          title: textoNaLingua(template.title, lang),
          style: style,
          seedColor: template.seedColor);
      for (final e in template.files.entries) {
        final f = File(p.joinAll([dir, ...e.key.split('/')]));
        f.parent.createSync(recursive: true);
        f.writeProjectText(dir, codigoNaLingua(e.value.trimLeft(), lang));
      }
      await saveProject(proj, forms);
      return (proj, forms);
    }

    final proj = RadProject(
        dir: dir, name: name, forms: ['Form1'], mainForm: 'Form1', style: style);
    final forms = <FormSource>[
      sample
          ? (root: sampleForm(lang), code: sampleCodeFor(lang))
          : gallery
              ? (root: galleryForm(lang), code: initialUserUnit('Form1'))
              : (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ];
    if (sample) proj.title = lang == 'en' ? 'Hello DartRAD' : 'Olá DartRAD';
    await saveProject(proj, forms);
    return (proj, forms);
  }

  /// A unidade das rotas do projeto (o texto do lib/rad/rotas.g.dart), ou null: sem o rotas.json, ou
  /// com problemas (que vão para [log]). Só se lê um rotas.json que é um ficheiro de verdade na pasta
  /// do projeto (não uma pasta nem uma ligação).
  String? _routesUnit(RadProject proj, LineSink? log) {
    final path = p.join(proj.dir, routesFile);
    final type = FileSystemEntity.typeSync(path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return null;
    void avisar(String e) => log?.call('Mapa de rotas ($routesFile): $e', true);
    if (type != FileSystemEntityType.file) {
      avisar('não é um ficheiro (uma pasta ou uma ligação): não se lê');
      return null;
    }
    final String text;
    try {
      text = File(path).readAsStringSync();
    } on FileSystemException catch (e) {
      avisar('não se consegue ler (${e.message})');
      return null;
    }
    final r = routesForProject(text, proj.forms.toSet());
    r.errors.forEach(avisar);
    return r.unit;
  }

  /// Grava só o .radproj (sem os formulários): por exemplo, depois de mudar o alvo do F9.
  Future<void> saveProjectFile(RadProject proj) =>
      File(proj.file).writeProjectTextAsync(proj.dir, const JsonEncoder.withIndent('  ').convert(proj.toJson()));

  /// Grava o projeto. Com o mapa de rotas (o rotas.json), grava também o lib/rad/rotas.g.dart e o
  /// main liga-o; os problemas do mapa vão para [log] (como avisos) e então fica sem rotas. Sem o
  /// rotas.json, o projeto fica como sempre.
  Future<void> saveProject(RadProject proj, List<FormSource> forms, {LineSink? log}) async {
    final dir = proj.dir;
    var usesImages = false;
    for (final f in forms) {
      if (_usesProjectImages(f.root, log)) usesImages = true;
    }
    // (a lista de ficheiros da app: tudo o que a pode recusar vê-se ANTES de se escrever o que quer que seja)
    if (proj.assets.isNotEmpty) {
      final check = checkAssetFiles(dir, proj.assets);
      if (check.problem != null || check.missing.isNotEmpty) throw RadError(kAssetListInvalidMessage);
      final pub = File(p.join(dir, 'pubspec.yaml'));
      if (pub.existsSync()) _pubspecWithAssets(pub.readAsStringSync(), proj.assets);
    }
    await Directory(p.join(dir, 'lib', 'forms')).create(recursive: true);
    await Directory(p.join(dir, 'lib', 'rad')).create(recursive: true);
    await File(proj.file).writeProjectTextAsync(dir, 
        const JsonEncoder.withIndent('  ').convert(proj.toJson()));
    await File(p.join(dir, 'lib', 'rad', 'dartrad.dart'))
        .writeProjectTextAsync(dir, runtimeSource);
    await File(p.join(dir, 'lib', 'rad', kRuntimeLicenseFile)).writeProjectTextAsync(dir, kRuntimeLicense);
    for (final f in forms) {
      final name = f.root.name;
      // (um número que não é finito não chega ao JSON nem ao código gerado: a propriedade cai, com
      // uma nota a rever, e a gravação nunca falha por isso; DECISÃO do Líder, 10/12)
      for (final path in dropNonFiniteProps(f.root)) {
        log?.call(
          'A rever: $path tinha um número que não é finito (Infinity ou NaN) e saiu do formulário',
          true,
        );
      }
      await File(proj.formFile(name)).writeProjectTextAsync(dir, encodeForm(f.root));
      await File(proj.genUnitFile(name))
          .writeProjectTextAsync(dir, generateFormBase(f.root, m3Metrics: proj.m3Metrics));
      await File(proj.userUnitFile(name)).writeProjectTextAsync(dir, f.code);
    }
    // Num projeto adotado (Flutter que já existia) o main.dart é do programador.
    if (!proj.adopted) {
      // O mapa de rotas (m7-importador-100-7): só com um rotas.json bom; pela escrita do projeto.
      final rotas = _routesUnit(proj, log);
      if (rotas != null) await File(p.join(dir, routesUnitFile)).writeProjectTextAsync(dir, rotas);
      await File(p.join(dir, 'lib', 'main.dart'))
          .writeProjectTextAsync(dir, generateMain(proj, routes: rotas != null));
    }
    final main = forms.where((f) => f.root.name == proj.mainForm);
    if (main.isNotEmpty && !proj.adopted) patchWindowsRunner(proj, main.first.root);
    if (usesImages) ensurePubspecAssets(proj);
    if (!proj.adopted) ensurePubspecFonts(proj);
    ensurePubspecProjectAssets(proj);
    // Unidades opcionais: o ficheiro em lib/rad/ e os pacotes no pubspec, só se usadas.
    final units = unitsUsedBy([for (final f in forms) ...f.root.descendants.map((c) => c.type)]);
    for (final u in units) {
      final unit = radUnits[u]!;
      final src = unitSources[u];
      if (src == null) {
        throw RadError('Falta o código da unidade "$u" (${unit.file}). Nas ferramentas de linha de comandos, '
            'cria o ProjectIO com unitSources: ProjectIO.unitSourcesFrom(<pasta do DartRAD>).');
      }
      final extra = <String, String>{};
      for (final x in unit.extra) {
        final s = unitSources[x];
        if (s == null) throw RadError('Falta o código do ficheiro {0} da unidade "{1}".', [x, u]);
        extra[x] = s;
      }
      await File(p.join(dir, 'lib', 'rad', unit.file)).writeProjectTextAsync(dir, src);
      for (final e in extra.entries) {
        await File(p.join(dir, 'lib', 'rad', e.key)).writeProjectTextAsync(dir, e.value);
      }
      ensurePubspecPackages(proj, unit.packages);
    }
    // As <queries> do Android das unidades usadas (o bloco sai quando já não há nenhuma); só lê as constantes
    // de radUnits, e uma falha aqui não faz falhar a gravação (vai para o log).
    await syncAndroidQueries(dir, [for (final u in units) ...radUnits[u]!.androidQueries], log: log);
  }

  /// Acrescenta pacotes às dependências do pubspec.yaml (os que já lá estão, com
  /// qualquer versão, ficam como estão).
  void ensurePubspecPackages(RadProject proj, Map<String, String> packages) {
    final f = File(p.join(proj.dir, 'pubspec.yaml'));
    if (!f.existsSync() || packages.isEmpty) return;
    var t = f.readAsStringSync().replaceAll('\r\n', '\n');
    final deps = RegExp(r'^dependencies:\s*$', multiLine: true).firstMatch(t);
    if (deps == null) return;
    final add = StringBuffer();
    for (final e in packages.entries) {
      if (RegExp('^  ${RegExp.escape(e.key)}:', multiLine: true).hasMatch(t)) continue;
      add.write('\n  ${e.key}: ${e.value}  # unidade opcional do DartRAD');
    }
    if (add.isEmpty) return;
    t = t.replaceRange(deps.end, deps.end, add.toString());
    f.writeProjectText(proj.dir, t);
  }

  /// Abre um projeto Flutter que não foi feito no DartRAD (pasta com pubspec.yaml).
  /// Se já tiver um .radproj, abre-o; senão cria um em modo adotado, com um
  /// formulário Form1, SEM tocar no lib/main.dart nem no resto do código.
  Future<(RadProject, List<FormSource>)> adoptProject(String dir) async {
    final pubspec = File(p.join(dir, 'pubspec.yaml'));
    if (!pubspec.existsSync()) throw RadError('Não é um projeto Flutter (falta o pubspec.yaml): {0}', [dir]);
    final existing = Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.radproj')).toList();
    if (existing.isNotEmpty) return openProject(existing.first.path);
    final pkg = RegExp(r'^name:\s*([A-Za-z0-9_]+)', multiLine: true).firstMatch(pubspec.readAsStringSync())?[1] ?? p.basename(dir);
    // minha_app → MinhaApp (nome do .radproj; um identificador válido)
    var name = pkg.split('_').where((s) => s.isNotEmpty).map(upperFirst).join();
    if (!nameRe.hasMatch(name)) name = 'Projeto$name';
    final proj = RadProject(dir: dir, name: name, forms: ['Form1'], mainForm: 'Form1', adopted: true);
    final forms = <FormSource>[(root: newFormModel('Form1'), code: initialUserUnit('Form1'))];
    await saveProject(proj, forms);
    return (proj, forms);
  }

  Future<(RadProject, List<FormSource>)> openProject(String radprojPath, {LineSink? log}) async {
    final f = File(radprojPath);
    if (!f.existsSync()) throw RadError('Projeto não encontrado: {0}', [radprojPath]);
    final RadProject proj;
    try {
      final j = jsonDecode(await f.readAsString()) as Map<String, Object?>;
      proj = RadProject.fromJson(p.dirname(radprojPath), j);
    } on FormatException catch (e) {
      throw RadError('Projeto inválido ({0}): {1}', [radprojPath, e is ComMarcas ? e : e.message]);
    }
    // (um ficheiro da lista que foi apagado à mão não impede de abrir: sai da lista, com aviso fixo)
    if (proj.assets.isNotEmpty) {
      final there = assetsStillThere(proj.dir, proj.assets);
      proj.assets = there.kept;
      proj.assetsDropped = there.dropped;
    }
    final forms = <FormSource>[];
    for (final name in proj.forms) {
      final ff = File(proj.formFile(name));
      final CompModel root;
      try {
        root = ff.existsSync() ? decodeForm(await ff.readAsString()) : newFormModel(name);
      } on FormatException catch (e) {
        // Um nome de componente ou de formulário que não é um identificador, ou um JSON partido.
        throw RadError('Formulário inválido ({0}): {1}', [ff.path, e is ComMarcas ? e : e.message]);
      }
      // O nome da raiz decide onde o formulário é gravado: nunca fora de lib/forms.
      if (!isSafeFormName(root.name)) {
        throw RadError('Formulário inválido ({0}): o nome "{1}" não é um identificador.', [ff.path, root.name]);
      }
      _usesProjectImages(root, log);
      final uf = File(proj.userUnitFile(name));
      final code =
          uf.existsSync() ? await uf.readAsString() : initialUserUnit(name);
      forms.add((root: root, code: code));
    }
    return (proj, forms);
  }

  /// Copia uma imagem para assets/images e devolve o caminho a usar.
  String importImage(RadProject proj, String src) {
    final destDir = Directory(p.join(proj.dir, 'assets', 'images'))
      ..createSync(recursive: true);
    final base = p.basenameWithoutExtension(src)
        .replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    final ext = p.extension(src).toLowerCase();
    final bytes = File(src).readAsBytesSync();
    bool same(String path) {
      final f = File(path);
      if (p.equals(path, src)) return true;
      if (!f.existsSync() || f.lengthSync() != bytes.length) return false;
      final other = f.readAsBytesSync();
      for (var i = 0; i < bytes.length; i++) {
        if (other[i] != bytes[i]) return false;
      }
      return true;
    }

    // Se a mesma imagem (mesmo conteúdo) já foi importada, reaproveita-se.
    for (final f in destDir.listSync().whereType<File>()) {
      if (same(f.path)) {
        ensurePubspecAssets(proj);
        return 'assets/images/${p.basename(f.path)}';
      }
    }
    var name = '$base$ext';
    var n = 1;
    while (File(p.join(destDir.path, name)).existsSync()) {
      name = '${base}_${n++}$ext';
    }
    final dest = p.join(destDir.path, name);
    if (!p.equals(dest, src)) File(src).copySync(dest);
    ensurePubspecAssets(proj);
    return 'assets/images/$name';
  }

  void ensurePubspecAssets(RadProject proj) {
    final f = File(p.join(proj.dir, 'pubspec.yaml'));
    if (!f.existsSync()) return;
    final t = pubspecWithImages(f.readAsStringSync());
    if (t == null) return;
    Directory(p.join(proj.dir, 'assets', 'images')).createSync(recursive: true);
    f.writeProjectText(proj.dir, t);
  }

  static String _pubspecWithAssets(String text, List<String> assets) {
    try {
      return pubspecWithProjectAssets(text, assets);
    } on AssetListInvalid {
      throw RadError(kAssetListInvalidMessage);
    }
  }

  /// Refaz no pubspec.yaml a secção marcada dos ficheiros da app (a lista do .radproj); sem lista e sem secção
  /// anterior o pubspec fica igual byte a byte.
  void ensurePubspecProjectAssets(RadProject proj) {
    final f = File(p.join(proj.dir, 'pubspec.yaml'));
    if (!f.existsSync()) return;
    final text = f.readAsStringSync();
    final out = _pubspecWithAssets(text, proj.assets);
    if (out != text) f.writeProjectText(proj.dir, out);
  }

  /// As fontes de assets/fonts, por família: 'Geist-Variable.ttf' → Geist,
  /// 'Roboto-Bold.ttf' → Roboto (peso 700). Ficheiros .ttf e .otf.
  static Map<String, List<({String file, int? weight, bool italic})>> projectFonts(String dir) {
    final d = Directory(p.join(dir, 'assets', 'fonts'));
    final out = <String, List<({String file, int? weight, bool italic})>>{};
    if (!d.existsSync()) return out;
    const weights = {
      'thin': 100, 'extralight': 200, 'light': 300, 'regular': 400, 'medium': 500,
      'semibold': 600, 'bold': 700, 'extrabold': 800, 'black': 900,
    };
    final files = d.listSync().whereType<File>().where((f) {
      final e = p.extension(f.path).toLowerCase();
      return e == '.ttf' || e == '.otf';
    }).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in files) {
      final base = p.basenameWithoutExtension(f.path);
      final i = base.indexOf(RegExp(r'[-_]'));
      final family = i > 0 ? base.substring(0, i) : base;
      final style = (i > 0 ? base.substring(i + 1) : '').toLowerCase().replaceAll(RegExp(r'[-_ ]'), '');
      final italic = style.contains('italic');
      final w = weights[style.replaceAll('italic', '')];
      out.putIfAbsent(family, () => []).add(
          (file: 'assets/fonts/${p.basename(f.path)}', weight: w == 400 ? null : w, italic: italic));
    }
    return out;
  }

  /// Regista as fontes de assets/fonts no pubspec.yaml (numa secção marcada,
  /// refeita a cada gravação; o resto do pubspec não é tocado).
  void ensurePubspecFonts(RadProject proj) {
    final f = File(p.join(proj.dir, 'pubspec.yaml'));
    if (!f.existsSync()) return;
    final fonts = projectFonts(proj.dir);
    var t = f.readAsStringSync().replaceAll('\r\n', '\n');
    const begin = '  # --- DartRAD: fontes (gerado a partir de assets/fonts; não editar) ---';
    const end = '  # --- fim das fontes ---';
    final block = RegExp('${RegExp.escape(begin)}\n[\\s\\S]*?${RegExp.escape(end)}\n?');
    t = t.replaceAll(block, '');
    // Se o pubspec já tem uma secção fonts: escrita à mão, não se acrescenta outra.
    final manual = RegExp(r'^\s+fonts:\s*$', multiLine: true).hasMatch(t);
    if (fonts.isEmpty || manual) {
      f.writeProjectText(proj.dir, t);
      return;
    }
    final b = StringBuffer()
      ..writeln(begin)
      ..writeln('  fonts:');
    for (final e in fonts.entries) {
      b
        ..writeln('    - family: ${e.key}')
        ..writeln('      fonts:');
      for (final v in e.value) {
        b.writeln('        - asset: ${v.file}');
        if (v.weight != null) b.writeln('          weight: ${v.weight}');
        if (v.italic) b.writeln('          style: italic');
      }
    }
    b.writeln(end);
    final re = RegExp(r'^flutter:\s*$', multiLine: true);
    final m = re.firstMatch(t);
    if (m != null) {
      t = t.replaceRange(m.end, m.end, '\n${b.toString().trimRight()}');
    } else {
      t = '${t.trimRight()}\n\nflutter:\n$b';
    }
    f.writeProjectText(proj.dir, t);
  }

  /// Ajusta o tamanho e o título da janela Windows ao formulário principal.
  void patchWindowsRunner(RadProject proj, CompModel mainForm) {
    final f = File(p.join(proj.dir, 'windows', 'runner', 'main.cpp'));
    if (!f.existsSync()) return;
    var t = f.readAsStringSync();
    final titleBar = mainForm.prop('TitleBar') != false;
    final w = mainForm.numProp('Width').round() + 16;
    final hasMenu = mainForm.children.any((c) => c.type == 'TMainMenu');
    final h = mainForm.numProp('Height').round() + 39 + (titleBar ? 44 : 0) + (hasMenu ? 32 : 0);
    t = t.replaceAll(RegExp(r'Win32Window::Size size\(\d+,\s*\d+\);'),
        'Win32Window::Size size($w, $h);');
    final caption = (mainForm.prop('Caption') as String? ?? '').trim();
    final title = caption.isEmpty ? proj.title : caption;
    t = t.replaceAllMapped(RegExp(r'window\.Create\(L"[^"]*"'),
        (_) => 'window.Create(L"${_cppEscape(title)}"');
    f.writeProjectText(proj.dir, t);
  }

  static String _cppEscape(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r == 0x22) {
        b.write(r'\"');
      } else if (r == 0x5C) {
        b.write(r'\\');
      } else if (r < 0x20) {
        b.write(' ');
      } else if (r < 0x80) {
        b.writeCharCode(r);
      } else if (r <= 0xFFFF) {
        b.write('\\u${r.toRadixString(16).padLeft(4, '0')}');
      } else {
        b.write('\\U${r.toRadixString(16).padLeft(8, '0')}');
      }
    }
    return b.toString();
  }
}

// -----------------------------------------------------------------------------
// Definições do IDE (%APPDATA%\DartRAD\settings.json)
// -----------------------------------------------------------------------------

/// A pasta das definições do IDE (%APPDATA%\DartRAD): o settings.json, o assistente.json e o
/// atualizacoes.json. Um guião (--dartrad-drive) usa outra, para não mexer nas do utilizador.
String dartradDataDir() =>
    _dataDirOverride ?? p.join(Platform.environment['APPDATA'] ?? Directory.systemTemp.path, 'DartRAD');

String? _dataDirOverride;

/// Muda a pasta das definições (null volta à do utilizador).
void useDartradDataDir(String? dir) => _dataDirOverride = dir;

/// No modo guião ([drive], o --dartrad-drive) e fora de release, aceita a pasta de definições própria
/// da variável DARTRAD_SETTINGS_DIR (o guiao_ide.dart passa-a). Noutro caso não faz nada. Devolve se
/// mudou.
bool applyDriveSettingsDir({required String? drive, required Map<String, String> env}) {
  const release = bool.fromEnvironment('dart.vm.product');
  final dir = env['DARTRAD_SETTINGS_DIR'];
  if (release || drive == null || dir == null || dir.isEmpty) return false;
  Directory(dir).createSync(recursive: true);
  useDartradDataDir(dir);
  return true;
}

/// Na build portátil ([portatil], o kBuildPortatil), usa para as definições a pasta da variável
/// DARTRAD_PORTATIL_DADOS, que o arrancador (installer/portatil/Arrancador.cs) põe ao lado do seu .exe. Sem a
/// variável, com um caminho relativo ou se a pasta não se pode criar, fica a do utilizador. Devolve se mudou.
bool applyPortatilSettingsDir({required bool portatil, required Map<String, String> env}) {
  final dir = env['DARTRAD_PORTATIL_DADOS'];
  if (!portatil || dir == null || !p.isAbsolute(dir)) return false;
  try {
    Directory(dir).createSync(recursive: true);
  } on FileSystemException {
    return false;
  }
  useDartradDataDir(dir);
  return true;
}

/// Junta as definições desta instância ([mine]) com as do disco ([disk]), gravadas por outra instância do IDE
/// depois de esta as ler ([seen], o que ela leu ou gravou da última vez):
/// - a confiança (gitTrusted) é a união: só cresce;
/// - os recentes: os desta primeiro, depois os do disco que esta não tem nem tirou ([removedRecent]), até 8;
/// - a linha dos apoios, já mostrada numa, fica mostrada;
/// - cada outra opção (e cada tamanho do layout): a desta, se esta a mudou desde que leu; senão, a do disco,
///   incluindo a ausência (uma opção apagada noutra instância não volta).
Map<String, Object?> mergeSettingsJson(
  Map<String, Object?> mine,
  Map<String, Object?> disk,
  Map<String, Object?> seen, {
  List<String> removedRecent = const [],
}) {
  final out = <String, Object?>{};
  for (final k in {...mine.keys, ...disk.keys}) {
    switch (k) {
      case 'recent':
        final own = [for (final r in mine['recent'] as List? ?? const []) '$r'];
        bool has(List<String> l, String r) => l.any((x) => p.equals(x, r));
        out[k] = [
          ...own,
          for (final r in (disk['recent'] as List? ?? const []).whereType<String>())
            if (!has(own, r) && !has(removedRecent, r)) r,
        ].take(8).toList();
      case 'gitTrusted':
        out[k] = {
          ...(mine[k] as List? ?? const []).whereType<String>(),
          ...(disk[k] as List? ?? const []).whereType<String>(),
        }.toList()..sort();
      case 'supportNoticeShown':
        if (mine[k] == true || disk[k] == true) out[k] = true;
      case 'layout':
        final m = (mine[k] as Map?) ?? const {}, d = (disk[k] as Map?) ?? const {}, s = (seen[k] as Map?) ?? const {};
        out[k] = {
          for (final key in {...m.keys, ...d.keys, ...s.keys})
            if (_follow(m, d, s, key) case final v when !identical(v, _absent)) '$key': v,
        };
      default:
        if (_follow(mine, disk, seen, k) case final v when !identical(v, _absent)) out[k] = v;
    }
  }
  return out;
}

/// Uma chave que não está no mapa.
const Object _absent = Object();

/// O valor de [key] a gravar: o desta instância ([mine]) se ela o mudou desde que leu ([seen]); senão, o do
/// disco ([disk]), incluindo a ausência (uma opção que a outra instância apagou não volta). Uma chave que
/// nenhuma das duas tem fica [_absent].
Object? _follow(Map<Object?, Object?> mine, Map<Object?, Object?> disk, Map<Object?, Object?> seen, Object key) {
  Object? at(Map<Object?, Object?> m) => m.containsKey(key) ? m[key] : _absent;
  final m = at(mine), s = at(seen);
  final unchanged = identical(m, _absent) || identical(s, _absent)
      ? identical(m, s)
      : m is num && s is num
          ? m == s // 300 lido do disco é 300.0 no layout
          : jsonEncode(m) == jsonEncode(s);
  return unchanged ? at(disk) : m;
}

class StudioSettings {
  StudioSettings({this.persist = false});

  /// Só as definições lidas do disco (load) se gravam. Uma instância criada
  /// à mão (testes) ou com persist desligado (modo de captura) não toca no
  /// ficheiro do utilizador.
  bool persist;

  String? flutterPath;
  String? lastDir;
  final List<String> recent = [];

  /// Tema do IDE: 'light', 'dark' ou 'system' (seguir o Windows).
  String theme = 'light';

  /// Língua do IDE: 'system' (a do Windows), 'pt' ou 'en'.
  String language = 'system';

  /// Estilo do IDE: 'classic' (a arrumação do Delphi) ou 'modern'. Quem já tinha definições de uma
  /// versão anterior fica no Clássico.
  String ideStyle = 'classic';

  /// Não havia settings.json ao arrancar: é uma instalação nova (mostra-se a escolha do estilo).
  bool firstRun = false;

  /// Tamanhos dos painéis (leftW, structureH, messagesH, assistantW).
  final Map<String, double> layout = {};
  /// O painel do Assistente: fechado numa instalação nova (no estilo Moderno ocupa o lugar do inspetor;
  /// +15, ponto 4).
  bool showAssistant = false;

  /// Se a linha dos apoios (depois da primeira compilação bem-sucedida) já apareceu nesta instalação.
  bool supportNoticeShown = false;

  /// Code Insight (o servidor de linguagem do Dart): null = o utilizador nunca escolheu (ligado,
  /// ou desligado com menos de 8 GB de RAM).
  bool? codeInsight;

  /// Procurar atualizações sozinho ao abrir o IDE (no máximo uma vez por dia). Ligado por omissão; sem a
  /// chave no ficheiro, fica ligado.
  bool atualizacoesAutomaticas = true;

  /// «Copiar sem nomes»: ao copiar as Mensagens, o texto sai sem caminhos absolutos nem a conta (m5-ide-1-3-74).
  /// Ligado por omissão; sem a chave no ficheiro, fica ligado.
  bool copiarSemNomes = true;

  /// Os projetos de confiança para o Git do IDE (por [gitTrustKey]): só nesses o IDE corre o git.
  /// Os que o IDE cria entram sozinhos; os de fora, pelo botão "Confio neste projeto". Fica aqui, nas
  /// definições do utilizador, e nunca dentro do projeto (um projeto não se declara de confiança).
  final Set<String> gitTrusted = {};

  static File get file => File(p.join(dartradDataDir(), 'settings.json'));

  /// [from]: outro ficheiro (para os testes).
  static StudioSettings load({File? from}) {
    final s = StudioSettings(persist: true);
    try {
      final f = from ?? file;
      Map<String, Object?> j = {};
      s.firstRun = !f.existsSync();
      if (f.existsSync()) {
        j = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
        s._seen = Map.of(j);
        s.flutterPath = j['flutterPath'] as String?;
        s.lastDir = j['lastDir'] as String?;
        s.recent.addAll(List<String>.from(j['recent'] as List? ?? const []));
        final l = j['layout'];
        if (l is Map) {
          for (final e in l.entries) {
            if (e.value is num) s.layout['${e.key}'] = (e.value as num).toDouble();
          }
        }
        s.showAssistant = j['showAssistant'] as bool? ?? false;
        s.supportNoticeShown = j['supportNoticeShown'] as bool? ?? false;
        s.codeInsight = j['codeInsight'] as bool?;
        s.atualizacoesAutomaticas = j['atualizacoesAutomaticas'] as bool? ?? true;
        s.copiarSemNomes = j['copiarSemNomes'] as bool? ?? true;
        for (final d in j['gitTrusted'] as List? ?? const []) {
          if (d is String && d.isNotEmpty) s.gitTrusted.add(gitTrustKey(d));
        }
        s.language = j['language'] as String? ?? 'system';
        s.ideStyle = j['ideStyle'] == 'modern' ? 'modern' : 'classic';
      }
      final t = j['theme'] as String?;
      if (t == 'light' || t == 'dark' || t == 'system') {
        s.theme = t!;
      } else {
        // Versões anteriores guardavam o tema em ui.json.
        final old = File(p.join(f.parent.path, 'ui.json'));
        if (old.existsSync()) {
          final o = jsonDecode(old.readAsStringSync()) as Map<String, Object?>;
          if (o['theme'] == 'dark') s.theme = 'dark';
        }
      }
    } catch (_) {}
    return s;
  }

  /// O que esta instância leu do disco (ou gravou da última vez): para saber o que ela própria mudou.
  Map<String, Object?> _seen = {};

  /// Os recentes que esta instância tirou (não voltam pelos de outra instância).
  final List<String> _removedRecent = [];

  void save() {
    _pending?.cancel();
    _pending = null;
    if (!persist) return;
    try {
      final f = file;
      f.parent.createSync(recursive: true);
      final mine = <String, Object?>{
        'flutterPath': flutterPath,
        'lastDir': lastDir,
        'recent': recent,
        'theme': theme,
        'language': language,
        'ideStyle': ideStyle,
        'layout': layout,
        'showAssistant': showAssistant,
        if (supportNoticeShown) 'supportNoticeShown': true,
        'codeInsight': ?codeInsight,
        'atualizacoesAutomaticas': atualizacoesAutomaticas,
        if (!copiarSemNomes) 'copiarSemNomes': false,
        if (gitTrusted.isNotEmpty) 'gitTrusted': gitTrusted.toList()..sort(),
      };
      // Outra instância do IDE pode ter gravado entretanto (o ficheiro é partilhado): junta-se em vez de
      // se pisar. Sem isto, a última a gravar apagava a confiança, os recentes e as opções da outra.
      Map<String, Object?> disk = const {};
      if (f.existsSync()) {
        try {
          final j = jsonDecode(f.readAsStringSync());
          if (j is Map<String, Object?>) disk = j;
        } on FormatException {
          // um ficheiro estragado: fica o desta instância
        }
      }
      final out = mergeSettingsJson(mine, disk, _seen, removedRecent: _removedRecent);
      f.writeTextAtomicSync(const JsonEncoder.withIndent('  ').convert(out));
      _seen = out;
    } catch (_) {}
  }

  Timer? _pending;

  /// Grava daqui a pouco (para não escrever a cada pixel ao arrastar).
  void saveSoon() {
    _pending?.cancel();
    _pending = Timer(const Duration(milliseconds: 600), save);
  }

  double size(String key, double def) => layout[key] ?? def;

  void addRecent(String path) {
    recent.removeWhere((r) => p.equals(r, path));
    recent.insert(0, path);
    if (recent.length > 8) recent.removeRange(8, recent.length);
    save();
  }

  /// Tira [path] da lista dos recentes (um projeto que já não existe).
  void removeRecent(String path) {
    recent.removeWhere((r) => p.equals(r, path));
    _removedRecent.add(path);
    save();
  }

  /// Se o projeto recente [path] ainda está no disco.
  static bool recentExists(String path) {
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  static String defaultProjectsDir() => p.join(
      Platform.environment['USERPROFILE'] ?? Directory.current.path,
      'Documents',
      'DartRAD Projetos');
}

/// O pubspec [text] com `assets/images/` nos assets do flutter, ou null se já lá estiver (ou se a
/// chave assets tiver uma forma que não se sabe mexer). Junta-se à lista `assets:` que o projeto
/// já tenha, em bloco ou em `[ ]`; só se cria a chave quando falta (antes criava-se sempre uma,
/// e com a do projeto o YAML ficava com "Duplicate mapping key": o pub get do thunder falhava).
/// Os fins de linha ficam os do ficheiro.
String? pubspecWithImages(String text) {
  const entry = 'assets/images/';
  if (RegExp(r'''(^\s*-\s*|[\[,]\s*)['"]?assets/images/['"]?\s*(,|\]|$)''', multiLine: true).hasMatch(text)) {
    return null;
  }
  final crlf = text.contains('\r\n');
  final lines = text.replaceAll('\r\n', '\n').split('\n');
  String done() {
    final t = lines.join('\n');
    return crlf ? t.replaceAll('\n', '\r\n') : t;
  }

  int indent(String l) => l.length - l.trimLeft().length;
  bool meaningful(String l) => l.trim().isNotEmpty && !l.trimLeft().startsWith('#');
  // (um `flutter: {…}` numa linha não se sabe mexer: um segundo flutter: duplicava a chave)
  if (lines.any((l) => RegExp(r'^flutter:\s*[^\s#]').hasMatch(l))) return null;
  final f = lines.indexWhere((l) => RegExp(r'^flutter:\s*(#.*)?$').hasMatch(l));
  if (f < 0) {
    while (lines.isNotEmpty && lines.last.trim().isEmpty) {
      lines.removeLast();
    }
    lines.addAll(['', 'flutter:', '  assets:', '    - $entry', '']);
    return done();
  }
  // a secção do flutter vai até à próxima chave de topo; os filhos têm a indentação do primeiro
  var end = lines.length;
  for (var i = f + 1; i < lines.length; i++) {
    if (meaningful(lines[i]) && indent(lines[i]) == 0) {
      end = i;
      break;
    }
  }
  int? child;
  for (var i = f + 1; i < end; i++) {
    if (meaningful(lines[i])) {
      child = indent(lines[i]);
      break;
    }
  }
  final ind = ' ' * (child ?? 2);
  for (var i = f + 1; i < end; i++) {
    final m = RegExp(r'^(\s+)assets:\s*(.*)$').firstMatch(lines[i]);
    if (m == null || m[1]!.length != (child ?? -1)) continue;
    final rest = m[2]!.trim();
    if (rest.startsWith('[')) {
      final inner = rest.substring(1).trimLeft();
      lines[i] = '${m[1]}assets: [$entry${inner.startsWith(']') ? '' : ', '}$inner';
      return done();
    }
    if (rest.isNotEmpty && !rest.startsWith('#')) return null;
    // (o primeiro item da lista dá a indentação dos itens)
    var item = '${m[1]}  ';
    for (var j = i + 1; j < end; j++) {
      if (!meaningful(lines[j])) continue;
      if (lines[j].trimLeft().startsWith('-') && indent(lines[j]) >= m[1]!.length) item = ' ' * indent(lines[j]);
      break;
    }
    lines.insert(i + 1, '$item- $entry');
    return done();
  }
  lines.insertAll(f + 1, ['${ind}assets:', '$ind  - $entry']);
  return done();
}
