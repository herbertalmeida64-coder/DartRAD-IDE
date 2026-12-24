// Os ficheiros do projeto no controlador: abrir qualquer ficheiro de texto num separador, gravar
// (com o fim de linha que tinha), o que o IDE gera só para leitura, as unidades dos formulários a
// abrir o formulário, o ficheiro mudado fora do IDE, "Obter pacotes" depois do pubspec.yaml, e as
// operações da árvore (novo ficheiro Dart, nova pasta, renomear, eliminar para a Reciclagem).
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/project_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('o que abre, o que é gerado e as unidades dos formulários', () {
    expect(isTextFile('pubspec.yaml'), isTrue);
    expect(isTextFile('android/app/build.gradle.kts'), isTrue);
    expect(isTextFile('assets/logo.png'), isFalse);
    expect(generatedReason('lib/forms/form1.g.dart'), 'gerado');
    expect(generatedReason('lib/rad/dartrad.dart'), 'runtime');
    expect(generatedReason('lib/app/cliente.dart'), isNull);
    expect(formUnitOf('lib/forms/form1.dart'), 'form1');
    expect(formUnitOf('lib/forms/form1.rform'), 'form1');
    expect(formUnitOf('lib/forms/form1.g.dart'), isNull);
    expect(dartFileName('ClienteApi'), 'cliente_api.dart');
    expect(dartFileName('cliente.dart'), 'cliente.dart');
  });

  group('no controlador', () {
    late Directory dir;
    late StudioController ctl;
    String path(String rel) => p.join(dir.path, rel);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dartrad_ficheiros');
      File(path('pubspec.yaml')).writeAsStringSync('name: app\r\ndependencies:\r\n  flutter:\r\n');
      File(path('lib/app/cliente.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('class Cliente {}\n');
      File(path('lib/forms/form1.g.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('// gerado\n');
      // A unidade opcional "window" (do TWindowTitle) junta o pacote ffi ao pubspec ao gravar.
      ctl = StudioController(
        settings: StudioSettings(),
        runtimeSource: '// runtime',
        unitSources: {'window': '// window', 'dartrad_window_win.dart': '// window win'},
      );
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      ctl.recycle = (pth) async {
        FileSystemEntity.isDirectorySync(pth) ? Directory(pth).deleteSync(recursive: true) : File(pth).deleteSync();
        return null;
      };
    });
    tearDown(() async {
      await ctl.closeProject();
      dir.deleteSync(recursive: true);
    });

    test('abre num separador, grava com o fim de linha que tinha e oferece "Obter pacotes"', () async {
      expect(ctl.openFile(path('pubspec.yaml')), isTrue);
      final f = ctl.activeFile!;
      expect(f.name, 'pubspec.yaml');
      expect(f.readOnly, isFalse);
      f.code.text = '${f.code.text}  http: any\n';
      expect(ctl.anyDirty, isTrue);
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(f.dirty, isFalse);
      expect(File(path('pubspec.yaml')).readAsStringSync(), contains('  http: any\r\n'));
      expect(ctl.messages.last.linkText, 'Obter pacotes');
      // Abrir outra vez não duplica o separador.
      ctl.openFile(path('pubspec.yaml'));
      expect(ctl.files, hasLength(1));
      // Um formulário volta a ser o que está no editor.
      ctl.activate(ctl.docs.first);
      expect(ctl.activeFile, isNull);
    });

    test('a unidade de um formulário abre o formulário (no Código); o gerado só para leitura', () {
      File(path('lib/forms/form1.dart')).writeAsStringSync('// unidade\n');
      ctl.openFile(path('lib/forms/form1.dart'));
      expect(ctl.files, isEmpty);
      expect(ctl.view, EditorView.code);
      ctl.openFile(path('lib/forms/form1.g.dart'));
      final g = ctl.activeFile!;
      expect(g.readOnly, isTrue);
      expect(g.note, 'gerado');
      g.code.text = 'mudado';
      expect(ctl.saveFile(g), isTrue);
      expect(File(path('lib/forms/form1.g.dart')).readAsStringSync(), '// gerado\n');
    });

    test('um ficheiro grande de mais abre só para leitura; um que não é texto não abre', () {
      File(path('lib/grande.json')).writeAsStringSync('x' * (maxEditableBytes + 10));
      ctl.openFile(path('lib/grande.json'));
      expect(ctl.activeFile!.note, 'grande');
      File(path('logo.png')).writeAsBytesSync([137, 80, 78, 71]);
      expect(ctl.openFile(path('logo.png')), isFalse);
    });

    test('mudou fora do IDE: sem alterações volta a ler-se; com alterações pergunta-se', () {
      ctl.openFile(path('lib/app/cliente.dart'));
      final f = ctl.activeFile!;
      f.diskTime = f.diskTime!.subtract(const Duration(seconds: 5));
      File(path('lib/app/cliente.dart')).writeAsStringSync('class Cliente { int? id; }\n');
      ctl.checkFilesOnDisk();
      expect(f.code.text, contains('int? id'));
      expect(f.changedOnDisk, isFalse);

      f.code.text = 'class Cliente { String? nome; }\n';
      f.diskTime = f.diskTime!.subtract(const Duration(seconds: 5));
      ctl.checkFilesOnDisk();
      expect(f.changedOnDisk, isTrue);
      expect(f.code.text, contains('nome'), reason: 'as alterações daqui não se perdem sem perguntar');
      ctl.loadFromDisk(f);
      expect(f.code.text, contains('int? id'));
      expect(f.changedOnDisk, isFalse);
    });

    test('procurar no projeto: os resultados nas Mensagens abrem o ficheiro nessa linha', () {
      File(path('lib/app/pedido.dart')).writeAsStringSync('// pedido\nclass Pedido {\n  Cliente? cliente;\n}\n');
      File(path('build/gerado.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('class Cliente {}\n');
      expect(ctl.searchProject('cliente'), 2); // uma linha em cliente.dart e uma em pedido.dart; o build não conta
      final hit = ctl.messages.firstWhere((m) => m.text.startsWith('lib/app/pedido.dart:3'));
      hit.action!();
      final f = ctl.activeFile!;
      expect(f.name, 'pedido.dart');
      expect(f.code.selection.baseOffset, '// pedido\nclass Pedido {\n'.length);
    });

    test('procurar no projeto: um ficheiro que não está em UTF-8 não pára a pesquisa', () {
      // "a_" para vir antes dos outros: se a pesquisa parasse nele, os de depois perdiam-se.
      File(path('lib/app/a_latin.txt')).writeAsBytesSync([...'cliente em latin1: '.codeUnits, 0xE7, 0xE3, 0x0A]);
      expect(() => ctl.searchProject('cliente'), returnsNormally);
      expect(ctl.searchProject('cliente'), 2); // o latin1 e o cliente.dart
      expect(ctl.messages.any((m) => m.text.startsWith('lib/app/cliente.dart:1')), isTrue);
    });

    test('renomear com alterações por gravar no separador: não renomeia nem perde as alterações', () {
      ctl.openFile(path('lib/app/cliente.dart'));
      final f = ctl.activeFile!;
      f.code.text = 'class Cliente { int? id; }\n';
      expect(ctl.renamePath(path('lib/app/cliente.dart'), 'outro.dart'), isNull);
      expect(File(path('lib/app/cliente.dart')).existsSync(), isTrue);
      expect(File(path('lib/app/outro.dart')).existsSync(), isFalse);
      expect(ctl.files, [f], reason: 'o separador continua aberto');
      expect(f.code.text, contains('int? id'), reason: 'as alterações não se perdem');
      // Numa pasta com um separador por gravar lá dentro, também não.
      expect(ctl.renamePath(path('lib/app'), 'modelo'), isNull);
      expect(Directory(path('lib/app')).existsSync(), isTrue);
    });

    test('gravar tudo com o pubspec.yaml aberto e mudado: fica o que se escreveu e o que o projeto juntou', () async {
      // O TWindowTitle faz o saveProject juntar o pacote ffi ao pubspec; um TImage com uma imagem dos
      // assets, "- assets/images/".
      final form = ctl.docs.first.root;
      final img = CompModel(type: 'TImage', name: 'Image1')..props['Picture'] = 'assets/images/logo.png';
      final title = CompModel(type: 'TWindowTitle', name: 'WindowTitle1');
      form.children.addAll([img, title]);
      img.parent = form;
      title.parent = form;
      ctl.openFile(path('pubspec.yaml'));
      final f = ctl.activeFile!;
      f.code.text = '${f.code.text}  http: any\n';
      expect(await ctl.saveAll(quiet: true), isTrue);
      final disk = File(path('pubspec.yaml')).readAsStringSync();
      expect(disk, contains('http: any\r\n'), reason: 'o que se escreveu no separador, com o fim de linha que tinha');
      expect(disk, contains('ffi:'), reason: 'o pacote que o IDE acrescentou continua no ficheiro');
      expect(disk, contains('- assets/images/'), reason: 'o que o projeto juntou não é gravado por cima');
      expect(f.code.text, contains('ffi:'), reason: 'e vê-se no separador');
      expect(f.dirty, isFalse);
      expect(f.code.text, contains('- assets/images/'), reason: 'o separador mostra o que está no disco');
    });

    test('gravar tudo com o pubspec.yaml aberto e sem alterações: não fica como "mudou fora do IDE"', () async {
      // Em LF: o saveProject reescreve-o com o mesmo texto, e a data nova não pode parecer uma mudança.
      File(path('pubspec.yaml')).writeAsStringSync('name: app\ndependencies:\n  flutter:\n');
      ctl.openFile(path('pubspec.yaml'));
      final f = ctl.activeFile!;
      f.diskTime = f.diskTime!.subtract(const Duration(seconds: 5));
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(f.modifiedOnDisk, isFalse);
      f.code.text = '${f.code.text}  http: any\n';
      ctl.checkFilesOnDisk();
      expect(f.changedOnDisk, isFalse, reason: 'sem pergunta "mudou fora do IDE"');
    });

    /// Um TWindowTitle no formulário: ao gravar o projeto, o pacote ffi vai para o pubspec.
    void addWindowTitle() {
      final form = ctl.docs.first;
      final title = CompModel(type: 'TWindowTitle', name: 'WindowTitle1');
      form.root.children.add(title);
      title.parent = form.root;
      form.formDirty = true;
    }

    test('gravar tudo com o pubspec.yaml por resolver ("mudou fora do IDE"): o projeto não grava por cima', () async {
      addWindowTitle();
      ctl.openFile(path('pubspec.yaml'));
      final f = ctl.activeFile!;
      f.code.text = '${f.code.text}  http: any\n';
      f.changedOnDisk = true;
      final before = File(path('pubspec.yaml')).readAsStringSync();
      expect(await ctl.saveAll(quiet: true), isFalse);
      expect(File(path('pubspec.yaml')).readAsStringSync(), before, reason: 'o pubspec do disco fica como estava');
      expect(f.code.text, contains('http: any'), reason: 'o que se escreveu no separador não se perde');
      expect(ctl.docs.first.dirty, isTrue, reason: 'o formulário fica por gravar (não se perde)');
      expect(ctl.messages.last.kind, MsgKind.warning);
      // Resolvido (fica a versão daqui), o gravar tudo grava o separador e o pacote fica no ficheiro.
      ctl.keepMine(f);
      expect(await ctl.saveAll(quiet: true), isTrue);
      final disk = File(path('pubspec.yaml')).readAsStringSync();
      expect(disk, contains('http: any'));
      expect(disk, contains('ffi:'));
      expect(ctl.docs.first.dirty, isFalse);
    });

    test('"Obter pacotes" no gravar tudo: uma vez quando o pubspec mudou, nenhuma quando não mudou', () async {
      int offers() => ctl.messages.where((m) => m.linkText == 'Obter pacotes').length;
      // Sem nada mudado no pubspec (o projeto reescreve-o igual): nada.
      ctl.docs.first.formDirty = true;
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(offers(), 0);
      // O IDE junta o pacote ffi (sem separador aberto): oferece uma vez.
      addWindowTitle();
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(offers(), 1);
      // O separador do pubspec mudado e gravado com o resto: mais uma, não duas.
      ctl.openFile(path('pubspec.yaml'));
      ctl.activeFile!.code.text = '${ctl.activeFile!.code.text}  http: any\n';
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(offers(), 2);
      // Gravar outra vez sem mudanças: nada.
      expect(await ctl.saveAll(quiet: true), isTrue);
      expect(offers(), 2);
    });

    test('"Obter pacotes" no gravar tudo mesmo quando a gravação do projeto falha', () async {
      // O pubspec do separador grava-se primeiro; depois o projeto falha (a unidade "map" do TMapView não
      // tem código neste teste). O pubspec mudou: a oferta não se pode perder.
      ctl.openFile(path('pubspec.yaml'));
      ctl.activeFile!.code.text = '${ctl.activeFile!.code.text}  http: any\n';
      final form = ctl.docs.first;
      final map = CompModel(type: 'TMapView', name: 'MapView1');
      form.root.children.add(map);
      map.parent = form.root;
      form.formDirty = true;
      expect(await ctl.saveAll(quiet: true), isFalse);
      expect(ctl.messages.any((m) => m.kind == MsgKind.error), isTrue);
      expect(ctl.messages.where((m) => m.linkText == 'Obter pacotes'), hasLength(1));
    });

    test('gravar tudo quando o pubspec.yaml não se consegue gravar: o projeto não grava por cima', () async {
      addWindowTitle();
      ctl.openFile(path('pubspec.yaml'));
      final f = ctl.activeFile!;
      f.code.text = '${f.code.text}  http: any\n';
      // No lugar do ficheiro, uma pasta: gravar o separador falha.
      File(path('pubspec.yaml')).deleteSync();
      Directory(path('pubspec.yaml')).createSync();
      expect(await ctl.saveAll(quiet: true), isFalse);
      expect(ctl.docs.first.dirty, isTrue, reason: 'o formulário fica por gravar');
      expect(f.dirty, isTrue, reason: 'o separador continua com as alterações');
      expect(ctl.messages.any((m) => m.kind == MsgKind.error), isTrue);
    });

    test('gravar tudo com outro ficheiro por resolver ("mudou fora do IDE"): grava o projeto e avisa', () async {
      ctl.openFile(path('lib/app/cliente.dart'));
      final f = ctl.activeFile!;
      f.code.text = 'class Cliente { int? id; }\n';
      f.changedOnDisk = true;
      ctl.docs.first.formDirty = true;
      expect(await ctl.saveAll(quiet: true), isFalse, reason: 'há alterações por gravar: fechar tem de perguntar');
      expect(ctl.docs.first.dirty, isFalse, reason: 'os formulários gravam-se');
      expect(File(path('lib/app/cliente.dart')).readAsStringSync(), 'class Cliente {}\n');
      expect(f.code.text, contains('int? id'));
      expect(ctl.messages.last.kind, MsgKind.warning);
    });

    test('a pasta das unidades dos formulários (ou uma acima dela) não muda de nome nem se elimina', () async {
      // O formulário por gravar ficava a apontar para o caminho antigo: as alterações perdiam-se.
      File(path('lib/forms/form1.dart')).writeAsStringSync('// unidade\n');
      ctl.docs.first.formDirty = true;
      expect(ctl.holdsFormUnits(path('lib/forms')), isTrue);
      expect(ctl.holdsFormUnits(path('lib')), isTrue);
      expect(ctl.holdsFormUnits(path('lib/app')), isFalse);

      expect(ctl.renamePath(path('lib/forms'), 'ecras'), isNull);
      expect(ctl.messages.last.kind, MsgKind.warning);
      expect(ctl.renamePath(path('lib'), 'src'), isNull);
      expect(Directory(path('lib/forms')).existsSync(), isTrue);
      expect(Directory(path('lib/ecras')).existsSync(), isFalse);
      expect(Directory(path('src')).existsSync(), isFalse);
      expect(ctl.docs.first.dirty, isTrue, reason: 'o formulário continua por gravar, no sítio certo');

      expect(await ctl.deletePath(path('lib/forms')), isFalse);
      expect(await ctl.deletePath(path('lib')), isFalse);
      expect(File(path('lib/forms/form1.dart')).existsSync(), isTrue);

      expect(ctl.messages.last.text, contains('contém lib/forms'));

      // Uma pasta sem unidades continua a mudar de nome.
      expect(ctl.renamePath(path('lib/app'), 'modelo'), isNotNull);
    });

    test('a pasta dos formulários num projeto sem formulários na lista: conta o que está no disco', () async {
      await ctl.closeProject();
      // Um projeto próprio, só com o .g.dart gerado em lib/forms (o loadInMemory pede um formulário).
      final vazio = p.join(dir.path, 'vazio');
      Directory(p.join(vazio, 'lib', 'forms')).createSync(recursive: true);
      File(p.join(vazio, 'lib', 'forms', 'form1.g.dart')).writeAsStringSync('// gerado\n');
      ctl.project = RadProject(dir: vazio, name: 'App', forms: [], mainForm: '');
      // Sem unidades no disco (só o .g.dart gerado): a pasta muda de nome à vontade.
      expect(ctl.holdsFormUnits(p.join(vazio, 'lib', 'forms')), isFalse);
      // Com uma unidade no disco: não.
      File(p.join(vazio, 'lib', 'forms', 'form1.dart')).writeAsStringSync('// unidade\n');
      expect(ctl.holdsFormUnits(p.join(vazio, 'lib', 'forms')), isTrue);
      expect(ctl.holdsFormUnits(p.join(vazio, 'lib')), isTrue);
      expect(ctl.holdsFormUnits(p.join(vazio, 'lib', 'app')), isFalse);
    });

    test('novo ficheiro Dart, nova pasta, renomear e eliminar (para a Reciclagem)', () async {
      final novo = ctl.newDartFile(path('lib/app'), 'ClienteApi')!;
      expect(p.basename(novo), 'cliente_api.dart');
      expect(File(novo).readAsStringSync(), contains('class ClienteApi'));
      expect(ctl.activeFile!.path, novo);

      expect(ctl.newFolder(path('lib'), 'servicos'), isNotNull);
      expect(Directory(path('lib/servicos')).existsSync(), isTrue);

      final renamed = ctl.renamePath(novo, 'api.dart')!;
      expect(File(renamed).existsSync(), isTrue);
      expect(ctl.files.map((f) => f.path), [renamed]);

      expect(await ctl.deletePath(renamed), isTrue);
      expect(File(renamed).existsSync(), isFalse);
      expect(ctl.files, isEmpty);
      // As unidades dos formulários não se renomeiam nem se eliminam na árvore.
      File(path('lib/forms/form1.dart')).writeAsStringSync('// unidade\n');
      expect(ctl.renamePath(path('lib/forms/form1.dart'), 'outro.dart'), isNull);
      expect(await ctl.deletePath(path('lib/forms/form1.dart')), isFalse);
    });
  });
}
