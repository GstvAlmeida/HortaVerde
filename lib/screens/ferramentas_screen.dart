import 'package:flutter/material.dart';

import '../models/ferramenta.dart';
import '../services/ferramenta_service.dart';

class FerramentasScreen extends StatefulWidget {
  const FerramentasScreen({super.key, this.acaoDaConta});

  final Widget? acaoDaConta;

  @override
  State<FerramentasScreen> createState() => _FerramentasScreenState();
}

class _FerramentasScreenState extends State<FerramentasScreen> {
  final _service = FerramentaService();
  late Future<List<Ferramenta>> _ferramentas = _service.listar();

  void _recarregar() {
    setState(() {
      _ferramentas = _service.listar();
    });
  }

  Future<void> _ajustarFaltante(Ferramenta ferramenta, int delta) async {
    final novoFaltante = (ferramenta.quantidadeFaltante + delta)
        .clamp(0, ferramenta.quantidadeTotal);
    if (novoFaltante == ferramenta.quantidadeFaltante) return;
    await _service.atualizarFaltante(ferramenta.idFerramenta!, novoFaltante);
    if (mounted) _recarregar();
  }

  Future<void> _abrirDialogo({Ferramenta? ferramenta, bool excluir = false}) async {
    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoFerramenta(
        service: _service,
        ferramenta: ferramenta,
        excluir: excluir,
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ferramentas (Faltantes)'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: 'Atualizar lista',
            onPressed: _recarregar,
            icon: const Icon(Icons.refresh),
          ),
          if (widget.acaoDaConta != null) widget.acaoDaConta!,
        ],
      ),
      body: FutureBuilder<List<Ferramenta>>(
        future: _ferramentas,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Não foi possível carregar as ferramentas.'),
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
            return const Center(child: Text('Nenhuma ferramenta cadastrada.'));
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, index) {
              final f = lista[index];
              final presentes = (f.quantidadeTotal - f.quantidadeFaltante)
                  .clamp(0, f.quantidadeTotal);
              return ListTile(
                leading: Icon(
                  Icons.handyman,
                  color: f.quantidadeFaltante > 0 ? Colors.orange : Colors.green,
                ),
                title: Text(f.nome),
                subtitle: Text(
                  'Faltantes: ${f.quantidadeFaltante} de ${f.quantidadeTotal} '
                  '(Presentes: $presentes)'
                  '${f.descricao != null && f.descricao!.isNotEmpty ? '\n${f.descricao}' : ''}',
                ),
                isThreeLine: f.descricao != null && f.descricao!.isNotEmpty,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Diminuir faltante',
                      onPressed: f.quantidadeFaltante > 0
                          ? () => _ajustarFaltante(f, -1)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    IconButton(
                      tooltip: 'Aumentar faltante',
                      onPressed: f.quantidadeFaltante < f.quantidadeTotal
                          ? () => _ajustarFaltante(f, 1)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    IconButton(
                      tooltip: 'Editar quantidades e dados',
                      onPressed: () => _abrirDialogo(ferramenta: f),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Excluir ferramenta',
                      onPressed: () => _abrirDialogo(ferramenta: f, excluir: true),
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
        tooltip: 'Cadastrar ferramenta',
        onPressed: () => _abrirDialogo(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DialogoFerramenta extends StatefulWidget {
  const _DialogoFerramenta({
    required this.service,
    required this.ferramenta,
    required this.excluir,
  });

  final FerramentaService service;
  final Ferramenta? ferramenta;
  final bool excluir;

  @override
  State<_DialogoFerramenta> createState() => _DialogoFerramentaState();
}

class _DialogoFerramentaState extends State<_DialogoFerramenta> {
  final _form = GlobalKey<FormState>();
  late String _nome = widget.ferramenta?.nome ?? '';
  late String _descricao = widget.ferramenta?.descricao ?? '';
  late String _total = (widget.ferramenta?.quantidadeTotal ?? 1).toString();
  late String _faltante = (widget.ferramenta?.quantidadeFaltante ?? 0).toString();
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar() async {
    if (_enviando) return;
    if (!widget.excluir && !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final item = widget.ferramenta;
    try {
      if (widget.excluir) {
        await widget.service.remover(item!.idFerramenta!);
      } else {
        final dados = Ferramenta(
          idFerramenta: item?.idFerramenta,
          nome: _nome.trim(),
          descricao: _descricao.trim().isEmpty ? null : _descricao.trim(),
          quantidadeTotal: int.parse(_total.trim()),
          quantidadeFaltante: int.parse(_faltante.trim()),
        );
        if (item == null) {
          await widget.service.adicionar(dados);
        } else {
          await widget.service.atualizar(dados);
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = widget.excluir
            ? 'Não foi possível excluir a ferramenta.'
            : 'Não foi possível salvar a ferramenta.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.ferramenta;
    final titulo = widget.excluir
        ? 'Excluir ferramenta'
        : (item == null ? 'Nova ferramenta' : 'Editar ferramenta');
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
              Text('Excluir “${item!.nome}” do controle?')
            else
              Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: item?.nome,
                      enabled: !_enviando,
                      decoration: const InputDecoration(labelText: 'Nome / Tipo'),
                      onChanged: (v) => _nome = v,
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Informe o nome.' : null,
                    ),
                    TextFormField(
                      initialValue: item?.descricao,
                      enabled: !_enviando,
                      decoration: const InputDecoration(labelText: 'Observação (opcional)'),
                      onChanged: (v) => _descricao = v,
                    ),
                    TextFormField(
                      initialValue: _faltante,
                      enabled: !_enviando,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantidade faltante'),
                      onChanged: (v) => _faltante = v,
                      validator: (v) {
                        final falt = int.tryParse((v ?? '').trim());
                        final tot = int.tryParse(_total.trim()) ?? 0;
                        if (falt == null || falt < 0) return 'Informe um inteiro >= 0.';
                        if (falt > tot) return 'Não pode ser maior que o total.';
                        return null;
                      },
                    ),
                    TextFormField(
                      initialValue: _total,
                      enabled: !_enviando,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantidade total'),
                      onChanged: (v) => _total = v,
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 0) return 'Informe um inteiro >= 0.';
                        return null;
                      },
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