import 'package:flutter/material.dart';

import '../models/entrada_muda.dart';
import '../models/entrada_semente.dart';
import '../services/entrada_muda_service.dart';
import '../services/entrada_semente_service.dart';
import '../services/muda_service.dart';
import '../services/semente_service.dart';

typedef _OpcaoItem = ({int id, String nome});

const _medidasExatas = ['g', 'kg', 'un', 'ml', 'L'];
const _medidasCaseiras = ['pacote', 'maço', 'colher', 'copo', 'punhado', 'caixa', 'balde'];

class EntradasScreen extends StatelessWidget {
  const EntradasScreen({super.key, this.acaoDaConta});

  final Widget? acaoDaConta;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Estoque: Sementes e Mudas'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          actions: [
            ?acaoDaConta,
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Sementes'),
              Tab(text: 'Mudas'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _AbaEntrada(isSemente: true),
            _AbaEntrada(isSemente: false),
          ],
        ),
      ),
    );
  }
}

class _RegistroEntrada {
  const _RegistroEntrada({
    required this.idEntrada,
    required this.nomeItem,
    required this.quantidadeEntrada,
    required this.quantidadeDisponivel,
    required this.unidadeMedida,
    required this.dataEntrada,
  });

  final int idEntrada;
  final String nomeItem;
  final double quantidadeEntrada;
  final double quantidadeDisponivel;
  final String unidadeMedida;
  final String dataEntrada;
}

class _AbaEntrada extends StatefulWidget {
  const _AbaEntrada({required this.isSemente});

  final bool isSemente;

  @override
  State<_AbaEntrada> createState() => _AbaEntradaState();
}

class _AbaEntradaState extends State<_AbaEntrada> {
  final _entradaSementeSrv = EntradaSementeService();
  final _entradaMudaSrv = EntradaMudaService();
  late Future<List<_RegistroEntrada>> _entradas = _listar();

  Future<List<_RegistroEntrada>> _listar() async {
    if (widget.isSemente) {
      final lista = await _entradaSementeSrv.listar();
      return lista
          .map((e) => _RegistroEntrada(
                idEntrada: e.idEntrada!,
                nomeItem: e.nomeSemente ?? 'Semente #${e.idSemente}',
                quantidadeEntrada: e.quantidadeEntrada,
                quantidadeDisponivel: e.quantidadeDisponivel,
                unidadeMedida: e.unidadeMedida,
                dataEntrada: e.dataEntrada,
              ))
          .toList();
    }
    final lista = await _entradaMudaSrv.listar();
    return lista
        .map((e) => _RegistroEntrada(
              idEntrada: e.idEntrada!,
              nomeItem: e.nomeMuda ?? 'Muda #${e.idMuda}',
              quantidadeEntrada: e.quantidadeEntrada,
              quantidadeDisponivel: e.quantidadeDisponivel,
              unidadeMedida: e.unidadeMedida,
              dataEntrada: e.dataEntrada,
            ))
        .toList();
  }

  void _recarregar() {
    setState(() {
      _entradas = _listar();
    });
  }

