// O nome de cada projeto de um corpus (--corpus) no portão: o do flutter_packages tem 18 pastas
// "example", uma por pacote; com o nome da pasta, a terceira chocava com a segunda.
import 'package:flutter_test/flutter_test.dart';

import '../tool/portao.dart';

void main() {
  test('um projeto "example" leva o nome da pasta-pai', () {
    final taken = <String>{};
    String slug(String src) {
      final s = corpusSlug(src, taken);
      taken.add(s);
      return s;
    }

    expect(slug(r'C:\c\flutter_packages\packages\animations\example'), 'animations_example');
    expect(slug(r'C:\c\flutter_packages\packages\go_router\example'), 'go_router_example');
    expect(slug(r'C:\c\flutter_packages\packages\two_dimensional_scrollables\example'),
        'two_dimensional_scrollables_example');
    // (o pai também choca: dois pacotes animations de sítios diferentes, e um terceiro)
    expect(slug(r'C:\d\animations\example'), 'corpus_animations_example');
    expect(slug(r'C:\e\animations\example'), 'corpus_animations_example_2');
  });

  test('os nomes de sempre não mudam (as chaves do portao.json da base)', () {
    final taken = {'tenda', 'padroes'};
    expect(corpusSlug(r'C:\c\VGVentures_news_toolkit\flutter_news_example', taken), 'flutter_news_example');
    expect(corpusSlug(r'C:\c\immich-app_immich\mobile', taken), 'mobile');
    expect(corpusSlug(r'C:\c\flutter-team-archive_io_flip', taken), 'flutter_team_archive_io_flip');
    expect(corpusSlug(r'C:\c\outra\tenda', taken), 'corpus_tenda', reason: 'o choque com o banco, como antes');
  });
}
