// Os construtores do Flutter (ListenableBuilder, LayoutBuilder, FutureBuilder, AnimatedBuilder):
// casos reduzidos do que ficava inteiro num TWidgetHost. Cada ecrã é uma forma que aparece no
// acervo (quase todas do compass_app). Antes de o importador os converter, cada um tem os seus
// testes de comportamento em test/comportamento/construtores_test.dart (correm no portão):
//   - refaz quando o que ele ouve muda (o Listenable avisa, o espaço muda, o Future resolve);
//   - não refaz quando nada muda.
// Os testes passam com o construtor num host (é o widget original) e têm de continuar a passar
// depois de convertido. Não é uma app: é só material de teste.
import 'package:flutter/material.dart';

/// Um "comando" como os do compass_app: corre, acaba (bem ou mal) e avisa quem o ouve.
class LoadCommand extends ChangeNotifier {
  bool running = false;
  bool error = false;
  bool completed = false;

  /// Se alguém o ouve (os testes veem por aqui se o ecrã, fechado, o largou).
  bool get listened => hasListeners;

  void start() {
    running = true;
    error = false;
    completed = false;
    notifyListeners();
  }

  void finish({bool ok = true}) {
    running = false;
    error = !ok;
    completed = ok;
    notifyListeners();
  }
}

/// O modelo de um ecrã de viagens. [reads] conta as vezes que o ecrã foi buscar as viagens: é
/// por aí que os testes veem se o ecrã se refez.
class TripsModel extends ChangeNotifier {
  final load = LoadCommand();
  final save = LoadCommand();
  final _trips = <String>[];
  String? selected;
  int reads = 0;

  bool get listened => hasListeners;

  List<String> get trips {
    reads++;
    return List.unmodifiable(_trips);
  }

  void add(String name) {
    _trips.add(name);
    notifyListeners();
  }

  void select(String? name) {
    selected = name;
    notifyListeners();
  }
}

// 1 ------------------------------------------------------------------------------------------
// compass_app, ActivitiesScreen e ResultsScreen: o de fora ouve o comando e, enquanto não
// acabou, mostra o estado dele; quando acabou devolve o `child`, que é outro ListenableBuilder
// (ouve o modelo).

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key, this.viewModel});

  /// (os testes dão o seu; sem ele o ecrã cria um)
  final TripsModel? viewModel;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  late final TripsModel _vm = widget.viewModel ?? TripsModel();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Viagens')),
      body: ListenableBuilder(
        listenable: _vm.load,
        builder: (context, child) {
          if (_vm.load.completed) {
            return child!;
          }
          return Column(
            children: [
              const Text('À espera das viagens'),
              if (_vm.load.running) const Text('A carregar'),
              if (_vm.load.error) FilledButton(onPressed: _vm.load.start, child: const Text('Tentar de novo')),
            ],
          );
        },
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) {
            return Column(
              children: [
                Text('${_vm.trips.length} viagens'),
                FilledButton(onPressed: () => _vm.add('Lisboa'), child: const Text('Juntar Lisboa')),
              ],
            );
          },
        ),
      ),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------
// compass_app, BookingScreen (o botão flutuante) e LoginScreen: o builder é uma expressão e o
// que muda com o modelo é um botão (ativo ou não) e o texto dele.

class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key, this.viewModel});
  final TripsModel? viewModel;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  late final TripsModel _vm = widget.viewModel ?? TripsModel();
  int _shared = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('Partilhas: $_shared'),
          ListenableBuilder(
            listenable: _vm,
            builder: (context, _) => FilledButton(
              onPressed: _vm.selected != null ? () => setState(() => _shared++) : null,
              child: Text(_vm.selected == null ? 'Escolhe uma viagem' : 'Partilhar ${_vm.selected}'),
            ),
          ),
          TextButton(onPressed: () => _vm.select('Porto'), child: const Text('Escolher Porto')),
        ],
      ),
    );
  }
}

