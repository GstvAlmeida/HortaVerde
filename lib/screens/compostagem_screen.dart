import 'package:flutter/material.dart';

import '../models/compostagem.dart';
import '../services/compostagem_service.dart';

class CompostagemScreen extends StatefulWidget {
  const CompostagemScreen({super.key, this.acaoDaConta});

  final Widget? acaoDaConta;

  @override
  State<CompostagemScreen> createState() => _CompostagemScreenState();
}

class _CompostagemScreenState extends State<CompostagemScreen> {
  final _service = CompostagemService();
  late Future<List<Compostagem>> _lotes = _service.listar();

  void _recarregar() {
    setState(() {
      _lotes = _service.listar();
    });
  }

  Future<void> _novoLote() async {
    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoNovaCompostagem(service: _service),
    );
    if (alterou == true && mounted) _recarregar();
  }

  Future<void> _concluirLote(Compostagem lote) async {
    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoConcluirCompostagem(
        service: _service,
        compostagem: lote,
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  Future<void> _excluir(Compostagem lote) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir compostagem'),
        content: Text('Excluir o lote #${lote.idCompostagem}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await _service.remover(lote.idCompostagem!);
    if (mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compostagem'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: 'Atualizar lotes',
            onPressed: _recarregar,
            icon: const Icon(Icons.refresh),
          ),
          if (widget.acaoDaConta != null) widget.acaoDaConta!,
        ],
      ),
      body: FutureBuilder<List<Compostagem>>(
        future: _lotes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Não foi possível carregar a compostagem.'),
                  TextButton(
                    onPressed: _recarregar,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            );
          }
          final lista = snapshot.requireData;
          if (lista.isEmpty) {
            return const Center(child: Text('Nenhum lote de compostagem registrado.'));
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, index) {
              final c = lista[index];
              final pronta = c.status == 'pronta';
              return ListTile(
                leading: Icon(
                  pronta ? Icons.check_circle : Icons.autorenew,
                  color: pronta ? Colors.green : Colors.orange,
                ),
                title: Text('Lote #${c.idCompostagem} • ${c.pesoTotal} kg'),
                subtitle: Text(
                  'Início: ${c.dataInicio} • Status: ${c.status}'
                  '${c.dataPronta != null ? ' (${c.dataPronta})' : ''}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!pronta)
                      FilledButton.tonal(
                        onPressed: () => _concluirLote(c),
                        child: const Text('Concluir'),
                      ),
                    IconButton(
                      tooltip: 'Excluir lote',
                      onPressed: () => _excluir(c),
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
        tooltip: 'Iniciar lote de compostagem',
        onPressed: _novoLote,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DialogoNovaCompostagem extends StatefulWidget {
  const _DialogoNovaCompostagem({required this.service});

  final CompostagemService service;

  @override
  State<_DialogoNovaCompostagem> createState() => _DialogoNovaCompostagemState();
}

class _DialogoNovaCompostagemState extends State<_DialogoNovaCompostagem> {
  final _form = GlobalKey<FormState>();
  String _peso = '0';
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final peso = double.parse(_peso.trim().replaceAll(',', '.'));
    final hoje = DateTime.now().toIso8601String().split('T').first;
    try {
      await widget.service.adicionar(
        Compostagem(dataInicio: hoje, pesoTotal: peso),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível iniciar o lote.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_enviando,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Iniciar compostagem'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: _peso,
                enabled: !_enviando,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Peso inicial (kg)'),
                onChanged: (v) => _peso = v,
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null || n < 0) return 'Informe um peso >= 0.';
                  return null;
                },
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
        ),
        actions: [
          TextButton(
            onPressed: _enviando ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _enviando ? null : _confirmar,
            child: const Text('Iniciar'),
          ),
        ],
      ),
    );
  }
}

class _DialogoConcluirCompostagem extends StatefulWidget {
  const _DialogoConcluirCompostagem({
    required this.service,
    required this.compostagem,
  });

  final CompostagemService service;
  final Compostagem compostagem;

  @override
  State<_DialogoConcluirCompostagem> createState() =>
      _DialogoConcluirCompostagemState();
}

class _DialogoConcluirCompostagemState extends State<_DialogoConcluirCompostagem> {
  final _form = GlobalKey<FormState>();
  late String _peso = widget.compostagem.pesoTotal.toString();
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final pesoFinal = double.parse(_peso.trim().replaceAll(',', '.'));
    try {
      await widget.service.concluir(widget.compostagem.idCompostagem!, pesoFinal);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível concluir o lote.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_enviando,
      child: AlertDialog(
        scrollable: true,
        title: Text('Concluir lote #${widget.compostagem.idCompostagem}'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: _peso,
                enabled: !_enviando,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Peso final pronto (kg)'),
                onChanged: (v) => _peso = v,
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null || n < 0) return 'Informe um peso >= 0.';
                  return null;
                },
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
        ),
        actions: [
          TextButton(
            onPressed: _enviando ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _enviando ? null : _confirmar,
            child: const Text('Concluir'),
          ),
        ],
      ),
    );
  }
}