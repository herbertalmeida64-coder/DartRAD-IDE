// Casos reduzidos do texto dos campos que se perdia.
//
// Achados do banco (m1-candidata-1):
// - a Ligação de outra app real: `late final _url = TextEditingController(text:
//   widget.settings.value.baseUrl)`. O campo abria vazio (só o texto fixo passava).
// - o dynamic_theme: `decoration: textFieldDecoration(context, 'Enter your API key')`, uma função
//   da app que devolve o InputDecoration. A dica perdia-se.
//
// 1: o controller começa com o valor de um parâmetro.
// 2: a decoração vem de uma função de outro ficheiro, com a dica por parâmetro.
import 'package:flutter/material.dart';

import '../widgets/decoracao.dart';

/// 1. O campo abre com o nome que o ecrã recebe.
class ControllerTextScreen extends StatefulWidget {
  const ControllerTextScreen({super.key, this.name = 'Ana'});
  final String name;

  @override
  State<ControllerTextScreen> createState() => _ControllerTextScreenState();
}

class _ControllerTextScreenState extends State<ControllerTextScreen> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ligação')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nome')),
      ),
    );
  }
}

/// 3. O botão de limpar no fim do campo é um widget do ficheiro (o _ClearButton do
/// material_3_demo): perdia-se.
class ClearButtonScreen extends StatefulWidget {
  const ClearButtonScreen({super.key});

  @override
  State<ClearButtonScreen> createState() => _ClearButtonScreenState();
}

class _ClearButtonScreenState extends State<ClearButtonScreen> {
  final _text = TextEditingController(text: 'Apagar isto');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _text,
          decoration: InputDecoration(suffixIcon: _ClearButton(controller: _text)),
        ),
      ),
    );
  }
}

class _ClearButton extends StatelessWidget {
  const _ClearButton({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) =>
      IconButton(icon: const Icon(Icons.clear), onPressed: () => controller.clear());
}

/// 2. A dica vem da função da app que faz a decoração.
class DecoratedFieldScreen extends StatelessWidget {
  const DecoratedFieldScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chave')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(decoration: fieldDecoration('Escreve a chave')),
      ),
    );
  }
}
