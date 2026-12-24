// Caso reduzido de uma barra de abas por baixo do título sem páginas no ecrã: a página muda pelo
// listener do controller (no original, pela rota). Achado do banco: o FormBooks do
// navigation_and_routing perdia a barra das abas inteira (os ícones e os rótulos: 12 textos em
// falta na medida).
import 'package:flutter/material.dart';

class RoutedTabsScreen extends StatefulWidget {
  const RoutedTabsScreen({super.key});

  @override
  State<RoutedTabsScreen> createState() => _RoutedTabsScreenState();
}

class _RoutedTabsScreenState extends State<RoutedTabsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  var _page = 'Página dos populares';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)..addListener(_changed);
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _changed() {
    setState(() => _page = ['Página dos populares', 'Página dos novos', 'Página de todos'][_tabController.index]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Livros'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Populares', icon: Icon(Icons.people)),
            Tab(text: 'Novos', icon: Icon(Icons.new_releases)),
            Tab(text: 'Todos', icon: Icon(Icons.list)),
          ],
        ),
      ),
      body: Center(child: Text(_page)),
    );
  }
}
