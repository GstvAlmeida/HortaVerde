import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/semente_service.dart';
import 'catalogos_screen.dart';
import 'colheitas_screen.dart';
import 'compostagem_screen.dart';
import 'entradas_screen.dart';
import 'ferramentas_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.client,
    this.acaoDaConta,
  });

  final SupabaseClient? client;
  final Widget? acaoDaConta;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indiceAtual = 0;

  late final List<Widget> _telas = [
    CatalogosScreen(
      sementeService: SementeService(client: widget.client),
      acaoDaConta: widget.acaoDaConta,
    ),
    EntradasScreen(acaoDaConta: widget.acaoDaConta),
    FerramentasScreen(acaoDaConta: widget.acaoDaConta),
    CompostagemScreen(acaoDaConta: widget.acaoDaConta),
    ColheitasScreen(acaoDaConta: widget.acaoDaConta),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _indiceAtual,
        children: _telas,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceAtual,
        onDestinationSelected: (index) => setState(() => _indiceAtual = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco),
            label: 'Catálogos',
          ),
          NavigationDestination(
            icon: Icon(Icons.input_outlined),
            selectedIcon: Icon(Icons.input),
            label: 'Entradas',
          ),
          NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(Icons.handyman),
            label: 'Ferramentas',
          ),
          NavigationDestination(
            icon: Icon(Icons.compost_outlined),
            selectedIcon: Icon(Icons.compost),
            label: 'Composto',
          ),
          NavigationDestination(
            icon: Icon(Icons.agriculture_outlined),
            selectedIcon: Icon(Icons.agriculture),
            label: 'Colheitas',
          ),
        ],
      ),
    );
  }
}