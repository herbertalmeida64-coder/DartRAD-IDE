// Os pormenores do setup vistos numa máquina real (verificações/relatorio-maquina-1-0812.md, secção 4,
// pontos 6 a 9 e 14 a 16). Sem compilar o setup: confere-se o que o Inno vai ler.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String caminho) => File(caminho).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  final iss = _ler(p.join('installer', 'DartRAD.iss'));

  test('6. a licença não tem quebras de linha a meio das frases (a caixa do Inno quebra sozinha)', () {
    final novoItem = RegExp(r'^\s*(\d+\.\s|[a-z]\)\s|Nada nesta|Nothing in this)');
    for (final nome in ['LICENCA.pt.txt', 'LICENSE.en.txt']) {
      final linhas = _ler(p.join('installer', nome)).split('\n');
      for (var i = 3; i < linhas.length; i++) {
        if (linhas[i].trim().isEmpty || linhas[i - 1].trim().isEmpty) continue;
        expect(novoItem.hasMatch(linhas[i]), isTrue, reason: '$nome:${i + 1} continua a linha anterior: "${linhas[i]}"');
      }
    }
  });

  test('7. as imagens do assistente são as do DartRAD, nos tamanhos do Inno', () {
    (int, int) medidas(String rel) {
      final f = File(p.join('installer', rel));
      expect(f.existsSync(), isTrue, reason: rel);
      final b = ByteData.sublistView(f.readAsBytesSync());
      expect(String.fromCharCodes([b.getUint8(0), b.getUint8(1)]), 'BM', reason: '$rel é um BMP');
      return (b.getInt32(18, Endian.little), b.getInt32(22, Endian.little).abs());
    }

    final esperado = {
      'WizardImageFile': [(164, 314), (328, 628)],
      'WizardSmallImageFile': [(55, 55), (110, 110)],
    };
    for (final MapEntry(key: diretiva, value: tamanhos) in esperado.entries) {
      final linha = RegExp('^$diretiva=(.+)\$', multiLine: true).firstMatch(iss);
      expect(linha, isNotNull, reason: 'falta $diretiva no [Setup]');
      final ficheiros = linha!.group(1)!.split(',').map((s) => s.trim()).toList();
      expect([for (final f in ficheiros) medidas(f)], tamanhos, reason: diretiva);
    }
  });

  test('8. os requisitos dão ao DartRAD IDE o tamanho que o setup conta (perto de 44 MB, não 150)', () {
    for (final nome in ['requisitos.pt.txt', 'requisitos.en.txt']) {
      final m = RegExp(r'^  DartRAD IDE \.+ +(\d+) MB', multiLine: true).firstMatch(_ler(p.join('installer', nome)));
      expect(m, isNotNull, reason: nome);
      final mb = int.parse(m!.group(1)!);
      expect(mb, inInclusiveRange(40, 60), reason: '$nome diz $mb MB');
      final release = Directory(p.join('build', 'windows', 'x64', 'runner', 'Release'));
      if (release.existsSync()) {
        final real = release.listSync(recursive: true).whereType<File>().fold<int>(0, (s, f) => s + f.lengthSync()) / (1 << 20);
        expect(mb, closeTo(real, real * 0.3), reason: 'a pasta Release tem ${real.toStringAsFixed(1)} MB');
      }
    }
  });

  test('9. a página das descargas mostra o nome da ferramenta e nunca o URL', () {
    expect(iss, contains('DownloadPage.ShowBaseNameInsteadOfUrl := True;'));
    expect(iss, contains('NowName := WantName[I];'));
    expect(iss, contains('DownloadPage.Msg2Label.Caption := NowName;'));
  });

  test('14. desinstalar apaga a pasta C:\\VBC SoftSuite quando fica vazia (e só essa)', () {
    final codigo = RegExp(r'procedure CurUninstallStepChanged[\s\S]+?\nend;').firstMatch(iss)!.group(0)!;
    expect(codigo, contains('usPostUninstall'));
    expect(codigo, contains("CompareText(ExtractFileName(SuiteDir('')), '{#Suite}') = 0"));
    expect(codigo, contains("RemoveDir(SuiteDir(''))"), reason: 'RemoveDir só apaga pastas vazias');
  });

  test('15. reinstalar não pergunta "a pasta já existe"', () {
    expect(RegExp(r'^DirExistsWarning=no$', multiLine: true).hasMatch(iss), isTrue);
  });

  test('E8. a proteção mostra o que faz e, numa pasta já protegida, só confere a raiz', () {
    final iss2 = _ler(p.join('installer', 'proteger_pasta.iss'));
    expect(iss2, contains('CreateOutputProgressPage'));
    final ps = _ler(p.join('installer', 'proteger_pasta.ps1'));
    final rapido = ps.indexOf('já protegida');
    expect(rapido, greaterThan(0));
    expect(rapido, lessThan(ps.indexOf('/reset /T')), reason: 'sai antes de repor ficheiro a ficheiro');
  });

  test('5. desinstalar apaga a chave .radproj quando fica vazia', () {
    final linha = RegExp(r'^Root: HKA; Subkey: "Software\\Classes\\\.radproj".*$', multiLine: true).firstMatch(iss)!.group(0)!;
    expect(linha, contains('uninsdeletekeyifempty'));
  });

  test('modo de verificação: só por /VERIFICACAO e sem tocar no que é do utilizador', () {
    expect(iss, contains("CompareText(ParamStr(I), '/VERIFICACAO')"));
    expect(iss, contains('Uninstallable=not VerificationMode'));
    for (final secao in ['Icons', 'Registry']) {
      final bloco = RegExp('\\[$secao\\]\\n([\\s\\S]+?)\\n\\n').firstMatch(iss)!.group(1)!;
      for (final l in bloco.split('\n').where((l) => l.startsWith('Name:') || l.startsWith('Root:'))) {
        expect(l, contains('Check: not VerificationMode'), reason: l);
      }
    }
    expect(RegExp(r'procedure AddToUserPath[\s\S]+?if VerificationMode then Exit;').hasMatch(iss), isTrue);
    final prep = RegExp(r'function PrepareToInstall[\s\S]+?\nend;').firstMatch(iss)!.group(0)!;
    expect(prep.indexOf('if VerificationMode then Exit;'), lessThan(prep.indexOf('Copia04 := OldDir;')),
        reason: 'no modo de verificação nem sequer anuncia a cópia do utilizador');
    expect(prep, contains('VerificationRefused'), reason: 'pára se tiver de descarregar');
  });

  test('CRT: as três DLL do Visual C++ vão ao lado do exe, com o SHA-256 do THIRD-PARTY.txt', () {
    final compilar = _ler(p.join('installer', 'compilar_setup.ps1'));
    final terceiros = _ler(p.join('installer', 'LICENCAS_TERCEIROS.txt'));
    for (final dll in ['msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll']) {
      final m = RegExp("'${RegExp.escape(dll)}' += '([0-9A-F]{64})'").firstMatch(compilar);
      expect(m, isNotNull, reason: 'o compilar_setup.ps1 não copia o $dll');
      expect(terceiros, contains(dll), reason: 'THIRD-PARTY.txt');
      expect(RegExp('${RegExp.escape(dll)} +14\\.51\\.36247\\.0 +SHA-256 ${m!.group(1)}').hasMatch(terceiros), isTrue,
          reason: 'o SHA-256 do $dll no THIRD-PARTY.txt não é o do compilar_setup.ps1');
    }
    expect(compilar, contains('Get-AuthenticodeSignature'));
  });

  test('motor de guiões: a lista de textos procurados no app.so está num só sítio e sem o debugStart', () {
    final guiao = _ler(p.join('installer', 'verificar_candidata.ps1'));
    final defs = RegExp(r'^\$textosMotor = @\((.+)\)$', multiLine: true).allMatches(guiao).toList();
    expect(defs, hasLength(1), reason: 'a lista tem de estar definida uma só vez');
    final lista = defs.single.group(1)!;
    expect(lista, contains("'--dartrad-drive'"));
    expect(lista, contains("'gitCommit'"));
    expect(lista, contains("'DARTRAD_IDE_DRIVE_MOTOR'"), reason: 'a sentinela ideDriveSentinel de lib/ide/ide_drive.dart');
    expect(lista, isNot(contains('debugStart')), reason: 'é o nome do StudioController.debugStart, usado em release');
    expect(RegExp(r"foreach \(\$s in '").hasMatch(guiao), isFalse, reason: 'nenhuma segunda lista no ciclo');
    expect(guiao, contains('foreach (\$s in \$textosMotor)'));
  });

  test('+15: as descargas gravam-se com o nome da ferramenta (a página nunca mostra "flutter.zip")', () {
    for (final tecnico in ["'flutter.zip'", "'mingit.zip'", "'uv.zip'", "'python-setup.exe'", "'OllamaSetup.exe'", "'vs_BuildTools.exe'"]) {
      expect(iss, isNot(contains(tecnico)), reason: tecnico);
    }
    expect(iss, contains("'Flutter SDK {#FlutterVersion}.zip'"));
  });

  test('+15: o log do setup diz "já protegida", com acento (UTF-8 lido com UTF8Decode)', () {
    final ps = _ler(p.join('installer', 'proteger_pasta.ps1'));
    expect(ps, contains('já protegida'));
    expect(ps, contains('UTF8Encoding'));
    expect(_ler(p.join('installer', 'proteger_pasta.iss')), contains('UTF8Decode(Res)'));
  });

  test('+15: os requisitos dizem que os plugins pedem o Modo de programador e que o setup não o liga', () {
    expect(_ler(p.join('installer', 'requisitos.pt.txt')), allOf(contains('Modo de programador'), contains('não o liga')));
    expect(_ler(p.join('installer', 'requisitos.en.txt')), allOf(contains('Developer Mode'), contains('does not turn it on')));
  });

  test('+15: o tamanho nas Definições é o real de {app} (EstimatedSize próprio, sem o vsbuild)', () {
    final proc = RegExp(r'procedure WriteRealEstimatedSize;[\s\S]+?\nend;').firstMatch(iss);
    expect(proc, isNotNull, reason: 'falta o WriteRealEstimatedSize');
    final c = proc!.group(0)!;
    expect(c, contains("'Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{' + '{#AppGuid}' + '}_is1'"),
        reason: 'só a chave de desinstalação do próprio DartRAD');
    expect(c, contains('IsAdminInstallMode'), reason: 'o mesmo ramo do registo em que o Inno a criou');
    expect(c, contains('RegKeyExists'), reason: 'não cria a chave');
    expect(c, contains("RegWriteDWordValue(Root, Key, 'EstimatedSize'"));
    expect(c, contains('DirSize('), reason: 'mede {app}');
    expect(RegExp(r"Log\('Tamanho nas Defini").allMatches(c).length, greaterThanOrEqualTo(2),
        reason: 'regista no log o valor escrito e a falha');
    final passo = RegExp(r'procedure CurStepChanged[\s\S]+?\nend;').firstMatch(iss)!.group(0)!;
    expect(passo, contains('WriteRealEstimatedSize'));
    final dirSize = RegExp(r'function DirSize[\s\S]+?\nend;').firstMatch(iss)!.group(0)!;
    expect(dirSize, contains('FILE_ATTRIBUTE_REPARSE_POINT'), reason: 'não segue ligações');
  });

  test('16. o IDE abre maximizado', () {
    final janela = _ler(p.join('windows', 'runner', 'win32_window.cpp'));
    expect(janela, contains('ShowWindow(window_handle_, SW_SHOWMAXIMIZED)'));
    expect(janela, isNot(contains('SW_SHOWNORMAL')));
  });

  test('17. o instalador diz "IDE visual para apps Flutter" (pt e en)', () {
    final iss = _ler(p.join('installer', 'DartRAD.iss'));
    const ambas = 'IDE visual para apps Flutter / visual IDE for Flutter apps';
    expect(iss, contains('VersionInfoDescription={#AppName}: $ambas'));
    expect(iss, contains('AppComments={#AppName}: $ambas'));
    expect(iss, contains('pt.WelcomeLabel2=Vai instalar o [name/ver], IDE visual para apps Flutter,'));
    expect(iss, contains('en.WelcomeLabel2=This will install [name/ver], visual IDE for Flutter apps,'));
    expect(iss, isNot(contains('IDE visual para Flutter')));
  });

  test('18. o nome visível é DartRAD IDE; a pasta e o AppId ficam', () {
    final iss = _ler(p.join('installer', 'DartRAD.iss'));
    expect(iss, contains('#define AppName "DartRAD IDE"'));
    // m3-lancamento-8: instalação nova em ...\DartRAD IDE (literal); atualização fica na pasta anterior.
    expect(iss, contains('#ifdef SetupVerdadeiro\nDefaultDirName={sd}\\{#Suite}\\DartRAD IDE\n#else'));
    expect(iss, contains('\nUsePreviousAppDir=yes'));
    expect(RegExp(r'^DefaultDirName=', multiLine: true).allMatches(iss), hasLength(2));
    expect(iss, contains('#define AppExe "dartrad_studio.exe"'));
    expect(iss, contains('"DartRAD.Project"'));
    expect(iss, isNot(contains('{#AppDir}')));
    expect(iss, contains('#define AppGuid "0111CF2D-0D9E-4368-908D-2CF332DD2A80"'));
    expect(iss, contains('OutputBaseFilename=DartRAD_IDE_{#AppVersion}_setup'));
    expect(iss, contains(r'Name: "{group}\{#AppName}"'));
    expect(iss, contains(r'Type: files; Name: "{group}\{#AppNameAntigo}.lnk"'));
    final visiveis = iss.split('\n').where((l) => RegExp(r'^(pt|en)\.').hasMatch(l));
    expect(visiveis.where((l) => l.contains('DartRAD Studio')), isEmpty);
    for (final nome in ['requisitos.pt.txt', 'requisitos.en.txt']) {
      expect(_ler(p.join('installer', nome)), isNot(contains('DartRAD Studio')), reason: nome);
    }
    final compilar = _ler(p.join('installer', 'compilar_setup.ps1'));
    expect(compilar, contains(r'$nome = "DartRAD_IDE_${versao}_setup"'));
    final publicar = _ler(p.join('installer', 'publicar_1_0.ps1'));
    expect(publicar, contains('DartRAD_IDE_1.0.0_setup.exe'));
    expect(publicar, contains('só encontro o setup com o nome antigo'), reason: 'falha com o nome antigo');
    expect(publicar, contains("-like 'DartRAD_Studio_*'"));
    expect(publicar, isNot(contains(r'$setupAntigo:')), reason: r'no PowerShell "$x:" é um erro de sintaxe; usar ${x}');
    expect(publicar, contains('feito em {1:yyyy-MM-dd HH:mm}'), reason: 'mostra o nome e a data antes do sim');
    final verdadeiro = iss.indexOf('#define SetupVerdadeiro');
    final apagar = iss.indexOf('[InstallDelete]');
    expect(verdadeiro, greaterThan(0));
    expect(iss.substring(iss.indexOf('#ifndef AppName'), iss.indexOf('#define AppNameAntigo')), contains('#define SetupVerdadeiro'),
        reason: 'só no ramo por omissão: um setup de teste (-Definir AppName=...) não apaga os atalhos verdadeiros');
    expect(iss.substring(apagar - 30, apagar), contains('#ifdef SetupVerdadeiro'));
    final janela = _ler(p.join('windows', 'runner', 'main.cpp'));
    expect(janela, contains('window.Create(L"DartRAD IDE"'), reason: 'o título visível da janela é o nome novo');
    final classe = _ler(p.join('windows', 'runner', 'win32_window.cpp'));
    expect(classe, contains('kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW"'),
        reason: 'a classe da janela (o identificador) não muda com o nome visível');
  });

  test('19. a build do pubspec vai na VersionInfo do setup (1.0.3+20 dá 1.0.3.20); o nome do ficheiro fica sem ela', () {
    final iss = _ler(p.join('installer', 'DartRAD.iss'));
    final compilar = _ler(p.join('installer', 'compilar_setup.ps1'));
    final pubspec = _ler('pubspec.yaml');
    final dialogs = _ler(p.join('lib', 'ui', 'dialogs.dart'));
    expect(iss, contains('VersionInfoVersion={#AppVersion}.{#AppBuild}'));
    expect(iss, contains('#ifndef AppBuild'));
    expect(compilar, contains(r'"/DAppBuild=$buildPubspec"'));
    expect(compilar, contains(r'$nome = "DartRAD_IDE_${versao}_setup"'), reason: 'DartRAD_IDE_1.0.1_setup.exe, sem a build');
    final v = RegExp(r'^version:\s*([0-9.]+)\+([0-9]+)', multiLine: true).firstMatch(pubspec)!;
    expect(dialogs, contains("const kIdeVersion = '${v[1]}';"));
    expect(dialogs, contains('const kIdeBuild = ${v[2]};'));
    expect(iss, contains('#define AppVersion "${v[1]}"'));
  });

  test('20. deteção das ferramentas (1.0.2): Flutter por FLUTTER_ROOT e PATH lido dos ficheiros, VS com Windows SDK, página-resumo', () {
    final iss = _ler(p.join('installer', 'DartRAD.iss'));
    final codigo = iss.substring(iss.indexOf('[Code]'));
    // Flutter: FLUTTER_ROOT, a pasta-mãe do flutter.bat do PATH, a versão lida dos ficheiros.
    expect(codigo, contains("GetEnv('FLUTTER_ROOT')"));
    expect(codigo, contains("FileSearch('flutter.bat', GetEnv('PATH'))"));
    expect(codigo, contains(r"'bin\cache\flutter.version.json'"));
    expect(codigo, contains("'frameworkVersion'"));
    expect(codigo, contains("AddBackslash(Sdk) + 'version'"));
    // Nada do PATH se executa: o único Exec de deteção é o do vswhere do Visual Studio Installer.
    for (final linha in codigo.split('\n').where((l) => l.contains('Exec('))) {
      expect(linha.toLowerCase(), isNot(contains('flutter')), reason: linha);
    }
    expect(codigo, contains(r"{commonpf32}\Microsoft Visual Studio\Installer\vswhere.exe"));
    // Um Flutter que chega desmarca a componente; a versão de referência é a do setup.
    expect(codigo, contains("WizardSelectComponents('!flutter')"));
    expect(iss, contains('#define FlutterMinVersion FlutterVersion'));
    expect(iss, contains('pt.FlutterOk=Flutter encontrado em %1 (versão %2): não se descarrega.'));
    expect(iss, contains('en.FlutterOk=Flutter found in %1 (version %2): it will not be downloaded.'));
    // O caminho para o IDE, sem tocar no settings.json (Produto, bfabd4e0).
    expect(codigo, contains(r"ExpandConstant('{app}\flutter_encontrado.txt')"));
    expect(codigo, isNot(contains("settings.json'")), reason: 'nenhum caminho para o settings.json no código');
    // Visual Studio: C++ e um Windows SDK; sem eles não se descarregam as Build Tools.
    expect(codigo, contains(r"'SOFTWARE\Microsoft\Microsoft SDKs\Windows\v10.0', 'InstallationFolder'"));
    expect(codigo, contains("VSNoSdk: Note(CustomMessage('NameVS'), CustomMessage('VSNoSdk'))"));
    expect(codigo, contains("VSNoCpp: Note(CustomMessage('NameVS'), CustomMessage('VSNoCpp'))"));
    // A página-resumo e as descargas usam a mesma lista, e o modo de verificação regista-a.
    expect(codigo, contains('function UpdateReadyMemo('));
    expect('  BuildWants;'.allMatches(codigo).length, 3, reason: 'chamado no UpdateReadyMemo, no NextButtonClick e no PrepareToInstall');
    expect(codigo, contains("Log('MODO DE VERIFICAÇÃO, página-resumo:'"));
    for (final m in ['MemoFound', 'MemoDownload', 'MemoTotal', 'MemoNothing', 'MemoNotes', 'FlutterOld', 'FlutterNewer', 'VSNoSdk', 'VSNoCpp']) {
      expect(iss, contains('pt.$m='), reason: m);
      expect(iss, contains('en.$m='), reason: m);
    }
    final guiao = _ler(p.join('installer', 'testar_deteccao.ps1'));
    expect(guiao, contains('/VERIFICACAO'));
    expect(guiao, contains('EXECUTADO.txt'), reason: 'prova que o flutter.bat encontrado nunca corre');
    // LOW da Segurança (10/12): caminhos de rede não contam; o ficheiro sai com a desinstalação; o TEMP apaga-se com rd.
    expect(codigo, contains("if Copy(Dir, 1, 2) = '\\\\' then"));
    expect(guiao, contains('caminho de rede ignorado'));
    expect(iss, contains(r'Type: files; Name: "{app}\flutter_encontrado.txt"'));
    expect(guiao, contains('rd /s /q'));
    // O IDE da verificação não procura atualizações (nenhum pedido ao vbcsoftsuite.com), e o ambiente volta ao que era.
    final verif = _ler(p.join('installer', 'verificar_candidata.ps1'));
    final liga = verif.indexOf(r"$env:DARTRAD_SEM_ATUALIZACOES = '1'");
    expect(liga, greaterThan(0));
    expect(liga, lessThan(verif.indexOf("'dartrad_studio.exe') -PassThru")));
    expect(verif.indexOf(r'$env:DARTRAD_SEM_ATUALIZACOES = $semAtualizacoesUtilizador'), greaterThan(verif.indexOf('} finally {')));
    expect(guiao, isNot(contains('dartrad_studio.exe')), reason: 'o testar_deteccao não abre o IDE');
    expect(guiao, isNot(contains(r'Remove-Item -LiteralPath $raiz -Recurse')));
  });
}
