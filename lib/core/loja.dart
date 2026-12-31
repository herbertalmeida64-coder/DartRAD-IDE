// A build da Microsoft Store (m6-plataformas-1-3-2): `flutter build windows --dart-define=DARTRAD_LOJA=true`,
// feita pelo installer\compilar_setup.ps1 -Loja. Na Store é ela que atualiza o IDE, e a certificação recusa
// um programa que se atualiza sozinho: a procura de atualizações própria não arranca e não aparece (nem
// ao abrir, nem no menu Ajuda, nem nas Opções, nem no primeiro uso). A build do setup Inno fica igual.
//
// A build portátil (um só .exe, installer\compilar_portatil.ps1): `--dart-define=DARTRAD_PORTATIL=true`. A
// atualização do IDE corre o setup, que instalaria outra cópia: também fica desligada. As definições vão para
// a pasta que o arrancador indica (applyPortatilSettingsDir, no project_io.dart).

/// true só na build da Store.
const bool kBuildLoja = bool.fromEnvironment('DARTRAD_LOJA');

/// true só na build portátil.
const bool kBuildPortatil = bool.fromEnvironment('DARTRAD_PORTATIL');

/// A procura de atualizações do próprio IDE (o estavel.json do site): ligada só na build do setup.
const bool kAtualizacoesProprias = !kBuildLoja && !kBuildPortatil;