// 3 ------------------------------------------------------------------------------------------
// compass_app, BookingScreen (o corpo): ouve DOIS comandos com Listenable.merge e escolhe o que
// mostra com returns antecipados.

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, this.viewModel});
  final TripsModel? viewModel;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  late final TripsModel _vm = widget.viewModel ?? TripsModel();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([_vm.save, _vm.load]),
        builder: (context, child) {
          if (_vm.save.running || _vm.load.running) {
            return const Center(child: Text('Um momento'));
          }
          if (_vm.save.error) {
            return Center(
              child: FilledButton(onPressed: _vm.save.start, child: const Text('Gravar outra vez')),
            );
          }
          return const Center(child: Text('Reserva pronta'));
        },
      ),
    );
  }
}

// 4 ------------------------------------------------------------------------------------------
// compass_app, BookingBody: o builder tem uma variável (`final x = modelo.x;`), sai cedo se ela
// for null e usa-a no resto.

class SelectedScreen extends StatefulWidget {
  const SelectedScreen({super.key, this.viewModel});
  final TripsModel? viewModel;

  @override
  State<SelectedScreen> createState() => _SelectedScreenState();
}

class _SelectedScreenState extends State<SelectedScreen> {
  late final TripsModel _vm = widget.viewModel ?? TripsModel();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          final trip = _vm.selected;
          if (trip == null) return const Text('Nenhuma viagem escolhida');
          return Column(
            children: [
              Text('Viagem: $trip'),
              Text('${trip.length} letras'),
              TextButton(onPressed: () => _vm.select(null), child: const Text('Limpar')),
            ],
          );
        },
      ),
    );
  }
}

// 5 ------------------------------------------------------------------------------------------
// Fica num TWidgetHost: o builder usa o `child` DENTRO de outro widget (não o devolve inteiro).

class FadedScreen extends StatefulWidget {
  const FadedScreen({super.key, this.viewModel});
  final TripsModel? viewModel;

  @override
  State<FadedScreen> createState() => _FadedScreenState();
}

class _FadedScreenState extends State<FadedScreen> {
  late final TripsModel _vm = widget.viewModel ?? TripsModel();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: _vm.load,
        builder: (context, child) => Opacity(opacity: _vm.load.running ? 0.4 : 1, child: child),
        child: const Text('Conteúdo que não muda'),
      ),
    );
  }
}

// 6 ------------------------------------------------------------------------------------------
// projeto real (`final settings = …; ListenableBuilder(listenable: settings, …)`): o listenable é
// uma variável do build(), que no OnCreate ainda não existe. O formulário liga-se a ele no
// _updateTexts, depois de a calcular.

class LocalListenableScreen extends StatefulWidget {
  const LocalListenableScreen({super.key, this.viewModel});
  final TripsModel? viewModel;

  @override
  State<LocalListenableScreen> createState() => _LocalListenableScreenState();
}

class _LocalListenableScreenState extends State<LocalListenableScreen> {
  late final TripsModel _vm = widget.viewModel ?? TripsModel();

  @override
  Widget build(BuildContext context) {
    final command = _vm.load;
    return Scaffold(
      body: ListenableBuilder(
        listenable: command,
        builder: (context, _) => Text(command.running ? 'A carregar' : 'Parado'),
      ),
    );
  }
}

// 7 ------------------------------------------------------------------------------------------
// compass_app, ResultsScreen: dentro do builder há um widget sem estado do próprio ficheiro que
// recebe o modelo (`_Grid(viewModel: …)`). No formulário vira um cartão em código, com chave: o
// modelo é sempre o mesmo objeto, por isso a chave leva também a contagem dos avisos.

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key, this.viewModel});
  final TripsModel? viewModel;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  late final TripsModel _vm = widget.viewModel ?? TripsModel();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) {
          return Column(
            children: [
              _TripsSummary(model: _vm),
              TextButton(onPressed: () => _vm.add('Faro'), child: const Text('Juntar Faro')),
            ],
          );
        },
      ),
    );
  }
}

class _TripsSummary extends StatelessWidget {
  const _TripsSummary({required this.model});
  final TripsModel model;

  @override
  Widget build(BuildContext context) {
    final trips = model.trips;
    return Text(trips.isEmpty ? 'Sem viagens' : 'Total: ${trips.length} (${trips.last})');
  }
}
