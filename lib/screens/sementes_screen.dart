import 'package:flutter/material.dart';

import '../models/semente.dart';
import '../services/semente_service.dart';

class SementesScreen extends StatefulWidget {
  const SementesScreen({super.key, this.service, this.acaoDaConta});

  final SementeService? service;
  final Widget? acaoDaConta;

  @override
  State<SementesScreen> createState() => _SementesScreenState();
}

class _SementesScreenState extends State<SementesScreen> {
  late final _service = widget.service ?? SementeService();
  late Future<List<Semente>> _sementes = _service.listar();

  void _recarregar() {
    setState(() {
      _sementes = _service.listar();
    });
  }

  Future<void> _abrirDialogo({Semente? semente, bool excluir = false}) async {
    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoSemente(
        service: _service,
        semente: semente,
        excluir: excluir,
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Sementes'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: 'Atualizar catálogo',
            onPressed: _recarregar,
            icon: const Icon(Icons.refresh),
          ),
          if (widget.acaoDaConta != null) widget.acaoDaConta!,
        ],
      ),
      body: FutureBuilder<List<Semente>>(
        future: _sementes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Não foi possível carregar as sementes.'),
                  TextButton(
                    onPressed: _recarregar,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            );
          }
          final sementes = snapshot.requireData;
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
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Editar ${semente.nome}',
                      onPressed: () => _abrirDialogo(semente: semente),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Excluir ${semente.nome}',
                      onPressed: () =>
                          _abrirDialogo(semente: semente, excluir: true),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Cadastrar semente',
        onPressed: () => _abrirDialogo(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DialogoSemente extends StatefulWidget {
  const _DialogoSemente({
    required this.service,
    required this.semente,
    required this.excluir,
  });

  final SementeService service;
  final Semente? semente;
  final bool excluir;

  @override
  State<_DialogoSemente> createState() => _DialogoSementeState();
}

class _DialogoSementeState extends State<_DialogoSemente> {
  final _form = GlobalKey<FormState>();
  late String _nome = widget.semente?.nome ?? '';
  late String _descricao = widget.semente?.descricao ?? '';
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar() async {
    if (_enviando) return;
    if (!widget.excluir && !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final semente = widget.semente;
    final nome = _nome.trim();
    final descricao = _descricao.trim().isEmpty ? null : _descricao.trim();
    try {
      if (widget.excluir) {
        await widget.service.remover(semente!.idSemente!);
      } else if (semente == null) {
        await widget.service.adicionar(
          Semente(nome: nome, descricao: descricao),
        );
      } else {
        await widget.service.atualizar(semente.idSemente!, nome, descricao);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = widget.excluir
            ? 'Não foi possível excluir. Tente novamente.'
            : 'Não foi possível salvar. Tente novamente.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final semente = widget.semente;
    final titulo = widget.excluir
        ? 'Excluir semente'
        : (semente == null ? 'Nova semente' : 'Editar semente');
    return PopScope(
      canPop: !_enviando,
      child: AlertDialog(
        scrollable: true,
        title: Text(titulo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.excluir)
              Text('Excluir “${semente!.nome}” do catálogo?')
            else
              Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: semente?.nome,
                      enabled: !_enviando,
                      decoration: const InputDecoration(labelText: 'Nome'),
                      onChanged: (value) => _nome = value,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Informe o nome da semente.'
                          : null,
                    ),
                    TextFormField(
                      initialValue: semente?.descricao,
                      enabled: !_enviando,
                      decoration: const InputDecoration(labelText: 'Descrição'),
                      onChanged: (value) => _descricao = value,
                    ),
                  ],
                ),
              ),
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _erro!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _enviando ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _enviando ? null : _confirmar,
            child: Text(widget.excluir ? 'Excluir' : 'Salvar'),
          ),
        ],
      ),
    );
  }
}
