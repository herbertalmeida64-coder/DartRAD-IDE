// A build da Microsoft Store (m6-plataformas-1-3-2): `flutter build windows --dart-define=DARTRAD_LOJA=true`,
// feita pelo installer\compilar_setup.ps1 -Loja. Na Store é ela que atualiza o IDE, e a certificação recusa
// um programa que se atualiza sozinho: a procura de atualizações própria não arranca e não aparece (nem
// ao abrir, nem no menu Ajuda, nem nas Opções, nem no primeiro uso). A build do setup Inno fica igual.

/// true só na build da Store.
const bool kBuildLoja = bool.fromEnvironment('DARTRAD_LOJA');

/// A procura de atualizações do próprio IDE (o estavel.json do site): ligada fora da Store.
const bool kAtualizacoesProprias = !kBuildLoja;