  Future<void> _novaEntrada() async {
    final List<_OpcaoItem> opcoes = widget.isSemente
        ? (await SementeService().listar())
            .map((e) => (id: e.idSemente!, nome: e.nome))
            .toList()
        : (await MudaService().listar())
            .map((e) => (id: e.idMuda!, nome: e.nome))
            .toList();

    if (!mounted) return;
    if (opcoes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isSemente
                ? 'Cadastre ao menos uma semente no Catálogo primeiro.'
                : 'Cadastre ao menos uma muda no Catálogo primeiro.',
          ),
        ),
      );
      return;
    }

    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoNovaEntrada(
        isSemente: widget.isSemente,
        opcoes: opcoes,
        onSalvar: (idItem, qtd, unidade, data) async {
          if (widget.isSemente) {
            await _entradaSementeSrv.adicionar(
              EntradaSemente(
                idSemente: idItem,
                quantidadeEntrada: qtd,
                quantidadeDisponivel: qtd,
                unidadeMedida: unidade,
                dataEntrada: data,
              ),
            );
          } else {
            await _entradaMudaSrv.adicionar(
              EntradaMuda(
                idMuda: idItem,
                quantidadeEntrada: qtd,
                quantidadeDisponivel: qtd,
                unidadeMedida: unidade,
                dataEntrada: data,
              ),
            );
          }
        },
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  Future<void> _ajustarSaldo(_RegistroEntrada item) async {
    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoSaldoEntrada(
        item: item,
        onAtualizar: (novoSaldo) async {
          if (widget.isSemente) {
            await _entradaSementeSrv.atualizarDisponivel(
              item.idEntrada,
              novoSaldo,
            );
          } else {
            await _entradaMudaSrv.atualizarDisponivel(
              item.idEntrada,
              novoSaldo,
            );
          }
        },
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  Future<void> _excluir(_RegistroEntrada item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir entrada'),
        content: Text('Excluir o registro de entrada de “${item.nomeItem}”?'),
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
    if (widget.isSemente) {
      await _entradaSementeSrv.remover(item.idEntrada);
    } else {
      await _entradaMudaSrv.remover(item.idEntrada);
    }
    if (mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<_RegistroEntrada>>(
        future: _entradas,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Não foi possível carregar o estoque.'),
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
            return const Center(child: Text('Nenhum item registrado no estoque.'));
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, index) {
              final item = lista[index];
              return ListTile(
                leading: const Icon(Icons.inventory_2_outlined, color: Colors.green),
                title: Text(item.nomeItem),
                subtitle: Text(
                  'Disponível: ${item.quantidadeDisponivel} / ${item.quantidadeEntrada} ${item.unidadeMedida}\n'
                  'Entrada no estoque: ${item.dataEntrada}',
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Atualizar quantidade disponível',
                      onPressed: () => _ajustarSaldo(item),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Excluir registro',
                      onPressed: () => _excluir(item),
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
        tooltip: 'Registrar entrada no estoque',
        onPressed: _novaEntrada,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DialogoNovaEntrada extends StatefulWidget {
  const _DialogoNovaEntrada({
    required this.isSemente,
    required this.opcoes,
    required this.onSalvar,
  });

  final bool isSemente;
  final List<_OpcaoItem> opcoes;
  final Future<void> Function(
    int idItem,
    double qtd,
    String unidade,
    String data,
  ) onSalvar;

  @override
  State<_DialogoNovaEntrada> createState() => _DialogoNovaEntradaState();
}

class _DialogoNovaEntradaState extends State<_DialogoNovaEntrada> {
  final _form = GlobalKey<FormState>();
  final _unidadeCtrl = TextEditingController(text: 'g');
  late int _idItem = widget.opcoes.first.id;
  String _qtd = '';
  late String _dataEntrada = DateTime.now().toIso8601String().split('T').first;
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _unidadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _selecionarData() async {
    final inicial = DateTime.tryParse(_dataEntrada) ?? DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (escolhida != null && mounted) {
      setState(() {
        _dataEntrada = escolhida.toIso8601String().split('T').first;
      });
    }
  }

  Future<void> _confirmar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final qtd = double.parse(_qtd.trim().replaceAll(',', '.'));
    try {
      await widget.onSalvar(
        _idItem,
        qtd,
        _unidadeCtrl.text.trim(),
        _dataEntrada.trim(),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível registrar a entrada.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final unidadeAtual = _unidadeCtrl.text.trim();
    return PopScope(
      canPop: !_enviando,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          widget.isSemente ? 'Entrada de semente' : 'Entrada de muda',
        ),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _idItem,
                decoration: InputDecoration(
                  labelText: widget.isSemente ? 'Semente' : 'Muda',
                ),
                items: widget.opcoes
                    .map((o) => DropdownMenuItem<int>(
                          value: o.id,
                          child: Text(o.nome),
                        ))
                    .toList(),
                onChanged: _enviando ? null : (v) => _idItem = v!,
              ),
              TextFormField(
                enabled: !_enviando,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantidade'),
                onChanged: (v) => _qtd = v,
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null || n <= 0) return 'Informe uma quantidade maior que zero.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _unidadeCtrl,
                enabled: !_enviando,
                decoration: const InputDecoration(
                  labelText: 'Medida exata ou caseira',
                  hintText: 'Ex.: g, kg, pacote, maço, colher, copo',
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Informe a medida.' : null,
              ),
              const SizedBox(height: 8),
              const Text('Exatas:', style: TextStyle(fontSize: 12)),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _medidasExatas
                    .map((m) => ChoiceChip(
                          label: Text(m),
                          selected: unidadeAtual == m,
                          onSelected: _enviando
                              ? null
                              : (_) => setState(() => _unidadeCtrl.text = m),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 6),
              const Text('Caseiras:', style: TextStyle(fontSize: 12)),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _medidasCaseiras
                    .map((m) => ChoiceChip(
                          label: Text(m),
                          selected: unidadeAtual == m,
                          onSelected: _enviando
                              ? null
                              : (_) => setState(() => _unidadeCtrl.text = m),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text('Data de entrada: $_dataEntrada')),
                  TextButton.icon(
                    onPressed: _enviando ? null : _selecionarData,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: const Text('Alterar'),
                  ),
                ],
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
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}

class _DialogoSaldoEntrada extends StatefulWidget {
  const _DialogoSaldoEntrada({
    required this.item,
    required this.onAtualizar,
  });

  final _RegistroEntrada item;
  final Future<void> Function(double novoSaldo) onAtualizar;

  @override
  State<_DialogoSaldoEntrada> createState() => _DialogoSaldoEntradaState();
}

class _DialogoSaldoEntradaState extends State<_DialogoSaldoEntrada> {
  final _form = GlobalKey<FormState>();
  late String _saldo = widget.item.quantidadeDisponivel.toString();
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final novoSaldo = double.parse(_saldo.trim().replaceAll(',', '.'));
    try {
      await widget.onAtualizar(novoSaldo);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível atualizar o saldo.';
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
        title: Text('Saldo: ${widget.item.nomeItem}'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: _saldo,
                enabled: !_enviando,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Disponível no estoque (${widget.item.unidadeMedida})',
                ),
                onChanged: (v) => _saldo = v,
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null || n < 0) return 'Informe um valor maior ou igual a zero.';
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
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}