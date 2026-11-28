import 'package:flutter/material.dart';
import '../models/semente.dart';
import '../services/semente_service.dart';

class SementesScreen extends StatefulWidget {
  const SementesScreen({super.key});

  @override
  State<SementesScreen> createState() => _SementesScreenState();
}

class _SementesScreenState extends State<SementesScreen> {
  final _service = SementeService();
  late Future<List<Semente>> _sementesFuture;

  @override
  void initState() {
    super.initState();
    _carregarSementes();
  }

  void _carregarSementes() {
    setState(() {
      _sementesFuture = _service.listar();
    });
  }

  Future<void> _abrirDialogoCadastro() async {
    final nomeController = TextEditingController();
    final descController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nova Semente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomeController,
              decoration: const InputDecoration(labelText: 'Nome (ex: Alface)'),
            ),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Descrição'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (nomeController.text.trim().isEmpty) return;

              await _service.adicionar(
                Semente(
                  nome: nomeController.text.trim(),
                  descricao: descController.text.trim(),
                ),
              );

              if (context.mounted) Navigator.pop(context);
              _carregarSementes();
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Sementes'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: FutureBuilder<List<Semente>>(
        future: _sementesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Erro ao carregar: ${snapshot.error}'));
          }

          final sementes = snapshot.data ?? [];

          if (sementes.isEmpty) {
            return const Center(child: Text('Nenhuma semente cadastrada.'));
          }

          return ListView.builder(
            itemCount: sementes.length,
            itemBuilder: (context, index) {
              final semente = sementes[index];
              return ListTile(
                leading: const Icon(Icons.eco, color: Colors.green),
                title: Text(semente.nome),
                subtitle: Text(semente.descricao ?? 'Sem descrição'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () async {
                    await _service.remover(semente.idSemente!);
                    _carregarSementes();
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _abrirDialogoCadastro,
        child: const Icon(Icons.add),
      ),
    );
  }
}