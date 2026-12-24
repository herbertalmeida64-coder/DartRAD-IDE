// Casos reduzidos dos achados A, B e C de uma app real na ronda de 05/12/2026 (ecrã a 1280 px): um
// tamanho de 360 por omissão onde o original estica (A, B) ou deixa o filho com o tamanho
// próprio (B, C). Escritos de raiz com o mesmo feitio dos originais (não são código da app);
// os widgets "da app" estão em lib/widgets/largos.dart e lib/widgets/centrados.dart. Cada ecrã
// tem teste de comportamento em test/comportamento/larguras_tenda_test.dart, que o compara com
// o original a 1280 px:
//
//  A. LoginFieldsScreen (login dos líderes): dois campos de texto numa `Column` sem
//     `crossAxisAlignment`, dentro de uma lista com largura máxima. No Flutter um campo de
//     texto enche a coluna, alinhe ela os filhos como alinhar.
//  B. WideSectionsScreen (administração, Integrações): secções com título dentro de uma lista
//     com largura máxima; em cada linha, uma pílula de estado à direita (`trailing:`) e outra
//     por baixo do título (`Align(centerLeft)`), as duas com a largura do texto.
//  C. CenteredLogoScreen (Igreja): um widget da app com tamanho próprio dentro de um `Center`.
import 'package:flutter/material.dart';

import '../widgets/centrados.dart';
import '../widgets/largos.dart';

// A ------------------------------------------------------------------------------------------

class LoginFieldsScreen extends StatefulWidget {
  const LoginFieldsScreen({super.key});

  @override
  State<LoginFieldsScreen> createState() => _LoginFieldsScreenState();
}

class _LoginFieldsScreenState extends State<LoginFieldsScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CenteredList(
        padding: const EdgeInsets.all(20),
        maxWidth: 520,
        children: [
          const Text('Área dos líderes', textAlign: TextAlign.center),
          const SizedBox(height: 20),
          Form(
            child: Column(
              children: [
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Senha', border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: () {}, child: const Text('Entrar')),
        ],
      ),
    );
  }
}

// B ------------------------------------------------------------------------------------------

class _Service {
  const _Service(this.name, this.checked, this.state);

  final String name;
  final String checked;
  final String state;
}

class WideSectionsScreen extends StatelessWidget {
  const WideSectionsScreen({super.key});

  static const _services = [
    _Service('Correio', 'Visto às 10:00', 'ativo'),
    _Service('Avisos', 'Visto às 10:05', 'parado'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        child: WideList(
          children: [
            const Text('Estado dos serviços ligados ao painel.'),
            const SizedBox(height: 12),
            TitledSection(
              title: 'Integrações',
              children: [
                for (final s in _services)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: StatePill(label: s.state),
                        ),
                        Text(s.checked),
                      ],
                    ),
                    trailing: StatePill(label: 'ver ${s.name}'),
                  ),
              ],
            ),
            const TitledSection(
              title: 'Fila',
              children: [
                TextField(
                  decoration: InputDecoration(labelText: 'Filtro', border: OutlineInputBorder()),
                ),
                SizedBox(height: 8),
                Text('Fila vazia.'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// C ------------------------------------------------------------------------------------------

class CenteredLogoScreen extends StatelessWidget {
  const CenteredLogoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Center(child: RoundLogo(size: 150)),
          SizedBox(height: 8),
          Text('Igreja do Bairro', textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
