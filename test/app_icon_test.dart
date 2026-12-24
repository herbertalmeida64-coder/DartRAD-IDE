// O ícone neutro, escolhível, das apps geradas (m6-plataformas-1-3-3): desenha-se com o dart:ui (PNG,
// sem dependências) e escreve-se nos sítios do Windows (ICO com PNGs lá dentro), do Android e da Web,
// só dentro do projeto (caminho canónico, sem links). A primeira escrita guarda os ícones de origem (os
// do flutter create) e a opção "Flutter" repõe-nos. Uma imagem minha valida-se antes de se usar. A
// escolha guarda-se em dartrad/app_icon.json, com o neutro se faltar ou vier inválida.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/app_icon.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// A largura e a altura de um PNG (o IHDR, logo a seguir à assinatura).
(int, int) _pngSize(Uint8List png) {
  final b = ByteData.sublistView(png);
  return (b.getUint32(16), b.getUint32(20));
}

const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

/// Um PNG de [w] × [h], pintado de uma cor.
Future<Uint8List> _png(int w, int h) async {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec).drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xFF00897B));
  final img = await rec.endRecording().toImage(w, h);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('app_icon_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('a escolha vai e volta em JSON; um JSON estragado dá o neutro de omissão', () {
    const c = AppIconChoice(kind: AppIconKind.initial, shape: 2, color: 0xFF2E7D32, text: 'L');
    expect(AppIconChoice.fromJson(jsonDecode(jsonEncode(c.toJson()))), c);
    expect(AppIconChoice.fromJson('lixo'), AppIconChoice.neutral);
    expect(AppIconChoice.fromJson({'kind': 'nada', 'shape': 99}), AppIconChoice.neutral);
    // Uma imagem numa pasta de rede (num projeto recebido) não se aceita.
    expect(AppIconChoice.fromJson({'kind': 'file', 'file': r'\\servidor\partilha\x.png'}), AppIconChoice.neutral);
    expect(AppIconChoice.fromJson({'kind': 'file', 'file': '//servidor/x.png'}), AppIconChoice.neutral);
  });

  test('dartrad/app_icon.json: grava e lê; se faltar ou vier inválido, o neutro', () {
    expect(readAppIconChoice(dir.path), AppIconChoice.neutral);
    const c = AppIconChoice(kind: AppIconKind.neutral, shape: 3, color: 0xFF6A1B9A);
    saveAppIconChoice(dir.path, c);
    expect(File(p.join(dir.path, 'dartrad', 'app_icon.json')).existsSync(), isTrue);
    expect(readAppIconChoice(dir.path), c);
    File(p.join(dir.path, 'dartrad', 'app_icon.json')).writeAsStringSync('{ estragado');
    expect(readAppIconChoice(dir.path), AppIconChoice.neutral);
  });

  test('a inicial vem do nome do projeto (uma letra, maiúscula; sem letras, nada)', () {
    expect(appIconInitial('lojaDoBairro'), 'L');
    expect(appIconInitial('_123'), '');
  });

  test('o ICO leva os PNGs lá dentro, com o diretório certo', () {
    final a = Uint8List.fromList([..._pngSignature, 1, 2, 3]);
    final b = Uint8List.fromList([..._pngSignature, 4, 5]);
    final ico = encodeIco([(16, a), (256, b)]);
    final d = ByteData.sublistView(ico);
    expect(d.getUint16(0, Endian.little), 0, reason: 'reservado');
    expect(d.getUint16(2, Endian.little), 1, reason: 'tipo: ícone');
    expect(d.getUint16(4, Endian.little), 2, reason: 'duas imagens');
    expect(ico[6], 16);
    expect(ico[6 + 16], 0, reason: '256 escreve-se 0');
    final off = d.getUint32(6 + 12, Endian.little);
    final len = d.getUint32(6 + 8, Endian.little);
    expect(ico.sublist(off, off + len), a);
    final off2 = d.getUint32(6 + 16 + 12, Endian.little);
    expect(ico.sublist(off2, off2 + 8), _pngSignature);
  });

  testWidgets('desenha um PNG do tamanho pedido, para cada tipo', (tester) async {
    await tester.runAsync(() async {
      for (final c in [
        AppIconChoice.neutral,
        const AppIconChoice(kind: AppIconKind.neutral, shape: 5, color: 0xFFC62828),
        const AppIconChoice(kind: AppIconKind.initial, shape: 0, color: 0xFF1565C0, text: 'D'),
      ]) {
        for (final s in [16, 48, 192]) {
          final png = await renderAppIconPng(c, s);
          expect(png.sublist(0, 8), _pngSignature);
          expect(_pngSize(png), (s, s));
        }
      }
    });
  });

  testWidgets('escreve nos sítios do Windows, do Android e da Web, só dentro do projeto', (tester) async {
    await tester.runAsync(() async {
      final written = await writeAppIcons(dir.path, AppIconChoice.neutral);
      expect(written, isNotEmpty);
      for (final t in appIconTargets) {
        final f = File(p.join(dir.path, t.path));
        expect(f.existsSync(), isTrue, reason: t.path);
        expect(p.isWithin(dir.path, f.path), isTrue);
      }
      final ico = File(p.join(dir.path, 'windows', 'runner', 'resources', 'app_icon.ico')).readAsBytesSync();
      expect(ByteData.sublistView(ico).getUint16(4, Endian.little), greaterThanOrEqualTo(5));
      final launcher = File(p.join(dir.path, 'android', 'app', 'src', 'main', 'res', 'mipmap-xxxhdpi', 'ic_launcher.png'));
      expect(_pngSize(launcher.readAsBytesSync()), (192, 192));
      expect(_pngSize(File(p.join(dir.path, 'web', 'icons', 'Icon-512.png')).readAsBytesSync()), (512, 512));
    });
  });

  testWidgets('a primeira escrita guarda os ícones de origem e "Flutter" repõe-nos', (tester) async {
    await tester.runAsync(() async {
      // Um ICO de origem (o cabeçalho de um ícone com uma imagem).
      const origem = [0, 0, 1, 0, 1, 0, 9, 9, 9];
      final ico = File(p.join(dir.path, 'windows', 'runner', 'resources', 'app_icon.ico'))
        ..createSync(recursive: true)
        ..writeAsBytesSync(origem);
      await writeAppIcons(dir.path, AppIconChoice.neutral);
      expect(ico.readAsBytesSync(), isNot(origem));
      // Uma segunda escolha não estraga a cópia de origem.
      await writeAppIcons(dir.path, const AppIconChoice(kind: AppIconKind.neutral, shape: 1, color: 0xFFEF6C00));
      await writeAppIcons(dir.path, const AppIconChoice(kind: AppIconKind.flutter));
      expect(ico.readAsBytesSync(), origem);
      // Nunca se apaga: os que não tinham origem ficam (o flutter create põe-nos todos).
      expect(File(p.join(dir.path, 'web', 'icons', 'Icon-512.png')).existsSync(), isTrue);
    });
  });

  testWidgets('um manifest adulterado (num projeto recebido) não apaga nem repõe nada fora da lista', (tester) async {
    await tester.runAsync(() async {
      await writeAppIcons(dir.path, AppIconChoice.neutral);
      final manifest = File(p.join(dir.path, 'dartrad', 'icones_de_origem', 'manifest.json'));
      manifest.writeAsStringSync(jsonEncode({
        for (final t in appIconTargets) t.path: false,
        '../../fora.txt': true,
      }));
      expect(await writeAppIcons(dir.path, const AppIconChoice(kind: AppIconKind.flutter)), isEmpty);
      for (final t in appIconTargets) {
        expect(File(p.join(dir.path, t.path)).existsSync(), isTrue, reason: t.path);
      }
      manifest.writeAsStringSync('[1, 2]');
      await expectLater(
          writeAppIcons(dir.path, const AppIconChoice(kind: AppIconKind.flutter)), throwsA(isA<AppIconError>()));
    });
  });

  testWidgets('uma junção do Windows (mklink /J) no caminho: recusa e não escreve através dela', (tester) async {
    if (!Platform.isWindows) return;
    await tester.runAsync(() async {
      final fora = Directory.systemTemp.createTempSync('app_icon_junction_');
      addTearDown(() => fora.deleteSync(recursive: true));
      final r = await Process.run('cmd', ['/c', 'mklink', '/J', p.join(dir.path, 'web'), fora.path]);
      if (r.exitCode != 0) {
        markTestSkipped('não se criou a junção: ${r.stderr}');
        return;
      }
      await expectLater(writeAppIcons(dir.path, AppIconChoice.neutral), throwsA(isA<AppIconError>()));
      expect(fora.listSync(), isEmpty, reason: 'nada escrito fora do projeto');
      // A junção tira-se sem tocar no destino.
      Directory(p.join(dir.path, 'web')).deleteSync();
    });
  });

  testWidgets('"Flutter" sem nada mudado antes não escreve nada', (tester) async {
    await tester.runAsync(() async {
      expect(await writeAppIcons(dir.path, const AppIconChoice(kind: AppIconKind.flutter)), isEmpty);
      expect(Directory(p.join(dir.path, 'web')).existsSync(), isFalse);
    });
  });

  testWidgets('uma imagem minha valida-se: o tipo, o tamanho do ficheiro e as dimensões', (tester) async {
    await tester.runAsync(() async {
      Future<void> recusa(List<int> bytes, String porque) async {
        final f = File(p.join(dir.path, 'meu.png'))..writeAsBytesSync(bytes);
        await expectLater(writeAppIcons(dir.path, AppIconChoice(kind: AppIconKind.file, file: f.path)),
            throwsA(isA<AppIconError>()), reason: porque);
        expect(Directory(p.join(dir.path, 'web')).existsSync(), isFalse, reason: porque);
      }

      await recusa(utf8.encode('não sou um PNG'), 'não é PNG');
      await recusa(await _png(600, 300), 'não é quadrado');
      await recusa(await _png(256, 256), 'mais pequeno do que 512');
      await recusa([..._pngSignature, ...List.filled(appIconMaxFileBytes, 0)], 'maior do que o máximo');
      final ok = File(p.join(dir.path, 'meu.png'))..writeAsBytesSync(await _png(512, 512));
      expect(await writeAppIcons(dir.path, AppIconChoice(kind: AppIconKind.file, file: ok.path)), isNotEmpty);
    });
  });

  testWidgets('uma pasta do caminho que é um link: recusa e não escreve através dele', (tester) async {
    await tester.runAsync(() async {
      final fora = Directory.systemTemp.createTempSync('app_icon_fora_');
      addTearDown(() => fora.deleteSync(recursive: true));
      try {
        Link(p.join(dir.path, 'web')).createSync(fora.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar links nesta máquina');
        return;
      }
      await expectLater(writeAppIcons(dir.path, AppIconChoice.neutral), throwsA(isA<AppIconError>()));
      expect(fora.listSync(), isEmpty, reason: 'nada escrito fora do projeto');
    });
  });
}
