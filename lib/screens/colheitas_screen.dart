import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/colheita.dart';
import '../models/item_colheita.dart';
import '../models/planta.dart';
import '../services/colheita_service.dart';
import '../services/planta_service.dart';

const _unidadesColheita = ['g', 'kg', 'maço', 'un', 'caixa', 'balde'];

const _partesPlanta = [
  'folha',
  'fruto',
  'flor',
  'raiz',
  'rizoma',
  'grão',
  'semente',
  'galho',
];

const _destinosColheita = [
  'consumo próprio',
  'distribuição no mutirão',
  'laboratório DNUT',
  'pesquisa',
  'teste de receita',
  'horta doméstica',
  'horta institucional',
  'demonstração',
];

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
          'Excluir a colheita #${colheita.idColheita} e seus itens?',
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
          ?widget.acaoDaConta,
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
            return const Center(child: Text('Nenhuma colheita informada ainda.'));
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
              final statusTexto = c.statusValidacao == 'pendente'
                  ? 'Aguardando validação'
                  : c.statusValidacao;
              final obsTexto =
                  (c.observacao != null && c.observacao!.trim().isNotEmpty)
                      ? '\n${c.observacao!.trim()}'
                      : '';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text('Colheita #${c.idColheita} • ${c.dataColheita}'),
                  subtitle: Text(
                    'Informado por: $autorTexto\n'
                    'Itens: $resumoItens'
                    '$obsTexto\n'
                    'Validação: $statusTexto',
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
        tooltip: 'Informar colheita',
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
  final _unidadeCtrl = TextEditingController(text: 'g');
  final _parteCtrl = TextEditingController(text: _partesPlanta.first);
  final _destinoCtrl = TextEditingController(text: _destinosColheita.first);
  late int _idPlanta = widget.plantas.first.idPlanta!;
  String _qtd = '';
  String _observacao = '';
  final List<ItemColheita> _itensAdicionados = [];
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _unidadeCtrl.dispose();
    _parteCtrl.dispose();
    _destinoCtrl.dispose();
    super.dispose();
  }

  String _montarObservacaoCompleta() {
    final partes = <String>[];
    final parte = _parteCtrl.text.trim();
    final destino = _destinoCtrl.text.trim();
    if (parte.isNotEmpty) partes.add('Parte: $parte');
    if (destino.isNotEmpty) partes.add('Destino: $destino');
    if (_observacao.trim().isNotEmpty) partes.add('Obs: ${_observacao.trim()}');
    return partes.join(' | ');
  }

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
          unidadeMedida: _unidadeCtrl.text.trim(),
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
          unidadeMedida: _unidadeCtrl.text.trim(),
        ),
      );
    }
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final hoje = DateTime.now().toIso8601String().split('T').first;
    final obsCompleta = _montarObservacaoCompleta();
    try {
      await widget.service.registrarColheita(
        colheita: Colheita(
          idUsuario: widget.userId,
          dataColheita: hoje,
          observacao: obsCompleta.isEmpty ? null : obsCompleta,
          statusValidacao: 'pendente',
        ),
        itens: itens,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível enviar as informações da colheita.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final unidadeAtual = _unidadeCtrl.text.trim();
    final parteAtual = _parteCtrl.text.trim();
    final destinoAtual = _destinoCtrl.text.trim();

    return PopScope(
      canPop: !_enviando,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Informar colheita'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'O registro ficará pendente até passar por validação.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: _idPlanta,
                decoration: const InputDecoration(labelText: 'Planta / espécie'),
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
                decoration: const InputDecoration(labelText: 'Quantidade / peso'),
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
              const SizedBox(height: 8),
              TextFormField(
                controller: _unidadeCtrl,
                enabled: !_enviando,
                decoration: const InputDecoration(labelText: 'Unidade (g, kg, maço, un)'),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Informe a unidade.' : null,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _unidadesColheita
                    .map((m) => ChoiceChip(
                          label: Text(m),
                          selected: unidadeAtual == m,
                          onSelected: _enviando
                              ? null
                              : (_) => setState(() => _unidadeCtrl.text = m),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _parteCtrl,
                enabled: !_enviando,
                decoration: const InputDecoration(labelText: 'Parte da planta'),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Informe a parte da planta.' : null,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _partesPlanta
                    .map((p) => ChoiceChip(
                          label: Text(p),
                          selected: parteAtual == p,
                          onSelected: _enviando
                              ? null
                              : (_) => setState(() => _parteCtrl.text = p),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _destinoCtrl,
                enabled: !_enviando,
                decoration: const InputDecoration(labelText: 'Destino da colheita'),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Informe o destino.' : null,
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _destinosColheita
                    .map((d) => ChoiceChip(
                          label: Text(d),
                          selected: destinoAtual == d,
                          onSelected: _enviando
                              ? null
                              : (_) => setState(() => _destinoCtrl.text = d),
                        ))
                    .toList(),
              ),
              TextFormField(
                enabled: !_enviando,
                decoration: const InputDecoration(labelText: 'Observação (opcional)'),
                onChanged: (v) => _observacao = v,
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
            child: const Text('Enviar para validação'),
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
    final baseObs = (widget.colheita.observacao ?? '').trim();
    final obsValidacao = _observacao.trim().isEmpty
        ? null
        : (baseObs.isEmpty
            ? 'Validação: ${_observacao.trim()}'
            : '$baseObs || Validação: ${_observacao.trim()}');
    try {
      await widget.service.validar(
        idColheita: widget.colheita.idColheita!,
        idValidador: widget.validadorId,
        statusValidacao: _status,
        observacaoValidacao: obsValidacao,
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.colheita.observacao != null &&
                widget.colheita.observacao!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  widget.colheita.observacao!.trim(),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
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