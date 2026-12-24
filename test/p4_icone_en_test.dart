// P4 da 1.3 (#28, ícone da app): os AppIconError chegam às Mensagens dentro de «O ícone da app não
// mudou: {0}»; em inglês o trLinha traduz o motivo.
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('os erros do ícone da app têm inglês', () {
    ideLanguage.value = 'en';
    const casos = {
      'Não foi possível desenhar o ícone.': 'The icon could not be drawn.',
      'A imagem tem de estar neste computador (não numa pasta de rede).':
          'The image must be on this computer (not in a network folder).',
      r'A imagem não existe: C:\x.png': r'The image does not exist: C:\x.png',
      'A imagem tem mais de 8 MB.': 'The image is larger than 8 MB.',
      'A imagem tem de ser um PNG.': 'The image must be a PNG.',
      'A imagem PNG não se lê.': 'The PNG image cannot be read.',
      'A imagem tem de ser quadrada, de 48 a 4096 píxeis de lado.':
          'The image must be square, from 48 to 4096 pixels per side.',
      r'Fora da pasta do projeto: C:\p\a': r'Outside the project folder: C:\p\a',
      r'Uma pasta do caminho é um link: C:\p\l': r'A folder in the path is a link: C:\p\l',
      r'O ficheiro é um link: C:\p\f': r'The file is a link: C:\p\f',
      r'O caminho sai da pasta do projeto: C:\p\..\x': r'The path leaves the project folder: C:\p\..\x',
      'A cópia dos ícones de origem está estragada.': 'The copy of the original icons is damaged.',
    };
    casos.forEach((pt, en) => expect(trLinha(pt), en, reason: pt));
  });
}
