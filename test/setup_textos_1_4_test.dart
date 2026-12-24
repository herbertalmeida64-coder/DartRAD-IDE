// m3-lancamento-24 (releitura da Interface, 20/12): cada texto do setup diz só o que o setup faz. Sem compilar o
// setup: confere-se o que o Inno vai ler, em português e em inglês.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String nome) => File(p.join('installer', nome)).readAsStringSync().replaceAll('\r\n', '\n');

/// O corpo de uma rotina do [Code], da assinatura ao «end;» na primeira coluna.
String _rotina(String iss, String assinatura) {
  final i = iss.indexOf(assinatura);
  expect(i, greaterThan(0), reason: assinatura);
  return iss.substring(i, iss.indexOf('\nend;', i));
}

void main() {
  final iss = _ler('DartRAD.iss');
  final proteger = _ler('proteger_pasta.iss');

  String msg(String nome, {String em = ''}) {
    final linhas = (em.isEmpty ? iss : em).split('\n').where((l) => l.startsWith('$nome=')).toList();
    expect(linhas, hasLength(1), reason: nome);
    return linhas.single.substring(nome.length + 1);
  }

  test('S1: o aviso da LaLa alheia diz que o acesso à pasta é limitado e que pode ser a da 1.0.0 ou 1.0.1', () {
    final pt = msg('pt.LaLaAlheia'), en = msg('en.LaLaAlheia');
    for (final t in [pt, en]) {
      expect(t, contains('1.0.0'));
      expect(t, contains('1.0.1'));
      expect(t, contains('SYSTEM'), reason: 'a proteção da pasta muda as permissões, também numa alheia');
      expect(t, contains('%1'));
    }
    expect(pt, contains('Outras contas deste Windows podem deixar de o conseguir abrir.'));
    expect(en, contains('may no longer be able to open it.'));
    expect(pt, isNot(contains('não lhe toca')));
    expect(en, isNot(contains('does not touch it')));
  });

  test('S2: o texto das ferramentas de C++ não promete um aviso do IDE', () {
    expect(msg('pt.VSStillInstalling'), isNot(contains('o IDE avisa')));
    expect(msg('en.VSStillInstalling'), isNot(contains('will let you know')));
    for (final l in ['pt', 'en']) {
      expect(msg('$l.VSStillInstalling'), contains('Flutter doctor'));
    }
  });

  test('S3: com um Visual Studio sem C++ ou sem SDK, o fim diz o que fazer nele, e não para correr o setup de novo', () {
    final falta = _rotina(iss, 'function VSEmFalta: String;');
    expect(falta, contains("VSNone: Result := CustomMessage('NeedVS');"), reason: 'só sem nenhum Visual Studio');
    expect(falta, contains("VSNoCpp: Result := CustomMessage('NeedVSNoCpp');"));
    expect(falta, contains("VSNoSdk: Result := CustomMessage('NeedVSNoSdk');"));
    for (final nome in ['NeedVSNoCpp', 'NeedVSNoSdk']) {
      expect(msg('pt.$nome'), allOf(contains('Visual Studio Installer'), isNot(contains('instalador de novo'))));
      expect(msg('en.$nome'), allOf(contains('Visual Studio Installer'), isNot(contains('setup again'))));
    }
    final fim = _rotina(iss, 'procedure CurStepChanged(');
    expect(fim, contains('else if not VSCppFound then Msg := Msg + VSEmFalta;'));
    expect(fim, isNot(contains("CustomMessage('NeedVS')")));
  });

  test('S4: as notas do Visual Studio não aparecem como instalações falhadas', () {
    final next = _rotina(iss, 'function NextButtonClick(');
    expect(next, contains("Problems := '';"));
    expect(iss, isNot(contains('Problems := NotesText')), reason: 'correr de novo dava a mesma nota');
    // Continuam à vista antes de instalar, na página-resumo.
    expect(_rotina(iss, 'function DownloadSummary('), contains("CustomMessage('MemoNotes') + NewLine + NotesText"));
  });

  test('S5: o total diz que é só o que este setup descarrega; os 2 GB da Microsoft estão no componente', () {
    expect(msg('pt.MemoTotal'), allOf(contains('pelo setup'), contains('%1 MB')));
    expect(msg('en.MemoTotal'), allOf(contains('for setup to download'), contains('%1 MB')));
    for (final l in ['pt', 'en']) {
      expect(msg('$l.CompVS'), contains('2 GB'));
    }
  });

  test('S6: o componente do C++ diz que só se descarrega sem nenhum Visual Studio', () {
    expect(msg('pt.CompVS'), allOf(contains('Visual Studio'), isNot(contains('só se faltarem'))));
    expect(msg('en.CompVS'), allOf(contains('Visual Studio'), isNot(contains('only if missing'))));
    expect(_rotina(iss, 'procedure BuildWants;'), contains("VSNone: Want(CustomMessage('NameVS')"));
  });

  // S7 (um Flutter de versão ilegível aparece como «mais antigo») fica para a 1.5, por decisão do Líder.

  test('S8: o fim diz o nome visível, DartRAD IDE', () {
    for (final l in ['pt', 'en']) {
      expect(msg('$l.MissingEnd'), contains('DartRAD IDE'));
    }
  });

  test('S9: uma pasta de outra conta: primeiro escolher outra pasta, e nunca mandar apagar', () {
    final pt = msg('pt.ProtectOwner', em: proteger), en = msg('en.ProtectOwner', em: proteger);
    expect(pt.indexOf('Escolhe outra pasta'), inInclusiveRange(0, pt.indexOf('Por segurança')));
    expect(pt.toLowerCase(), isNot(contains('apaga')));
    expect(en.indexOf('Choose another folder'), inInclusiveRange(0, en.indexOf('For safety')));
    expect(en.toLowerCase(), isNot(contains('delete')));
  });

  test('os requisitos dizem o tamanho certo dos modelos do LaLa', () {
    expect(_ler('requisitos.pt.txt'), allOf(contains('2,6 a 7,2 GB, conforme o modelo'), isNot(contains('13 GB'))));
    expect(_ler('requisitos.en.txt'), allOf(contains('2.6 to 7.2 GB, depending on the model'), isNot(contains('13 GB'))));
  });

  test('as mensagens novas existem nas duas línguas', () {
    Set<String> nomes(String t, String l) =>
        {for (final m in RegExp('^$l\\.(\\w+)=', multiLine: true).allMatches(t)) m.group(1)!};
    for (final t in [iss, proteger]) {
      expect(nomes(t, 'pt'), nomes(t, 'en'));
    }
  });
}
