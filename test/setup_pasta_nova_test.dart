// m3-lancamento-8 (1.2.3): instalações novas em ...\DartRAD IDE; a atualização fica na pasta
// anterior, e o setup nunca desinstala uma pasta com o Flutter, o Git ou o LaLa (HIGH de 10/12).
// Os mesmos testes do grupo B1 do ramo da 1.3, sem a parte da licença (A1), que não entra na 1.2.3.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String rel) {
  final bytes = File(rel).readAsBytesSync();
  final semBom = bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF
      ? bytes.sublist(3)
      : bytes;
  return utf8.decode(semBom).replaceAll('\r\n', '\n');
}

/// O corpo de uma função/procedimento do [Code] do .iss, até ao `end;` ao nível da margem.
String _rotina(String iss, String cabecalho) {
  final i = iss.indexOf(cabecalho);
  expect(i, greaterThanOrEqualTo(0), reason: cabecalho);
  final fim = iss.indexOf('\nend;', i);
  return iss.substring(i, fim);
}

void main() {
  final iss = _ler(p.join('installer', 'DartRAD.iss'));

  test('instalação nova em ...\\DartRAD IDE; a atualização usa a pasta anterior', () {
    expect(iss, contains('#ifdef SetupVerdadeiro\nDefaultDirName={sd}\\{#Suite}\\DartRAD IDE\n#else'));
    expect(iss, contains('\nUsePreviousAppDir=yes\n'));
    expect(iss, isNot(contains('UsePreviousAppDir=no')));
    expect(iss, contains('#define AppGuid "0111CF2D-0D9E-4368-908D-2CF332DD2A80"'), reason: 'o mesmo AppId');
  });

  // m3-lancamento-13 (1.4, decisão (a) do Coordenador, 19/12): a 0.4 nunca foi assinada e não há hash
  // conhecido do unins000 dela, por isso o setup já não corre desinstalador nenhum: as duas cópias ficam,
  // regista-se no log e, no fim, diz-se que a cópia antiga se desinstala em «Aplicações».
  test('o setup nunca corre o unins000 da 0.4: regista-a e avisa no fim', () {
    expect(iss, isNot(contains('unins000')), reason: 'nenhum Exec de um desinstalador antigo');
    expect(iss, isNot(contains('Exec(Uninst')));
    final prep = _rotina(iss, 'function PrepareToInstall(');
    final so04 = prep.indexOf('if not PastaDa04(OldDir) then');
    final guarda = prep.indexOf('Copia04 := OldDir;');
    expect(so04, greaterThan(0));
    expect(guarda, greaterThan(so04), reason: 'só a pasta da 0.4 é anunciada');
    expect(prep, contains("Log('Cópia antiga da 0.4 mantida (sem assinatura nem hash conhecido, não se corre o desinstalador dela): ' + OldDir);"));
    final fim = _rotina(iss, 'procedure CurStepChanged(');
    expect(fim.indexOf("CustomMessage('Copia04Mantida')"), greaterThan(fim.indexOf('if WizardSilent then Exit;')),
        reason: 'numa instalação silenciosa fica só o log');
    expect(iss, contains('\npt.Copia04Mantida='));
    expect(iss, contains('\nen.Copia04Mantida='));
    final pt = iss.split('\n').firstWhere((l) => l.startsWith('pt.Copia04Mantida='));
    final en = iss.split('\n').firstWhere((l) => l.startsWith('en.Copia04Mantida='));
    // Achado B da VM de 19/12: a 0.4 tem o mesmo AppId, por isso a instalação nova escreve por cima da chave dela e
    // a desinstalação apaga-a: em «Aplicações» a 0.4 já não aparece. O texto manda apagar a pasta à mão.
    expect(pt, contains('apague a pasta'));
    expect(pt, contains('%1'));
    expect(pt, isNot(contains('Aplicações')));
    expect(en, contains('delete the folder'));
    expect(en, contains('%1'));
    expect(en, isNot(contains('Apps')));
  });

  test('PastaDa04 é só %LOCALAPPDATA%\\Programs\\DartRAD; PastaComFerramentas vê flutter, git e LaLa', () {
    final da04 = _rotina(iss, 'function PastaDa04(');
    expect(da04, contains(r"ExpandConstant('{localappdata}\Programs\DartRAD')"));
    final ferr = _rotina(iss, 'function PastaComFerramentas(');
    for (final s in [r"'\flutter'", r"'\git'", r"'\LaLa'"]) {
      expect(ferr, contains(s), reason: s);
    }
  });

  // m3-lancamento-7 (1.2.3): o nome sai só da licença e do que o setup mostra; o Acerca, o .exe e o
  // runtime ficam com «Herbert Junior (VBC SoftSuite)» (decisão B1 do Herbert, 18/12).
  test('a licença e as fontes do setup indicam o titular pela marca VBC SoftSuite', () {
    expect(_ler(p.join('installer', 'LICENCA.pt.txt')), contains('Titular: VBC SoftSuite. Contacto:'));
    expect(_ler(p.join('installer', 'LICENSE.en.txt')), contains('Licensor: VBC SoftSuite. Contact:'));
    expect(_ler(p.join('installer', 'FONTES_DA_BIBLIOTECA.txt')), contains('(© VBC SoftSuite)'));
    for (final nome in ['LICENCA.pt.txt', 'LICENSE.en.txt', 'FONTES_DA_BIBLIOTECA.txt']) {
      expect(_ler(p.join('installer', nome)), isNot(contains('Herbert')), reason: nome);
    }
    final visiveis = iss.split('\n').where((l) => l.contains('Herbert') && !l.trimLeft().startsWith(';'));
    expect(visiveis, isEmpty, reason: 'o .iss só tem «Herbert» em comentários');
  });

  test('o Acerca e o .exe ficam com «© 2026 Herbert Junior (VBC SoftSuite)»', () {
    final dialogs = _ler(p.join('lib', 'ui', 'dialogs.dart'));
    expect(dialogs, contains("applicationLegalese: tr('© 2026 Herbert Junior (VBC SoftSuite)."));
    expect(_ler(p.join('windows', 'runner', 'Runner.rc')),
        contains('VALUE "LegalCopyright", "© 2026 Herbert Junior (VBC SoftSuite)"'));
  });

  test('a 0.4 passa para a pasta nova no InitializeWizard', () {
    final init = _rotina(iss, 'procedure InitializeWizard;');
    expect(init, contains('if PastaDa04(WizardForm.DirEdit.Text) then'));
    expect(init, contains(r"WizardForm.DirEdit.Text := ExpandConstant('{sd}\{#Suite}\DartRAD IDE');"));
  });
}
