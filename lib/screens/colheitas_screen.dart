import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/colheita.dart';
import '../models/item_colheita.dart';
import '../models/planta.dart';
import '../services/colheita_service.dart';
import '../services/planta_service.dart';

class ColheitasScreen extends StatefulWidget {
  const ColheitasScreen({super.key, this.acaoDaConta});

  final Widget? acaoDaConta;

  @override
  State<ColheitasScreen> createState() => _ColheitasScreenState();
}

class _ColheitasScreenState extends State<ColheitasScreen> {
  final _service = ColheitaService();
  final _supabase = Supabase.instance.client;
  late Future<List<Colheita>> _colheitas = _service.listar();

  void _recarregar() {
    setState(() {
      _colheitas = _service.listar();
    });
  }

  Future<void> _novaColheita() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    final plantas = await PlantaService().listar();

    if (!mounted) return;
    if (plantas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cadastre ao menos 1 planta no Catálogo primeiro.'),
        ),
      );
      return;
    }

    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoNovaColheita(
        service: _service,
        userId: userId,
        plantas: plantas,
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  Future<void> _validarColheita(Colheita colheita) async {
    final validadorId = _supabase.auth.currentUser?.id;
    if (validadorId == null) return;

    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoValidarColheita(
        service: _service,
        colheita: colheita,
        validadorId: validadorId,
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  Future<void> _excluir(Colheita colheita) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir colheita'),
        content: Text(
          'Excluir a colheita #${colheita.idColheita} e todos os seus itens?',
        ),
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
    await _service.remover(colheita.idColheita!);
    if (mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    final meuId = _supabase.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Colheitas'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: 'Atualizar colheitas',
            onPressed: _recarregar,
            icon: const Icon(Icons.refresh),
          ),
          if (widget.acaoDaConta != null) widget.acaoDaConta!,
        ],
      ),
      body: FutureBuilder<List<Colheita>>(
        future: _colheitas,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Não foi possível carregar as colheitas.'),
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
            return const Center(child: Text('Nenhuma colheita registrada.'));
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, index) {
              final c = lista[index];
              final resumoItens = c.itens.isEmpty
                  ? 'Sem itens'
                  : c.itens
                      .map((it) =>
                          '${it.nomePlanta ?? 'Planta #${it.idPlanta}'}: ${it.quantidade} ${it.unidadeMedida}')
                      .join(', ');
              final autorTexto = c.idUsuario == meuId
                  ? 'Você'
                  : '${c.idUsuario.substring(0, 8)}...';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text('Colheita #${c.idColheita} • ${c.dataColheita}'),
                  subtitle: Text(
                    'Responsável: $autorTexto\n'
                    'Itens: $resumoItens\n'
                    'Status: ${c.statusValidacao}',
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (c.statusValidacao == 'pendente')
                        FilledButton.tonal(
                          onPressed: () => _validarColheita(c),
                          child: const Text('Validar'),
                        )
                      else
                        Icon(
                          c.statusValidacao == 'aprovada'
                              ? Icons.verified
                              : Icons.cancel,
                          color: c.statusValidacao == 'aprovada'
                              ? Colors.green
                              : Colors.red,
                        ),
                      IconButton(
                        tooltip: 'Excluir colheita',
                        onPressed: () => _excluir(c),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Registrar colheita',
        onPressed: _novaColheita,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DialogoNovaColheita extends StatefulWidget {
  const _DialogoNovaColheita({
    required this.service,
    required this.userId,
    required this.plantas,
  });

  final ColheitaService service;
  final String userId;
  final List<Planta> plantas;

  @override
  State<_DialogoNovaColheita> createState() => _DialogoNovaColheitaState();
}

class _DialogoNovaColheitaState extends State<_DialogoNovaColheita> {
  final _form = GlobalKey<FormState>();
  late int _idPlanta = widget.plantas.first.idPlanta!;
  String _qtd = '';
  String _unidade = 'kg';
  String _observacao = '';
  final List<ItemColheita> _itensAdicionados = [];
  bool _enviando = false;
  String? _erro;

  void _adicionarItemLista() {
    if (!_form.currentState!.validate()) return;
    final qtd = double.parse(_qtd.trim().replaceAll(',', '.'));
    final planta = widget.plantas.firstWhere((p) => p.idPlanta == _idPlanta);
    setState(() {
      _itensAdicionados.add(
        ItemColheita(
          idPlanta: _idPlanta,
          nomePlanta: planta.nome,
          quantidade: qtd,
          unidadeMedida: _unidade.trim(),
        ),
      );
      _erro = null;
    });
  }

  Future<void> _confirmar() async {
    if (_enviando) return;
    final itens = List<ItemColheita>.from(_itensAdicionados);
    if (itens.isEmpty) {
      if (!_form.currentState!.validate()) return;
      final qtd = double.parse(_qtd.trim().replaceAll(',', '.'));
      itens.add(
        ItemColheita(
          idPlanta: _idPlanta,
          quantidade: qtd,
          unidadeMedida: _unidade.trim(),
        ),
      );
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final hoje = DateTime.now().toIso8601String().split('T').first;
    try {
      await widget.service.registrarColheita(
        colheita: Colheita(
          idUsuario: widget.userId,
          dataColheita: hoje,
          observacao: _observacao.trim().isEmpty ? null : _observacao.trim(),
        ),
        itens: itens,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível registrar a colheita.';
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
        title: const Text('Registrar colheita'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                enabled: !_enviando,
                decoration: const InputDecoration(labelText: 'Observação (opcional)'),
                onChanged: (v) => _observacao = v,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _idPlanta,
                decoration: const InputDecoration(labelText: 'Planta colhida'),
                items: widget.plantas
                    .map((p) => DropdownMenuItem<int>(
                          value: p.idPlanta!,
                          child: Text(p.nome),
                        ))
                    .toList(),
                onChanged: _enviando ? null : (v) => _idPlanta = v!,
              ),
              TextFormField(
                enabled: !_enviando,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantidade'),
                onChanged: (v) => _qtd = v,
                validator: (v) {
                  if (_itensAdicionados.isNotEmpty && (v ?? '').trim().isEmpty) {
                    return null;
                  }
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null || n <= 0) return 'Informe uma quantidade > 0.';
                  return null;
                },
              ),
              TextFormField(
                initialValue: _unidade,
                enabled: !_enviando,
                decoration: const InputDecoration(labelText: 'Unidade (kg, maço, un)'),
                onChanged: (v) => _unidade = v,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Informe a unidade.' : null,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _enviando ? null : _adicionarItemLista,
                icon: const Icon(Icons.add),
                label: const Text('Incluir item na lista'),
              ),
              if (_itensAdicionados.isNotEmpty) ...[
                const SizedBox(height: 8),
                ..._itensAdicionados.asMap().entries.map(
                      (entry) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${entry.value.nomePlanta}: ${entry.value.quantidade} ${entry.value.unidadeMedida}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: _enviando
                              ? null
                              : () => setState(
                                    () => _itensAdicionados.removeAt(entry.key),
                                  ),
                        ),
                      ),
                    ),
              ],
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
            child: const Text('Salvar colheita'),
          ),
        ],
      ),
    );
  }
}

class _DialogoValidarColheita extends StatefulWidget {
  const _DialogoValidarColheita({
    required this.service,
    required this.colheita,
    required this.validadorId,
  });

  final ColheitaService service;
  final Colheita colheita;
  final String validadorId;

  @override
  State<_DialogoValidarColheita> createState() => _DialogoValidarColheitaState();
}

class _DialogoValidarColheitaState extends State<_DialogoValidarColheita> {
  String _status = 'aprovada';
  String _observacao = '';
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar() async {
    if (_enviando) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await widget.service.validar(
        idColheita: widget.colheita.idColheita!,
        idValidador: widget.validadorId,
        statusValidacao: _status,
        observacaoValidacao: _observacao.trim().isEmpty ? null : _observacao.trim(),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível registrar a validação.';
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
        title: Text('Validar colheita #${widget.colheita.idColheita}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Decisão'),
              items: const [
                DropdownMenuItem(value: 'aprovada', child: Text('Aprovada')),
                DropdownMenuItem(value: 'rejeitada', child: Text('Rejeitada')),
              ],
              onChanged: _enviando ? null : (v) => _status = v!,
            ),
            TextFormField(
              enabled: !_enviando,
              decoration: const InputDecoration(labelText: 'Observação da validação'),
              onChanged: (v) => _observacao = v,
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
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }
}