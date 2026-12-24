// m5-ide-1-3-74: «Copiar sem nomes» ao copiar as Mensagens (ligado por omissão). O texto copiado passa pela função
// comum de redação da -71 (pasta do projeto → «<projeto>», conta → nada, file:/// e o resto → nome do ficheiro);
// desligado, copia como está; as linhas no ecrã (ctl.messages) nunca mudam.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  StudioController novo() => StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: FlutterTool('flutter'));

  test('por omissão a opção está ligada e vem do ficheiro das definições', () {
    final d = Directory.systemTemp.createTempSync('copiar_sem_nomes_');
    addTearDown(() => d.deleteSync(recursive: true));
    expect(StudioSettings().copiarSemNomes, isTrue);
    final sem = File('${d.path}/a.json')..writeAsStringSync('{}');
    expect(StudioSettings.load(from: sem).copiarSemNomes, isTrue);
    final off = File('${d.path}/b.json')..writeAsStringSync('{"copiarSemNomes": false}');
    expect(StudioSettings.load(from: off).copiarSemNomes, isFalse);
  });

  test('ligada: o texto copiado não leva a conta; as linhas no ecrã ficam como estão', () {
    final ctl = novo();
    ctl.log(r'C:\Users\Maria Silva\proj\lib\main.dart:5:3: Error: x');
    ctl.log('file:///C:/Users/Maria/proj/lib/a.dart:1:1: Warning: y');
    ctl.log('sem caminhos');
    final copiado = ctl.messagesForCopy();
    expect(copiado, isNot(contains('Maria')));
    expect(copiado, isNot(contains('Silva')));
    expect(copiado.split('\n'), hasLength(3));
    expect(copiado, contains('sem caminhos'));
    expect(ctl.messages.first.text, r'C:\Users\Maria Silva\proj\lib\main.dart:5:3: Error: x');
    expect(ctl.messages[1].text, startsWith('file:///C:/Users/Maria'));
  });

  test('desligada: copia como está', () {
    final ctl = novo()..settings.copiarSemNomes = false;
    ctl.log(r'C:\Users\Maria Silva\proj\lib\main.dart:5:3: Error: x');
    expect(ctl.messagesForCopy(), r'C:\Users\Maria Silva\proj\lib\main.dart:5:3: Error: x');
  });

  test('uma mensagem de várias linhas mantém as quebras', () {
    final ctl = novo();
    ctl.log('linha 1 C:\\Users\\Maria\\a.dart\nlinha 2');
    expect(ctl.messagesForCopy(), 'linha 1 a.dart\nlinha 2');
  });
}
