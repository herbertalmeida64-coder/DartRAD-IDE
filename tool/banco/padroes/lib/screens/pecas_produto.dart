// Casos reduzidos das peças que o Produto juntou a 05/12/2026 (TIconButton.InTitleBar,
// TEdit.PrefixIcon/SuffixIcon/OnSuffixClick/PasswordToggle, TListTile.OnTrailingClick, Margin).
// Escritos de raiz; cada um é um padrão que o banco tinha e o importador perdia:
//
//  1. ActionsScreen: botões de ícone nas `actions` da AppBar (ficavam de fora, com uma nota).
//  2. FieldIconsScreen: um ícone no início de um campo, um botão de limpar no fim de outro e o
//     olho de uma palavra-passe (os dois primeiros perdiam-se; o olho ficava numa nota).
//  3. FavoriteTileScreen: um ListTile com um botão de favorito à direita, cujo ícone depende do
//     estado (a linha ficava de TFlowPanel).
//  4. CardsScreen: dois Card seguidos numa lista, com os 4 px de margem do Flutter à volta de
//     cada um (ficavam encostados).
import 'package:flutter/material.dart';

// 1 ------------------------------------------------------------------------------------------

class ActionsScreen extends StatefulWidget {
  const ActionsScreen({super.key});

  @override
  State<ActionsScreen> createState() => _ActionsScreenState();
}

class _ActionsScreenState extends State<ActionsScreen> {
  String _last = 'nenhuma';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ações'),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () => setState(() => _last = 'procurar')),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Definições',
            onPressed: () => setState(() => _last = 'definições'),
          ),
        ],
      ),
      body: Text('Última: $_last'),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------

class FieldIconsScreen extends StatefulWidget {
  const FieldIconsScreen({super.key});

  @override
  State<FieldIconsScreen> createState() => _FieldIconsScreenState();
}

class _FieldIconsScreenState extends State<FieldIconsScreen> {
  final _name = TextEditingController(text: 'Ana');
  bool _hide = true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TextField(
            decoration: InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Procurar'),
          ),
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: 'Nome',
              suffixIcon: IconButton(icon: const Icon(Icons.clear), onPressed: () => _name.clear()),
            ),
          ),
          TextField(
            obscureText: _hide,
            decoration: InputDecoration(
              labelText: 'Senha',
              suffixIcon: IconButton(
                icon: const Icon(Icons.visibility),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
          const Text('Fim dos campos'),
        ],
      ),
    );
  }
}

// 3 ------------------------------------------------------------------------------------------

class FavoriteTileScreen extends StatefulWidget {
  const FavoriteTileScreen({super.key});

  @override
  State<FavoriteTileScreen> createState() => _FavoriteTileScreenState();
}

class _FavoriteTileScreenState extends State<FavoriteTileScreen> {
  bool _favorite = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: [
          ListTile(
            title: const Text('Hino 12'),
            trailing: IconButton(
              icon: _favorite ? const Icon(Icons.favorite) : const Icon(Icons.favorite_border),
              onPressed: () => setState(() => _favorite = !_favorite),
            ),
          ),
          Text(_favorite ? 'Favorito: sim' : 'Favorito: não'),
        ],
      ),
    );
  }
}

// 4 ------------------------------------------------------------------------------------------

class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: const [
          Card(
            child: Padding(padding: EdgeInsets.all(16), child: Text('Primeiro cartão')),
          ),
          Card(
            child: Padding(padding: EdgeInsets.all(16), child: Text('Segundo cartão')),
          ),
          Text('Fim dos cartões'),
        ],
      ),
    );
  }
}

// 5 ------------------------------------------------------------------------------------------
//
// ToggleIconScreen: botões de ícone cujo ícone depende do estado (`Icon(c ? a : b)` e
// `c ? Icon(a) : Icon(b)`, este dentro de um Tooltip), e uma dica que também depende dele. O
// TIconButton ficava sem ícone e sem dica.

class ToggleIconScreen extends StatefulWidget {
  const ToggleIconScreen({super.key});

  @override
  State<ToggleIconScreen> createState() => _ToggleIconScreenState();
}

class _ToggleIconScreenState extends State<ToggleIconScreen> {
  bool _table = false;
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    // (a Row numa Column que estica, como numa página: uma Row sozinha no body enche a altura no
    // convertido, e numa Column ao centro encolhe e vai para o meio; no Flutter fica em cima e
    // com a largura toda. Achados à parte, do layout)
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: _table ? 'Ver gráfico' : 'Ver tabela',
                icon: Icon(_table ? Icons.bar_chart : Icons.table_rows),
                onPressed: () => setState(() => _table = !_table),
              ),
              Tooltip(
                message: 'Trocar o tema',
                child: IconButton(
                  icon: _dark ? const Icon(Icons.dark_mode) : const Icon(Icons.light_mode),
                  onPressed: () => setState(() => _dark = !_dark),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
