// m3-lancamento-7 e -8 (1.3): o nome do titular nos textos visíveis do setup e do IDE, e a pasta
// de instalação (nova em ...\DartRAD IDE; a atualização fica na pasta anterior) sem o HIGH de 10/12.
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
  group('A1: o setup e o IDE não mostram o nome do Herbert', () {
    test('os textos do setup (licenças, requisitos, fontes) não têm «Herbert»', () {
      for (final nome in [
        'LICENCA.pt.txt',
        'LICENSE.en.txt',
        'requisitos.pt.txt',
        'requisitos.en.txt',
        'FONTES_DA_BIBLIOTECA.txt',
      ]) {
        expect(_ler(p.join('installer', nome)), isNot(contains('Herbert')), reason: nome);
      }
      expect(_ler(p.join('installer', 'LICENCA.pt.txt')), contains('Titular: VBC SoftSuite. Contacto: contact@vbcsoftsuite.com'));
      expect(_ler(p.join('installer', 'LICENSE.en.txt')), contains('Licensor: VBC SoftSuite. Contact: contact@vbcsoftsuite.com'));
    });

    test('o .iss só tem «Herbert» em comentários (nada que o setup mostre)', () {
      final linhas = _ler(p.join('installer', 'DartRAD.iss')).split('\n');
      final visiveis = linhas.where((l) => l.contains('Herbert') && !l.trimLeft().startsWith(';'));
      expect(visiveis, isEmpty);
    });

    // Decisão do Herbert (B1, 18/12): o nome sai só da licença e do que o setup mostra;
    // o Acerca do IDE e o Copyright do .exe ficam «© 2026 Herbert Junior (VBC SoftSuite)».
    test('o Acerca e os metadados do .exe mantêm «© 2026 Herbert Junior (VBC SoftSuite)»', () {
      final dialogs = _ler(p.join('lib', 'ui', 'dialogs.dart'));
      final legal = RegExp(r"applicationLegalese: tr\('([^']*)'\)").firstMatch(dialogs);
      expect(legal, isNotNull);
      expect(legal!.group(1), startsWith('© 2026 Herbert Junior (VBC SoftSuite).'));
      final rc = _ler(p.join('windows', 'runner', 'Runner.rc'));
      expect(rc, contains('VALUE "LegalCopyright", "© 2026 Herbert Junior (VBC SoftSuite)"'));
    });
  });

  group('m3-lancamento-10: o setup não fica preso ao instalador do Visual Studio', () {
    final iss = _ler(p.join('installer', 'DartRAD.iss'));

    test('o VS corre à vista (sem --passive nem --wait) e o setup não espera por ele', () {
      final inst = _rotina(iss, 'procedure InstallDownloaded;');
      final i = inst.indexOf("Downloaded('Visual Studio Build Tools.exe')");
      expect(i, greaterThan(0));
      final vs = inst.substring(i, inst.indexOf('\n  end;', i));
      expect(vs, contains("'--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended --norestart'"));
      expect(vs, isNot(contains('--passive')));
      expect(vs, isNot(contains('--wait')));
      expect(vs, contains("ShellExec('runas', VSExe,"));
      expect(vs, contains('ewNoWait'));
      expect(vs, isNot(contains('ewWaitUntilTerminated')));
      expect(vs, contains('VSStarted := True'));
      expect(vs, contains(r"ExpandConstant('{%TEMP}\DartRAD_vs_BuildTools_') + GetDateTimeString("),
          reason: 'fora do {tmp}, com nome único por execução');
      // Condição da Segurança: entre a cópia e o runas há uma nova verificação da assinatura.
      final copia = vs.indexOf('FileCopy(');
      final verif = vs.indexOf('if not MicrosoftSigned(VSExe, VSDetail) then');
      final runas = vs.indexOf("ShellExec('runas', VSExe,");
      expect(copia, greaterThan(0));
      expect(verif, greaterThan(copia));
      expect(runas, greaterThan(verif));
      expect(vs.substring(verif, runas), contains('DeleteFile(VSExe)'));
      expect(vs.substring(verif, runas), contains("GetSHA256OfFile(VSExe) <> GetSHA256OfFile(T + 'Visual Studio Build Tools.exe')"),
          reason: 'LOW (a): a cópia é igual ao ficheiro verificado logo antes do runas');
    });

    test('no fim diz que o C++ ainda se está a instalar (pt e en), em vez de «em falta»', () {
      expect(iss, contains('pt.VSStillInstalling=As ferramentas de C++ ainda se estão a instalar na janela da Microsoft.'));
      expect(iss, contains('en.VSStillInstalling=The C++ tools are still being installed in the Microsoft window.'));
      final fim = _rotina(iss, 'procedure CurStepChanged(');
      expect(fim, contains("if VSStarted then\n    MsgBox(CustomMessage('VSStillInstalling'), mbInformation, MB_OK)\n  else if not VSCppFound then"));
    });
  });

  group('B1: pasta nova sem desinstalar a antiga (HIGH de 10/12)', () {
    final iss = _ler(p.join('installer', 'DartRAD.iss'));

    test('instalação nova em ...\\DartRAD IDE; a atualização usa a pasta anterior', () {
      expect(iss, contains('#ifdef SetupVerdadeiro\nDefaultDirName={sd}\\{#Suite}\\DartRAD IDE\n#else'));
      expect(iss, contains('\nUsePreviousAppDir=yes\n'));
      expect(iss, isNot(contains('UsePreviousAppDir=no')));
      expect(iss, contains('#define AppGuid "0111CF2D-0D9E-4368-908D-2CF332DD2A80"'), reason: 'o mesmo AppId');
    });

    // Alinhado com a m3-lancamento-13 (19/12): o PrepareToInstall NUNCA corre o unins000 (nem o da 0.4, que não tem
    // assinatura nem hash conhecido); a pasta da 0.4 fica em Copia04 e avisa-se no fim. O HIGH de 10/12 (nunca
    // apagar uma pasta com ferramentas) fica cumprido por construção: não se desinstala nenhuma cópia anterior.
    test('o PrepareToInstall nunca corre o unins000; a pasta da 0.4 fica em Copia04', () {
      final prep = _rotina(iss, 'function PrepareToInstall(');
      expect(prep, isNot(contains('unins000')), reason: 'nenhum Exec de um desinstalador antigo');
      expect(prep, isNot(contains('Exec(Uninst')));
      final so04 = prep.indexOf('if not PastaDa04(OldDir) then');
      final copia = prep.indexOf('Copia04 := OldDir;');
      expect(so04, greaterThan(0));
      expect(copia, greaterThan(so04), reason: 'só a pasta da 0.4 é anunciada');
    });

    test('PastaDa04 é só %LOCALAPPDATA%\\Programs\\DartRAD; PastaComFerramentas vê flutter, git e LaLa', () {
      final da04 = _rotina(iss, 'function PastaDa04(');
      expect(da04, contains(r"ExpandConstant('{localappdata}\Programs\DartRAD')"));
      final ferr = _rotina(iss, 'function PastaComFerramentas(');
      for (final s in [r"'\flutter'", r"'\git'", r"'\LaLa'"]) {
        expect(ferr, contains(s), reason: s);
      }
    });

    test('a 0.4 passa para a pasta nova no InitializeWizard', () {
      final init = _rotina(iss, 'procedure InitializeWizard;');
      expect(init, contains('if PastaDa04(WizardForm.DirEdit.Text) then'));
      expect(init, contains(r"WizardForm.DirEdit.Text := ExpandConstant('{sd}\{#Suite}\DartRAD IDE');"));
    });

    // m3-lancamento-9 alargada (Segurança, desenho §7 e §7.1, 18/12): a pasta do LaLa nunca sai inteira.
    test('m3-lancamento-9: nenhuma linha nem DelTree apaga a pasta do LaLa inteira', () {
      final i = iss.indexOf('[UninstallDelete]');
      final fim = iss.indexOf('\n[', i + 1);
      final linhas = iss.substring(i, fim).split('\n').where((l) => l.startsWith('Type:')).toList();
      expect(linhas.where((l) => l.contains(r'\LaLa') && !l.startsWith('Type: dirifempty')), isEmpty,
          reason: 'no [UninstallDelete] o LaLa só aparece como dirifempty');
      expect(linhas, contains(r'Type: dirifempty; Name: "{code:SuiteDir}\LaLa\acervo"'));
      expect(linhas, contains(r'Type: dirifempty; Name: "{code:SuiteDir}\LaLa"'));
      expect(linhas, contains(r'Type: files; Name: "{localappdata}\DartRAD\setup-biblioteca.log"'));
      expect(iss, isNot(contains('DelTree(LaLaDir')), reason: 'nunca a pasta inteira');
      expect(iss, isNot(contains('LaLaTemEstruturaNossa')), reason: 'nunca por «estrutura igual»');
    });

    test('m3-lancamento-9: o marcador diz venv=nossa ou venv=alheia e só se grava com causa', () {
      expect(_rotina(iss, 'function LaLaMarker:'), contains(r"LaLaDir + '\.dartrad-lala'"));
      expect(_rotina(iss, 'function LaLaTemMarcador:'), contains("Pos('{#AppGuid}', String(S)) > 0"));
      expect(_rotina(iss, 'function LaLaVenvNossa:'), contains("Pos('venv=nossa', String(S)) > 0"));
      final grava = _rotina(iss, 'procedure WriteLaLaMarker(');
      expect(grava, contains("'{#AppGuid}' + #13#10 + 'venv=' + Venv + #13#10"));
      final inst = _rotina(iss, 'procedure CurStepChanged(');
      final ssInstall = inst.indexOf('if CurStep = ssInstall then');
      expect(ssInstall, lessThan(inst.indexOf('if CurStep <> ssPostInstall then Exit;')));
      expect(inst, contains(r"VenvJaExistia := DirExists(LaLaDir + '\OpenJarvis\.venv');"));
      expect(inst, contains('LaLaAlheiaAntes := LaLaAlheia;'));
      // m3-lancamento-23: um só predicado. Uma LaLa alheia nunca ganha marcador, com ou sem o componente lala.
      expect(inst, contains("if DirExists(LaLaDir) and not LaLaAlheiaAntes then\n    WriteLaLaMarker(VenvDoMarcador);"));
      expect('WriteLaLaMarker('.allMatches(inst).length, 1, reason: 'um só sítio grava o marcador');
      final venv = _rotina(iss, 'function VenvDoMarcador:');
      expect(venv, contains("if LaLaTemMarcador then"));
      expect(venv, contains("else if VenvJaExistia then\n    Result := 'alheia'"));
    });

    // m3-lancamento-23 (achado E): numa atualização bastava a chave de desinstalação existir para uma LaLa alheia passar por
    // nossa. Agora, sem marcador, só é nossa com as três provas juntas (Líder e Segurança, 20/12); na dúvida, é alheia.
    test('m3-lancamento-23: uma LaLa sem marcador só é nossa com as três provas juntas', () {
      expect(iss, isNot(contains('InstalacaoNossaAnterior')), reason: 'a regra antiga, só pela chave, sai');
      final antiga = _rotina(iss, 'function LaLaDeSetupAntigo: Boolean;');
      expect(antiga, contains('Result := False;'), reason: 'na dúvida, é alheia');
      // Cada passo que falha sai com False; só o último decide. A ordem é a da leitura.
      final passos = [
        // Um setup da 1.4 em diante deixou registo: se não há marcador, a pasta já não é a nossa.
        'if RegValueExists(HKCU, ChaveDesinstalar, RegistoLaLa) then Exit;',
        // 1. A chave com o componente lala, na mesma pasta da suite.
        "if not RegQueryStringValue(HKCU, ChaveDesinstalar, 'Inno Setup: Selected Components', S) then Exit;",
        "if Pos(',lala', ',' + Lowercase(S)) = 0 then Exit;",
        "if not RegQueryStringValue(HKCU, ChaveDesinstalar, 'Inno Setup: App Path', S) then Exit;",
        "if CompareText(ExtractFileDir(RemoveBackslashUnlessRoot(S)), SuiteDir('')) <> 0 then Exit;",
        // 2. O ficheiro que só o nosso setup põe. 3. O texto que o nosso setup escreve.
        r"if not FileExists(LaLaDir + '\atualizar_biblioteca.ps1') then Exit;",
        r"if not LoadStringFromFile(LaLaDir + '\Configurar LaLa.cmd', Cmd) then Exit;",
        "Result := Pos('Feito pelo instalador do DartRAD', String(Cmd)) > 0;",
      ];
      var antes = -1;
      for (final passo in passos) {
        final i = antiga.indexOf(passo);
        expect(i, greaterThan(antes), reason: passo);
        antes = i;
      }
      // O texto procurado é o que o nosso setup continua a escrever.
      expect(_rotina(iss, 'procedure WriteLaLaLauncher;'), contains('Feito pelo instalador do DartRAD'));
    });

    test('m3-lancamento-23: mede-se antes de copiar, e o registo grava-se depois do marcador', () {
      final passo = _rotina(iss, 'procedure CurStepChanged(');
      final medida = passo.indexOf('LaLaAlheiaAntes := LaLaAlheia;');
      expect(medida, greaterThan(passo.indexOf('if CurStep = ssInstall then')));
      expect(medida, lessThan(passo.indexOf('if CurStep <> ssPostInstall then Exit;')), reason: 'a própria corrida põe os dois ficheiros');
      final registo = passo.indexOf('  RegistarLaLa;\n');
      expect(registo, greaterThan(passo.indexOf('WriteLaLaMarker(')));
      expect(registo, lessThan(passo.indexOf('if WizardSilent then Exit;')), reason: 'também numa instalação silenciosa');
      final grava = _rotina(iss, 'procedure RegistarLaLa;');
      expect(grava, contains("if LaLaTemMarcador then Estado := 'nossa'"));
      expect(grava, contains("else if DirExists(LaLaDir) then Estado := 'alheia'"));
      expect(grava, contains("else Estado := 'nenhuma';"));
      expect(grava, contains('RegWriteStringValue(HKCU, ChaveDesinstalar, RegistoLaLa, Estado)'));
    });

    // O limite conhecido: o zip da página extraído POR CIMA da nossa LaLa conta como nossa. A desinstalação só lhe tira
    // ficheiros por nome; a configuração e as memórias da pessoa ficam.
    test('m3-lancamento-23: a desinstalação só tira da LaLa nomes da nossa lista', () {
      final restos = _rotina(iss, 'procedure ApagarRestosLaLa;');
      final nomes = RegExp(r"Nomes\[\d\] := '([^']+)';").allMatches(restos).map((m) => m.group(1)).toList();
      expect(nomes, ['Configurar LaLa.cmd', 'Abrir LaLa.cmd', 'LaLa remoto.cmd', r'gui\jarvis_gui.pyw', r'ponte\jarvis_ponte.py']);
      expect(restos, isNot(contains('DelTree(')));
      for (final dela in ['perfil.txt', 'build.json', '.openjarvis', 'memoria']) {
        expect(restos, isNot(contains(dela)), reason: dela);
      }
    });

    test('m3-lancamento-9: ao desinstalar só __pycache__ e a venv nossa, por código e com guardas', () {
      final desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
      final guarda = desinst.indexOf('if LaLaTemMarcador then');
      expect(guarda, greaterThan(0));
      for (final s in [r"ApagarPycache(LaLaDir + '\gui');", r"ApagarPycache(LaLaDir + '\OpenJarvis');",
          r"if LaLaVenvNossa then ApagarDentroDoLaLa(LaLaDir + '\OpenJarvis\.venv');"]) {
        expect(desinst.indexOf(s), greaterThan(guarda), reason: s);
      }
      expect(desinst, contains('LaLa mantida (sem o marcador'), reason: 'sem marcador não se apaga nada');
      final dentro = _rotina(iss, 'function ApagarDentroDoLaLa(');
      expect(dentro, contains('if not DentroDoLaLa(P) then'));
      expect(dentro, contains('if TemJuncao(P) then'));
      expect(dentro.indexOf('DelTree(P, True, True, True)'), greaterThan(dentro.indexOf('if TemJuncao(P) then')));
      final pyc = _rotina(iss, 'procedure ApagarPycache(');
      expect(pyc, contains("CompareText(R.Name, '.venv') <> 0"), reason: 'a venv só pelo marcador');
      expect(pyc, contains("CompareText(R.Name, '__pycache__') = 0"));
      expect(_rotina(iss, 'function DentroDoLaLa('), contains("Pos('..', P) = 0"));
      expect(_rotina(iss, 'function TemJuncao('), contains('FILE_ATTRIBUTE_REPARSE_POINT'));
    });

    test('m3-lancamento-9 (condição da Segurança): a venv com uma ligação lá dentro não se apaga', () {
      final dentro = _rotina(iss, 'function ApagarDentroDoLaLa(');
      final varre = dentro.indexOf('if TemReparseDentro(P) then');
      expect(varre, greaterThan(0));
      expect(varre, lessThan(dentro.indexOf('DelTree(P, True, True, True)')));
      final rep = _rotina(iss, 'function TemReparseDentro(');
      expect(rep, contains('FILE_ATTRIBUTE_REPARSE_POINT'));
      final desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
      expect(desinst.indexOf('TemJuncao(LaLaDir)'), lessThan(desinst.indexOf('if LaLaTemMarcador then')),
          reason: 'LOW: uma pasta LaLa que seja uma junção não se toca');
    });

    // Da 1.0.0 à 1.3.0, o [UninstallDelete] levava «filesandordirs» de {SuiteDir}\LaLa, sem condição: desinstalar
    // apagava a pasta inteira, também uma alheia. Por omissão (append), o Inno junta o registo da instalação nova ao da
    // antiga no mesmo unins000.dat: quem atualizasse da 1.3.0 herdava essa linha, e a 1.4 continuava a apagar a pasta
    // mesmo sem a ter no seu .iss. Só o overwrite deita fora o registo antigo. Se este teste falhar, não o mudes:
    // repõe a linha no [Setup].
    test('quem atualiza da 1.3.0 não herda o «apagar a pasta LaLa inteira»: o registo é refeito, sempre', () {
      final setup = iss.substring(iss.indexOf('\n[Setup]\n'));
      final seccao = setup.substring(0, setup.indexOf('\n[', 2)).split('\n');
      final diretivas = [
        for (final (i, l) in seccao.indexed)
          if (l.trim().toLowerCase().startsWith('uninstalllogmode')) (i, l.trim()),
      ];
      expect(diretivas.map((d) => d.$2), ['UninstallLogMode=overwrite'], reason: 'uma só vez, no [Setup]');
      // Fora de qualquer #if: vale no setup verdadeiro e nos de teste.
      var fundo = 0;
      for (final l in seccao.take(diretivas.single.$1)) {
        if (RegExp(r'^\s*#if').hasMatch(l)) fundo++;
        if (RegExp(r'^\s*#endif').hasMatch(l)) fundo--;
      }
      expect(fundo, 0, reason: 'a linha não pode depender de um #if');
      // E a linha que fazia o estrago não volta: nem a pasta LaLa nem a da suite saem inteiras.
      final inteiras = iss.split('\n').where((l) => l.startsWith('Type: filesandordirs;')).toList();
      expect(inteiras, isNotEmpty);
      for (final l in inteiras) {
        expect(l, contains(r'Name: "{app}\'), reason: 'só pastas dentro da do IDE: $l');
      }
    });

    test('m3-lancamento-9 e -23: numa LaLa alheia não se copia nada; o log é refeito', () {
      expect(iss, contains('\nUninstallLogMode=overwrite\n'));
      final todas = iss.split('\n').where((l) => l.startsWith('Source:') && l.contains(r'{code:SuiteDir}\LaLa')).toList();
      // P4 (épico LaLa só para o IDE): a 1.3 não instala a interface, a ponte nem os .cmd do LaLa; nada de
      // uninsneveruninstall por nome. Esses 4 nomes só aparecem no Excludes.
      for (final l in iss.split('\n').where((l) => l.startsWith('Source:'))) {
        final semExcludes = l.replaceAll(RegExp(r'Excludes: "[^"]*"; '), '');
        for (final n in ['jarvis_gui.pyw', r'\ponte', 'Abrir LaLa.cmd', 'LaLa remoto.cmd']) {
          expect(semExcludes, isNot(contains(n)), reason: '$n no [Files]: $l');
        }
      }
      expect(todas.where((l) => !l.contains('Check:')), isEmpty, reason: 'todas as linhas do LaLa têm a guarda');
      // O atalho do menu para o «Abrir LaLa.cmd» só se cria se o ficheiro existir (achado da Segurança).
      final icone = iss.split('\n').firstWhere((l) => l.startsWith(r'Name: "{group}\LaLa"'));
      expect(icone, contains('Check: not VerificationMode and not LaLaEraAlheia and AbrirLaLaExiste'));
      expect(_rotina(iss, 'function AbrirLaLaExiste:'), contains(r"FileExists(LaLaDir + '\Abrir LaLa.cmd')"));
      final src = todas;
      expect(src, isNotEmpty);
      for (final l in src.where((l) => l.contains(r'{#LaLaSrc}\*"'))) {
        expect(l, contains(r'Excludes: "\gui\jarvis_gui.pyw,\ponte,\Abrir LaLa.cmd,\LaLa remoto.cmd"'), reason: l);
      }
      // m3-lancamento-23 (escolha do Líder, 20/12): a regra (a') de 18/12 copiava para uma alheia e deixava lá ficar; agora
      // numa alheia não se toca em nada.
      for (final l in src) {
        expect(l, contains('Check: not LaLaEraAlheia;'), reason: l);
        expect(l, isNot(contains('uninsneveruninstall')), reason: l);
      }
      expect(_rotina(iss, 'function LaLaEraAlheia:'), contains('Result := LaLaAlheiaAntes;'));
    });

    test('m3-lancamento-9: os restos do IDE 1.2.x em {app} saem por nome exato, com as ligações primeiro', () {
      // (1) GERADA pelo gerar_lista_ide_12x.ps1 dos [Files] da release/1.2.3: o .iss inclui-a e as duas
      // versões (texto e [Code]) batem certo nome a nome.
      expect(iss, contains('#include "lista_ide_12x.iss"'));
      final inc = _ler(p.join('installer', 'lista_ide_12x.iss'));
      expect(inc, startsWith(r'{ Gerado por tool\gerar_lista_ide_12x.ps1 de '));
      expect(File(p.join('tool', 'gerar_lista_ide_12x.ps1')).existsSync(), isTrue);
      // Contra os [Files] da release/1.2.3 (c5337044): as linhas para {app} são a {#Release}\* e as de DestName,
      // e todos esses DestName estão na lista.
      // Só com o histórico git: o repositório público sai sem ele, e aí esta comparação salta-se.
      final relDestHist = <String>[];
      final rel =Process.runSync('git', ['show', 'c5337044cf512f0ae77d86fced6deccff500e8e3:installer/DartRAD.iss']);
      if (rel.exitCode == 0) {
        final relApp = (rel.stdout as String).replaceAll('\r\n', '\n').split('\n')
            .where((l) => l.startsWith('Source:') && l.contains('DestDir: "{app}"')).toList();
        expect(relApp.where((l) => l.startsWith(r'Source: "{#Release}\*"')), hasLength(1));
        final relDest = relApp.where((l) => l.contains('DestName:'))
            .map((l) => RegExp(r'DestName: "([^"]+)"').firstMatch(l)!.group(1)!).toList();
        expect(relApp.length, relDest.length + 1, reason: 'só a {#Release}\\* e as de DestName');
        relDestHist.addAll(relDest);
      }
      final txt = _ler(p.join('installer', 'lista_ide_12x.txt')).split('\n').where((l) => l.trim().isNotEmpty).toList();
      final lista = _rotina(inc, 'function FicheirosIde12x:');
      final doCodigo = RegExp(r"Result\[\d+\] := '([^']+)';").allMatches(lista).map((m) => m.group(1)!).toList();
      expect(doCodigo, txt, reason: 'o [Code] é a lista gerada, pela mesma ordem');
      expect(lista, contains("SetArrayLength(Result, ${txt.length});"));
      for (final n in txt) {
        expect(n, isNot(anyOf(contains('*'), contains('?'), contains('..'), contains(':'))), reason: n);
        expect(n.startsWith(r'\'), isFalse, reason: n);
      }
      expect(txt, containsAll([r'dartrad_studio.exe', r'data\app.so']));
      // Os nomes com DestName para {app} do [Files] estão na lista.
      final destNames = RegExp(r'^Source: .*DestDir: "\{app\}".*DestName: "([^"]+)"', multiLine: true)
          .allMatches(iss).map((m) => m.group(1)!);
      expect(txt, containsAll(destNames));
      expect(txt, containsAll(relDestHist));
      final pastas = _rotina(inc, 'function PastasIde12x:');
      expect(pastas, contains(r"'data\flutter_assets'"));
      final restos = _rotina(iss, 'procedure ApagarRestosIde12x;');
      final ligacoes = restos.indexOf('if EReparse(P) then RemoveDir(P)');
      final ficheiros = restos.indexOf('DeleteFile(P)');
      expect(ligacoes, greaterThan(0));
      expect(ligacoes, lessThan(ficheiros), reason: 'as ligações primeiro');
      expect(restos, contains("ExpandConstant('{app}\\')"));
      expect(restos, contains('if TemReparseNoCaminho(P) then Continue;'));
      final desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
      expect(desinst, contains('ApagarRestosIde12x;'));
    });

    // m3-lancamento-26: o «Configurar o LaLa» escreve LaLa\perfil.txt. Se ficasse, a pasta continuava a existir sem o
    // marcador e a instalação seguinte tomava-a por alheia: desinstalar e instalar de novo deixava a pessoa sem o LaLa.
    test('m3-lancamento-26: ao desinstalar a nossa LaLa sai o perfil.txt, só se disser «dartrad»', () {
      final perfil = _rotina(iss, 'procedure ApagarPerfilDartRAD;');
      expect(perfil, contains(r"P := LaLaDir + '\perfil.txt';"));
      final conteudo = perfil.indexOf("CompareText(Trim(String(S)), 'dartrad') <> 0");
      final juncao = perfil.indexOf('TemJuncao(P)');
      final apaga = perfil.indexOf('DeleteFile(P)');
      expect(conteudo, greaterThan(perfil.indexOf('LoadStringFromFile(P, S)')));
      expect(juncao, greaterThan(0));
      expect(juncao, lessThan(perfil.indexOf('LoadStringFromFile(P, S)')), reason: 'nem se lê por uma ligação');
      expect(apaga, greaterThan(conteudo), reason: 'o do LaLa completo («completo») fica');
      expect('DeleteFile('.allMatches(perfil).length, 1);
      expect('perfil.txt'.allMatches(iss.substring(iss.indexOf('\n[Code]\n'))).length, 1, reason: 'só aqui se toca nele');

      final desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
      final chamada = desinst.indexOf('ApagarPerfilDartRAD;');
      expect(chamada, greaterThan(desinst.indexOf('if LaLaTemMarcador then')), reason: 'só dentro da guarda do marcador');
      expect(chamada, lessThan(desinst.indexOf('DeleteFile(LaLaMarker);')), reason: 'o marcador sai por último');
      expect(chamada, lessThan(desinst.indexOf('RemoveDir(LaLaDir);')), reason: 'antes de tirar a pasta vazia');
    });

    test('m3-lancamento-26: as pastas que ficam vazias sem os __pycache__ também saem, e só as vazias', () {
      final vazias = _rotina(iss, 'procedure TirarPastasVazias(');
      expect(vazias, contains('RemoveDir(Pasta);'), reason: 'o RemoveDir só apaga pastas vazias');
      for (final nunca in ['DelTree(', 'DeleteFile(', 'ApagarDentroDoLaLa(']) {
        expect(vazias, isNot(contains(nunca)));
      }
      expect(vazias, contains('TemJuncao(Pasta)'));
      expect(vazias, contains('FILE_ATTRIBUTE_REPARSE_POINT'));
      expect(vazias, contains("CompareText(R.Name, '.venv') <> 0"));
      final desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
      for (final pasta in ['gui', 'OpenJarvis']) {
        final i = desinst.indexOf("TirarPastasVazias(LaLaDir + '\\$pasta');");
        expect(i, greaterThan(desinst.indexOf("ApagarPycache(LaLaDir + '\\$pasta');")), reason: pasta);
        expect(i, lessThan(desinst.indexOf('RemoveDir(LaLaDir);')), reason: pasta);
      }
    });

    // m3-lancamento-26, opção C (Líder e Segurança, 20/12): se ao desinstalar a nossa LaLa sobra algo da pessoa, fica um
    // sinal (.dartrad-lala-resto), e a instalação seguinte reconhece a pasta. Com um programa LaLa lá dentro, é alheia.
    group('m3-lancamento-26, o que sobra', () {
      late String sobras, openJarvis, desinst, inst;
      setUpAll(() {
        sobras = _rotina(iss, 'function LaLaSoSobras: Boolean;');
        openJarvis = _rotina(iss, 'function OpenJarvisTemPrograma: Boolean;');
        desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
        inst = _rotina(iss, 'procedure CurStepChanged(');
      });

      test('o sinal escreve-se só com o nosso marcador, no fim, se a pasta ficou e nunca por uma ligação', () {
        final grava = desinst.indexOf("SaveStringToFile(LaLaResto, UTF8Encode('{#AppGuid}' + #13#10 + LaLaDir), False)");
        expect(grava, greaterThan(desinst.indexOf('else if LaLaTemMarcador then')));
        expect(grava, greaterThan(desinst.indexOf('RemoveDir(LaLaDir);')));
        expect(grava, lessThan(desinst.indexOf("Log('LaLa mantida (sem o marcador")), reason: 'dentro do ramo do marcador');
        expect(desinst, contains('if DirExists(LaLaDir) and not TemJuncao(LaLaResto) then\n        if not SaveStringToFile('));
        expect('SaveStringToFile(LaLaResto'.allMatches(iss).length, 1);
      });

      test('(a) com uma biblioteca própria: ela fica igual e a pasta volta a ser nossa', () {
        expect(_rotina(iss, 'procedure ApagarAcervoDoSetup;'),
            contains("(Pos('\"dartrad-setup\"', String(S)) > 0) then\n      ApagarDentroDoLaLa(Pastas[I])\n    else"));
        expect(sobras, isNot(contains('acervo')), reason: 'uma biblioteca não é um programa');
        expect(_rotina(iss, 'function LaLaAlheia: Boolean;\nbegin'), contains(
            'Result := DirExists(LaLaDir) and not LaLaTemMarcador and not LaLaDeSetupAntigo and not LaLaSoSobras;'));
      });

      test('(b) com a venv que sobrou da 1.3.0: reaproveita-se, e fica sempre venv=alheia', () {
        expect(sobras, contains('or OpenJarvisTemPrograma);'));
        expect(openJarvis,
            contains("if (R.Name <> '.') and (R.Name <> '..') and (CompareText(R.Name, '.venv') <> 0) then Exit;"),
            reason: 'só a .venv não conta; qualquer outra coisa é um programa');
        expect(_rotina(iss, 'function VenvDoMarcador: String;'), contains("else if VenvJaExistia then\n    Result := 'alheia'"));
        expect(desinst, contains(r"if LaLaVenvNossa then ApagarDentroDoLaLa(LaLaDir + '\OpenJarvis\.venv');"));
      });

      test('um LaLa posto lá depois de desinstalar (o zip completo extraído) é alheio', () {
        for (final n in [r'\Instalar.cmd', r'\Instalar.ps1', r'\Abrir LaLa.cmd']) {
          expect(sobras, contains("FileExists(LaLaDir + '$n')"), reason: n);
        }
        for (final n in [r'\gui', r'\ponte']) {
          expect(sobras, contains("DirExists(LaLaDir + '$n')"), reason: n);
        }
        expect(sobras, contains('Result := not (FileExists('));
        // Na dúvida (uma ligação, ou uma pasta que não se lê), há programa.
        expect(openJarvis, contains('Result := DirExists(Pasta);'));
        expect(openJarvis, contains(
            r"if not Result or TemJuncao(Pasta) or TemJuncao(Pasta + '\.venv') or not FindFirst(Pasta + '\*', R) then Exit;"));
        expect(openJarvis.trimRight(), endsWith('Result := False;'), reason: 'só no fim, depois de ver tudo');
      });

      test('o sinal copiado para outra pasta, ou por uma ligação, não vale', () {
        expect(sobras, contains("if CompareText(Trim(UTF8Decode(S)), '{#AppGuid}' + #13#10 + LaLaDir) <> 0 then Exit;"));
        expect(sobras, contains('if TemJuncao(LaLaDir) or not FileExists(LaLaResto) or TemJuncao(LaLaResto) then Exit;'));
        expect(sobras, contains('if not LoadStringFromFile(LaLaResto, S) then Exit;'));
        expect(sobras, contains('begin\n  Result := False;'));
      });

      test('ao instalar, o sinal sai só depois do marcador; sem o componente fica tudo como está', () {
        expect(inst, contains('SoSobrasAntes := not LaLaTemMarcador and LaLaSoSobras;'));
        final marca = inst.indexOf('WriteLaLaMarker(VenvDoMarcador);');
        final tira = inst.indexOf('if LaLaTemMarcador and FileExists(LaLaResto) and not TemJuncao(LaLaResto) then DeleteFile(LaLaResto);');
        expect(marca, greaterThan(inst.indexOf("if SoSobrasAntes and not WizardIsComponentSelected('lala') then")));
        expect(tira, greaterThan(marca));
        expect('DeleteFile(LaLaResto)'.allMatches(iss).length, 1);
      });
    });

    test('m3-lancamento-9: o NUNCA da §7 não aparece em nenhum apagar', () {
      // m3-lancamento-19 (Coordenador e FECHADO da Segurança, 19/12): a única exceção é a ApagarRestosLaLa, que tira
      // por nome exato, só com o marcador nosso, os restos da ponte que a 1.3.0 instalou. O .openjarvis e o
      // ponte_token continuam NUNCA, em todo o lado.
      final restos = _rotina(iss, 'procedure ApagarRestosLaLa;');
      final semRestos = iss.replaceFirst(restos, '');
      final apagar = RegExp(r'(DelTree|DeleteFile|ApagarDentroDoLaLa|RemoveDir)\([^;]*;');
      for (final m in apagar.allMatches(semRestos)) {
        for (final nunca in ['jarvis_gui', 'ponte', '.cmd', '.openjarvis', 'ponte_token']) {
          expect(m.group(0)!.toLowerCase(), isNot(contains(nunca)), reason: '${m.group(0)} toca em $nunca');
        }
      }
      for (final nunca in ['.openjarvis', 'ponte_token']) {
        expect(restos.toLowerCase(), isNot(contains(nunca)), reason: 'a ApagarRestosLaLa toca em $nunca');
      }
    });

    test('m3-lancamento-12: o LaLa.lnk só sai com o LaLa marcado e se apontar para a pasta do LaLa', () {
      final atalho = _rotina(iss, 'procedure ApagarAtalhoLaLa;');
      expect(atalho, contains(r"ExpandConstant('{userdesktop}\LaLa.lnk')"));
      expect(atalho, contains('Dentro := Lowercase(AddBackslash(LaLaDir));'));
      expect(atalho, contains('if Pos(Dentro, Alvo) > 0 then'));
      expect(atalho, contains('Atalho LaLa.lnk mantido'));
      final desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
      final chamada = desinst.indexOf('ApagarAtalhoLaLa;');
      expect(chamada, greaterThan(desinst.indexOf('if LaLaTemMarcador then')), reason: 'só dentro da guarda do marcador');
      expect(chamada, lessThan(desinst.indexOf('LaLa mantida (sem o marcador')));
    });

    // m3-lancamento-19 (VM de 19/12): desinstalar deixava 2 837 ficheiros nossos em LaLa\acervo, o «Configurar
    // LaLa.cmd» e os restos da ponte da 1.3.0. Saem só com o marcador nosso, pela lista; o marcador sai por último.
    test('m3-lancamento-19: com o marcador nosso saem o acervo do setup, o Configurar LaLa.cmd e os restos da ponte', () {
      final desinst = _rotina(iss, 'procedure CurUninstallStepChanged(');
      final guarda = desinst.indexOf('if LaLaTemMarcador then');
      final acervo = desinst.indexOf('ApagarAcervoDoSetup;');
      final restos = desinst.indexOf('ApagarRestosLaLa;');
      final marcador = desinst.indexOf('DeleteFile(LaLaMarker);');
      expect(guarda, greaterThan(0));
      expect(acervo, greaterThan(guarda), reason: 'só dentro da guarda do marcador');
      expect(restos, greaterThan(guarda), reason: 'só dentro da guarda do marcador');
      expect(marcador, greaterThan(acervo), reason: 'o marcador sai por último');
      expect(marcador, greaterThan(restos), reason: 'o marcador sai por último');
      expect(acervo, lessThan(desinst.indexOf('LaLa mantida (sem o marcador')));

      // O acervo: só as pastas com BIBLIOTECA.json de origem «dartrad-setup» (as que o setup instalou), e pela
      // ApagarDentroDoLaLa (recusa junções e ligações).
      final ac = _rotina(iss, 'procedure ApagarAcervoDoSetup;');
      expect(ac, contains(r"LaLaDir + '\acervo'"));
      expect(ac, contains("'BIBLIOTECA.json'"));
      expect(ac, contains("'\"dartrad-setup\"'"));
      expect(ac, contains('ApagarDentroDoLaLa('));
      expect(ac, isNot(contains('DelTree(')), reason: 'nunca o acervo inteiro');

      // Os restos por nome EXATO, um a um, sem seguir ligações.
      final rs = _rotina(iss, 'procedure ApagarRestosLaLa;');
      for (final n in [r"'Configurar LaLa.cmd'", r"'Abrir LaLa.cmd'", r"'LaLa remoto.cmd'", r"'gui\jarvis_gui.pyw'",
          r"'ponte\jarvis_ponte.py'"]) {
        expect(rs, contains(n), reason: n);
      }
      expect(rs, contains('TemJuncao('));
      expect(rs, contains(r"RemoveDir(LaLaDir + '\ponte')"));
      expect(rs, isNot(contains('DelTree(')));
    });

    // m3-lancamento-20, -22 (achado D) e -23: numa LaLa alheia o setup não escreve, não corre nem aponta para nada que lá
    // esteja. Um só predicado, o LaLaEraAlheia.
    test('m3-lancamento-23: numa LaLa alheia o setup não escreve nem lança nada', () {
      // As chamadas (não a declaração nem os comentários que a citam).
      final chamadas = iss.split('\n').where((l) => RegExp(r'\bthen WriteLaLaLauncher\b|^\s*WriteLaLaLauncher;').hasMatch(l)).toList();
      expect(chamadas, hasLength(1), reason: 'um só sítio escreve o Configurar LaLa.cmd');
      expect(chamadas.single, contains("if WizardIsComponentSelected('lala') and not LaLaAlheiaAntes then WriteLaLaLauncher;"));
      // Os atalhos e tudo o que o [Run] corre da pasta LaLa: os dois scripts das bibliotecas e o Configurar.
      final apontam = iss.split('\n').where((l) => l.startsWith(RegExp(r'Name: "\{group\}|Filename: ')) && l.contains(r'\LaLa\')).toList();
      expect(apontam, hasLength(5), reason: '2 atalhos, 2 scripts das bibliotecas e o Configurar');
      for (final l in apontam) {
        expect(RegExp(r'Check: [^;]*\bnot LaLaEraAlheia\b').hasMatch(l), isTrue, reason: l);
      }
    });

    test('m3-lancamento-23: avisa antes de copiar, deixa parar, e repete no fim', () {
      for (final lingua in ['pt', 'en']) {
        final aviso = iss.split('\n').singleWhere((l) => l.startsWith('$lingua.LaLaAlheia='));
        for (final s in ['%1', 'Ollama', 'Instalar.cmd']) {
          expect(aviso, contains(s), reason: '$lingua: $s');
        }
      }
      final antes = _rotina(iss, 'function NextButtonClick(');
      final pergunta = antes.indexOf("CustomMessage('LaLaAlheia')");
      expect(antes, contains("if (CurPageID = wpSelectComponents) and not WizardSilent and WizardIsComponentSelected('lala') and LaLaAlheia then"));
      expect(antes, contains('MB_OKCANCEL) = IDOK'), reason: 'Cancelar fica na página dos componentes');
      expect(pergunta, greaterThan(0));
      expect(pergunta, lessThan(antes.indexOf('if CurPageID <> wpReady then Exit;')), reason: 'antes de descarregar e de copiar');
      final fim = _rotina(iss, 'procedure CurStepChanged(');
      expect(fim.indexOf("CustomMessage('LaLaAlheia')"), greaterThan(fim.indexOf('if WizardSilent then Exit;')));
      // Em silencioso fica no /LOG.
      expect(fim.indexOf("Log('LaLa alheia ("), lessThan(fim.indexOf('if WizardSilent then Exit;')));
      // A mesma pergunta antes e durante: uma só função decide.
      expect(_rotina(iss, 'function LaLaAlheia: Boolean;\nbegin'),
          contains('Result := DirExists(LaLaDir) and not LaLaTemMarcador and not LaLaDeSetupAntigo and not LaLaSoSobras;'));
      expect(fim, contains('LaLaAlheiaAntes := LaLaAlheia;'));
    });

    test('o [UninstallDelete] só apaga dentro de {app} e o LaLa da suite (nunca uma pasta fixa)', () {
      final i = iss.indexOf('[UninstallDelete]');
      final fim = iss.indexOf('\n[', i + 1);
      final nomes = RegExp(r'Name: "([^"]+)"').allMatches(iss.substring(i, fim)).map((m) => m.group(1)!).toList();
      expect(nomes, isNotEmpty);
      for (final n in nomes) {
        // A única exceção é o log do registar_biblioteca.ps1, por nome exato (lala-ide-1-3-3, §7.1).
        if (n == r'{localappdata}\DartRAD\setup-biblioteca.log') continue;
        expect(n.startsWith('{app}\\') || n.startsWith('{code:SuiteDir}'), isTrue, reason: n);
        expect(n, isNot(contains('DartRAD Studio')), reason: n);
        expect(n, isNot(contains('DartRAD IDE')), reason: n);
      }
    });
  });
}
