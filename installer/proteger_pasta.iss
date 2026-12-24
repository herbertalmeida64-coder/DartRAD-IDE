; Proteção da pasta de instalação (achado H3 da revisão de segurança 1.0).
; Incluído pelo DartRAD.iss e pelo setup de teste da segurança; precisa do #define Suite, do AppGuid e das
; línguas "pt" e "en". Chamado no início do PrepareToInstall, antes de qualquer ficheiro ser copiado.

[Files]
; Só para o setup (não é instalado): limita o acesso à pasta de instalação.
Source: "proteger_pasta.ps1"; Flags: dontcopy

[CustomMessages]
pt.ProtectOwner=A pasta %1 já existe e pertence a outra conta do Windows (%2).%n%nEscolhe outra pasta, noutro sítio do disco. Por segurança, o setup não instala numa pasta de outra conta: essa conta poderia trocar os programas instalados.%n%nSe achas que esta já não serve a ninguém, fala primeiro com quem a criou: pode ter ficheiros dessa pessoa.
en.ProtectOwner=The folder %1 already exists and belongs to another Windows account (%2).%n%nChoose another folder, somewhere else on the disk. For safety, setup does not install into another account's folder: that account could replace the installed programs.%n%nIf you think nobody needs this one any more, talk to whoever created it first: it may have files of theirs.
pt.ProtectFailed=Não foi possível limitar o acesso à pasta %1 à tua conta, ao SYSTEM e aos Administradores (%2). A instalação foi cancelada para não deixar a pasta aberta a outras contas deste PC.
en.ProtectFailed=Could not limit access to the folder %1 to your account, SYSTEM and Administrators (%2). Setup was cancelled so the folder is not left open to other accounts on this PC.

pt.ProtectTitle=A proteger a pasta de instalação
en.ProtectTitle=Protecting the installation folder
pt.ProtectSub=Só a tua conta, o SYSTEM e os Administradores vão poder mudar os programas instalados.
en.ProtectSub=Only your account, SYSTEM and Administrators will be able to change the installed programs.
pt.ProtectNow=A limitar o acesso a %1 (numa pasta já instalada pode levar um minuto)...
en.ProtectNow=Limiting access to %1 (in a folder already installed this can take a minute)...

[Code]
{ As pastas a proteger. Instalação dentro da pasta da suite (C:\VBC SoftSuite): a da suite inteira,
  onde ficam o programa, o Flutter, o Git e o LaLa. Noutra pasta escolhida por quem instala: a do
  programa e a <mãe>\LaLa, onde o setup põe o LaLa e onde o IDE o procura (mesmo sem o componente
  LaLa: assim ninguém lá põe outro). Nunca a pasta-mãe escolhida, que pode ter outras coisas. }
function ProtectedInstallDirs: TArrayOfString;
var
  Parent: String;
begin
  Parent := RemoveBackslashUnlessRoot(ExtractFileDir(ExpandConstant('{app}')));
  if CompareText(ExtractFileName(Parent), '{#Suite}') = 0 then
  begin
    SetArrayLength(Result, 1);
    Result[0] := Parent;
  end else
  begin
    SetArrayLength(Result, 2);
    Result[0] := RemoveBackslashUnlessRoot(ExpandConstant('{app}'));
    Result[1] := AddBackslash(Parent) + 'LaLa';
  end;
end;

{ m3-lancamento-25: há uma instalação nossa completa nesta pasta? A chave de desinstalação só se escreve depois de copiar os
  ficheiros: uma primeira instalação recusada ou cortada a meio não a tem. }
function InstalacaoNossaCompleta: Boolean;
var
  S: String;
begin
  Result := RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{' + '{#AppGuid}' + '}_is1',
    'Inno Setup: App Path', S)
    and (CompareText(RemoveBackslashUnlessRoot(S), RemoveBackslashUnlessRoot(ExpandConstant('{app}'))) = 0);
end;

{ Protege uma pasta. Devolve '' se correu bem, ou a mensagem que cancela a instalação. }
function ProtectOneDir(const Dir: String): String;
var
  Script, OutFile, Detail, Extra: String;
  Res: AnsiString;
  Code: Integer;
begin
  Result := '';
  Script := ExpandConstant('{tmp}\proteger_pasta.ps1');
  OutFile := ExpandConstant('{tmp}\proteger_pasta.txt');
  DeleteFile(OutFile);
  Detail := '';
  Extra := '';
  if InstalacaoNossaCompleta then Extra := ' -InstalacaoCompleta';
  if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
       '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + Script + '" -Pasta "' + Dir +
       '" -Saida "' + OutFile + '"' + Extra, '', SW_HIDE, ewWaitUntilTerminated, Code) then
  begin
    Result := FmtMessage(CustomMessage('ProtectFailed'), [Dir, 'PowerShell: ' + SysErrorMessage(Code)]);
    Log('Proteção da pasta: ' + Result);
    Exit;
  end;
  if LoadStringFromFile(OutFile, Res) then Detail := Trim(UTF8Decode(Res));
  Log('Proteção da pasta ' + Dir + ' (código ' + IntToStr(Code) + '): ' + Detail);
  if Code = 2 then
    Result := FmtMessage(CustomMessage('ProtectOwner'), [Dir, Detail])
  else if Code <> 0 then
  begin
    if Detail = '' then Detail := 'PowerShell: ' + IntToStr(Code);
    Result := FmtMessage(CustomMessage('ProtectFailed'), [Dir, Detail]);
  end;
end;

{ Devolve '' se as pastas ficaram protegidas, ou a mensagem que cancela a instalação. }
function ProtectInstallDir: String;
var
  Page: TOutputProgressWizardPage;
  Dirs: TArrayOfString;
  I: Integer;
begin
  Result := '';
  ExtractTemporaryFile('proteger_pasta.ps1');
  Dirs := ProtectedInstallDirs;
  { Mostra o que está a fazer: numa pasta com milhares de ficheiros pode levar quase um minuto. }
  Page := CreateOutputProgressPage(CustomMessage('ProtectTitle'), CustomMessage('ProtectSub'));
  Page.Show;
  try
    for I := 0 to GetArrayLength(Dirs) - 1 do
    begin
      Page.SetText(FmtMessage(CustomMessage('ProtectNow'), [Dirs[I]]), '');
      Page.SetProgress(I, GetArrayLength(Dirs));
      Result := ProtectOneDir(Dirs[I]);
      if Result <> '' then Exit;
    end;
    Page.SetProgress(GetArrayLength(Dirs), GetArrayLength(Dirs));
  finally
    Page.Hide;
  end;
end;
