// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: JANELA (TWindowTitle).
// Só entra nos projetos que usam o componente: ao gravar, o DartRAD copia este
// ficheiro e o dartrad_window_win.dart para lib/rad/ e acrescenta o pacote ffi
// (Dart puro, sem plugin nativo) ao pubspec.yaml.
// =============================================================================
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'dartrad.dart';
// No Windows o título muda-se pela API do sistema (dartrad_window_win.dart, com
// dart:ffi). Onde não há dart:ffi (a web), a importação cai neste mesmo ficheiro,
// na função de reserva radSetNativeWindowTitle aqui em baixo, e o projeto compila.
import 'dartrad_window.dart' if (dart.library.ffi) 'dartrad_window_win.dart' as native;

/// Reserva para as plataformas sem dart:ffi: não faz nada.
bool radSetNativeWindowTitle(String title) => false;

/// Para os testes: recebe os títulos em vez de os mandar ao sistema.
@visibleForTesting
void Function(String title)? radWindowTitleSink;

/// Manda [title] ao sistema: a janela no Windows; o separador do navegador na web e a
/// lista de aplicações recentes no Android, pelo mesmo caminho do Flutter.
void radApplyWindowTitle(String title) {
  final sink = radWindowTitleSink;
  if (sink != null) return sink(title);
  SystemChrome.setApplicationSwitcherDescription(ApplicationSwitcherDescription(label: title));
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    try {
      native.radSetNativeWindowTitle(title);
    } catch (_) {
      // Sem a janela (ou sem o user32) o título fica como estava: não é motivo para a app parar.
    }
  }
}

/// Mantém o título da janela do sistema igual ao Caption do formulário onde está
/// (ou ao [title], se o preencheres): muda quando o Caption muda em código e quando
/// a língua muda (CaptionKey). Não visual. Põe-se no formulário principal.
///
/// Com vários formulários abertos que tenham um TWindowTitle, manda o que abriu por
/// último; quando esse fecha, volta o título do anterior.
class TWindowTitle extends TComponent {
  @override
  String get className => 'TWindowTitle';

  /// Título fixo. '' (o habitual) = o Caption do formulário.
  String get title => getProp('title', '');
  set title(String v) => putProp('title', v);

  /// Os TWindowTitle dos formulários abertos, pela ordem em que abriram.
  static final List<TWindowTitle> _open = [];

  /// O último título mandado ao sistema.
  static String? _shown;

  TForm? _form;

  /// O título que este componente quer na janela.
  String get text {
    final t = title;
    return t.isNotEmpty ? t : _form?.caption ?? '';
  }

  @override
  void loaded() {
    TComponent? c = parent;
    while (c != null && c is! TForm) {
      c = c.parent;
    }
    _form = c as TForm?;
    _form?.addListener(_sync);
    addListener(_sync);
    Application.changes.addListener(_afterFrame);
    _open
      ..remove(this)
      ..add(this);
    _sync();
    // O OnCreate corre a seguir e pode mudar o que o Caption dá sem avisar (por ex. ligar
    // o Application.translate): depois do primeiro desenho vê-se outra vez.
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void destroying() {
    _form?.removeListener(_sync);
    removeListener(_sync);
    Application.changes.removeListener(_afterFrame);
    _form = null;
    _open.remove(this);
    if (_open.isEmpty) {
      _shown = null;
    } else {
      _open.last._sync();
    }
  }

  @override
  void localeChanged() => _sync();

  bool get _current => _open.isNotEmpty && identical(_open.last, this);

  void _sync() {
    if (!_current) return;
    final t = text;
    if (t.isEmpty || t == _shown) return;
    _shown = t;
    radApplyWindowTitle(t);
  }

  /// O tema ou a língua mudaram e a aplicação redesenhou-se: na web, o Flutter volta a
  /// pôr o título da aplicação no separador; depois do desenho repõe-se o nosso.
  void _afterFrame() {
    if (!kIsWeb) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_current || text.isEmpty) return;
      _shown = text;
      radApplyWindowTitle(text);
    });
  }
}
