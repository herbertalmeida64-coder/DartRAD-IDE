// O AnimatedBuilder: casos reduzidos das formas que aparecem no acervo. Antes de o importador
// lhe mexer, cada um tem os seus testes de comportamento em
// test/comportamento/construtores_animated_test.dart (correm no portão):
//   - refaz quando o que ele ouve avisa; não refaz quando nada muda; fechado, larga-o.
// Há dois usos muito diferentes do mesmo widget:
//   - a ouvir um ValueNotifier ou um ChangeNotifier (dynamic_theme): é um ListenableBuilder com
//     outro nome (o AnimatedBuilder é mais antigo) e converte-se como ele;
//   - a ouvir uma animação a sério (animations, material_3_demo, platform_design): avisa a cada
//     quadro, e isso fica num host.
// Não é uma app: é só material de teste.
import 'package:flutter/material.dart';

/// Um ValueNotifier que diz se alguém o ouve e conta as vezes que lhe leram o valor (é por aí
/// que os testes veem se o ecrã se refez e se, fechado, o largou).
class Watched<T> extends ValueNotifier<T> {
  Watched(super.value);

  int reads = 0;
  bool get listened => hasListeners;

  @override
  T get value {
    reads++;
    return super.value;
  }
}

// 1 ------------------------------------------------------------------------------------------
// dynamic_theme, o botão de enviar: ouve um ValueNotifier<bool> e escolhe com um return
// antecipado entre "à espera" e o botão.

class SendScreen extends StatefulWidget {
  const SendScreen({super.key, this.loading});

  /// (os testes dão o seu; sem ele o ecrã cria um)
  final Watched<bool>? loading;

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  late final Watched<bool> _loading = widget.loading ?? Watched<bool>(false);
  int _sent = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('Enviadas: $_sent'),
          AnimatedBuilder(
            animation: _loading,
            builder: (context, _) {
              if (_loading.value) {
                return const Text('A enviar');
              }
              return TextButton(onPressed: () => setState(() => _sent++), child: const Text('Enviar'));
            },
          ),
        ],
      ),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------
// dynamic_theme, o ecrã das mensagens: o AnimatedBuilder é a raiz do build(), ouve a lista e o
// builder tem uma variável.

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, this.messages});
  final Watched<List<String>>? messages;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  late final Watched<List<String>> _messages = widget.messages ?? Watched<List<String>>(<String>[]);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _messages,
      builder: (context, child) {
        final reversed = _messages.value.reversed.toList();
        return Scaffold(
          appBar: AppBar(title: const Text('Mensagens')),
          body: reversed.isEmpty
              ? const Center(child: Text('Sem mensagens'))
              : Column(children: [Text('Última: ${reversed.first}'), Text('${reversed.length} mensagens')]),
        );
      },
    );
  }
}

// 3 ------------------------------------------------------------------------------------------
// dynamic_theme, a aplicação: ouve vários ValueNotifier juntos com Listenable.merge.

class StyleScreen extends StatefulWidget {
  const StyleScreen({super.key, this.size, this.bold});
  final Watched<int>? size;
  final Watched<bool>? bold;

  @override
  State<StyleScreen> createState() => _StyleScreenState();
}

class _StyleScreenState extends State<StyleScreen> {
  late final Watched<int> _size = widget.size ?? Watched<int>(12);
  late final Watched<bool> _bold = widget.bold ?? Watched<bool>(false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_size, _bold]),
        builder: (context, _) => Text('Tamanho ${_size.value}${_bold.value ? ', negrito' : ''}'),
      ),
    );
  }
}

// 4 ------------------------------------------------------------------------------------------
// animations: uma animação a sério (um AnimationController), com o `child` dentro do que o
// builder devolve. Avisa a cada quadro: fica num host, como está.

class PulseScreen extends StatefulWidget {
  const PulseScreen({super.key});

  @override
  State<PulseScreen> createState() => _PulseScreenState();
}

class _PulseScreenState extends State<PulseScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Opacity(opacity: 0.5 + _controller.value / 2, child: child);
          },
          child: TextButton(onPressed: () => _controller.forward(from: 0), child: const Text('Pulsar')),
        ),
      ),
    );
  }
}
