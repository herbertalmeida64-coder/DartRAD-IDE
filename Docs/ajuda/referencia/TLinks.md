# TLinks

Abrir links e partilhar (unidade opcional: url_launcher e share_plus).

Não se vê na app: põe um no formulário para o projeto levar a unidade de links (os pacotes url_launcher e share_plus e as `<queries>` do Android entram ao gravar). Em código, `openUrl` abre um endereço fora da app (navegador, telefone, email ou mapa) e `share` abre a folha de partilha do sistema. Os esquemas aceites estão em `Application.urlSchemes` (por omissão https, mailto, tel e geo; o http vai sem cifra e só serve para a rede local); os que correm código ou abrem ficheiros (javascript, file, data, intent…) nunca abrem. Nada lança exceções: `openUrl` devolve false se o endereço não serve ou não abriu, e `share` devolve um TShareResult (srShared, srDismissed quando a folha é fechada sem escolher, srOpened quando a plataforma não diz o que aconteceu, srFailed quando não abriu). O openUrl só valida o esquema: se o endereço vem de fora, confere também o anfitrião. Partilha só texto que o utilizador possa ver.

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **links** (`lib/rad/dartrad_links.dart`): ao gravar, o DartRAD acrescenta `url_launcher`, `share_plus` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `Links1` chama-se `links1`.

Palavras-chave: TLinks, Links, abrir link, abrir endereço, url, navegador, partilhar, compartilhar, share, telefone, email, mapa, url_launcher, share_plus.

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
Future<void> btnSiteClick(TComponent sender) async {
  if (!await links1.openUrl('https://exemplo.org/horarios')) {
    showSnackBar('Não foi possível abrir o endereço.');
  }
}

Future<void> btnPartilharClick(TComponent sender) async {
  final r = await links1.share('Culto de domingo às 10:30', subject: 'Igreja');
  if (!r.opened) showSnackBar('Não foi possível partilhar.');
}
```

