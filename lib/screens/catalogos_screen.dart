import 'package:flutter/material.dart';

import '../models/muda.dart';
import '../models/planta.dart';
import '../models/semente.dart';
import '../services/muda_service.dart';
import '../services/planta_service.dart';
import '../services/semente_service.dart';

class CatalogosScreen extends StatelessWidget {
  const CatalogosScreen({
    super.key,
    this.sementeService,
    this.acaoDaConta,
  });

  final SementeService? sementeService;
  final Widget? acaoDaConta;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Catálogos da Horta'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          actions: [
            if (acaoDaConta != null) acaoDaConta!,
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Sementes'),
              Tab(text: 'Mudas'),
              Tab(text: 'Plantas'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AbaCatalogo(
              tipo: 'Semente',
              sementeService: sementeService ?? SementeService(),
            ),
            _AbaCatalogo(
              tipo: 'Muda',
              mudaService: MudaService(),
            ),
            _AbaCatalogo(
              tipo: 'Planta',
              plantaService: PlantaService(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemCatalogo {
  const _ItemCatalogo({
    required this.id,
    required this.nome,
    this.descricao,
  });

  final int id;
  final String nome;
  final String? descricao;
}

class _AbaCatalogo extends StatefulWidget {
  const _AbaCatalogo({
    required this.tipo,
    this.sementeService,
    this.mudaService,
    this.plantaService,
  });

  final String tipo;
  final SementeService? sementeService;
  final MudaService? mudaService;
  final PlantaService? plantaService;

  @override
  State<_AbaCatalogo> createState() => _AbaCatalogoState();
}

class _AbaCatalogoState extends State<_AbaCatalogo> {
  late Future<List<_ItemCatalogo>> _itens = _listar();

  Future<List<_ItemCatalogo>> _listar() async {
    if (widget.tipo == 'Semente') {
      final lista = await widget.sementeService!.listar();
      return lista
          .map((e) => _ItemCatalogo(
                id: e.idSemente!,
                nome: e.nome,
                descricao: e.descricao,
              ))
          .toList();
    }
    if (widget.tipo == 'Muda') {
      final lista = await widget.mudaService!.listar();
      return lista
          .map((e) => _ItemCatalogo(
                id: e.idMuda!,
                nome: e.nome,
                descricao: e.descricao,
              ))
          .toList();
    }
    final lista = await widget.plantaService!.listar();
    return lista
        .map((e) => _ItemCatalogo(
              id: e.idPlanta!,
              nome: e.nome,
              descricao: e.descricao,
            ))
        .toList();
  }

  void _recarregar() {
    setState(() {
      _itens = _listar();
    });
  }

  Future<void> _abrirDialogo({_ItemCatalogo? item, bool excluir = false}) async {
    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoCatalogo(
        tipo: widget.tipo,
        item: item,
        excluir: excluir,
        onSalvar: (nome, descricao) async {
          if (widget.tipo == 'Semente') {
            if (item == null) {
              await widget.sementeService!
                  .adicionar(Semente(nome: nome, descricao: descricao));
            } else {
              await widget.sementeService!.atualizar(item.id, nome, descricao);
            }
          } else if (widget.tipo == 'Muda') {
            if (item == null) {
              await widget.mudaService!
                  .adicionar(Muda(nome: nome, descricao: descricao));
            } else {
              await widget.mudaService!.atualizar(item.id, nome, descricao);
            }
          } else {
            if (item == null) {
              await widget.plantaService!
                  .adicionar(Planta(nome: nome, descricao: descricao));
            } else {
              await widget.plantaService!.atualizar(item.id, nome, descricao);
            }
          }
        },
        onExcluir: () async {
          if (widget.tipo == 'Semente') {
            await widget.sementeService!.remover(item!.id);
          } else if (widget.tipo == 'Muda') {
            await widget.mudaService!.remover(item!.id);
          } else {
            await widget.plantaService!.remover(item!.id);
          }
        },
      ),
    );
    if (alterou == true && mounted) _recarregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<_ItemCatalogo>>(
        future: _itens,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Não foi possível carregar ${widget.tipo.toLowerCase()}s.'),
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
            return Center(
              child: Text('Nenhum registro em ${widget.tipo.toLowerCase()}.'),
            );
          }
          return ListView.builder(
            itemCount: lista.length,
            itemBuilder: (context, index) {
              final item = lista[index];
              return ListTile(
                leading: const Icon(Icons.eco, color: Colors.green),
                title: Text(item.nome),
                subtitle: Text(item.descricao ?? 'Sem descrição'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Editar ${item.nome}',
                      onPressed: () => _abrirDialogo(item: item),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Excluir ${item.nome}',
                      onPressed: () => _abrirDialogo(item: item, excluir: true),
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
        tooltip: 'Cadastrar ${widget.tipo.toLowerCase()}',
        onPressed: () => _abrirDialogo(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DialogoCatalogo extends StatefulWidget {
  const _DialogoCatalogo({
    required this.tipo,
    required this.item,
    required this.excluir,
    required this.onSalvar,
    required this.onExcluir,
  });

  final String tipo;
  final _ItemCatalogo? item;
  final bool excluir;
  final Future<void> Function(String nome, String? descricao) onSalvar;
  final Future<void> Function() onExcluir;

  @override
  State<_DialogoCatalogo> createState() => _DialogoCatalogoState();
}

class _DialogoCatalogoState extends State<_DialogoCatalogo> {
  final _form = GlobalKey<FormState>();
  late String _nome = widget.item?.nome ?? '';
  late String _descricao = widget.item?.descricao ?? '';
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar() async {
    if (_enviando) return;
    if (!widget.excluir && !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final nome = _nome.trim();
    final descricao = _descricao.trim().isEmpty ? null : _descricao.trim();
    try {
      if (widget.excluir) {
        await widget.onExcluir();
      } else {
        await widget.onSalvar(nome, descricao);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = widget.excluir
            ? 'Não foi possível excluir. Verifique se há registros vinculados.'
            : 'Não foi possível salvar. Tente novamente.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final titulo = widget.excluir
        ? 'Excluir ${widget.tipo.toLowerCase()}'
        : (item == null
            ? 'Nova ${widget.tipo.toLowerCase()}'
            : 'Editar ${widget.tipo.toLowerCase()}');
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
              Text('Excluir “${item!.nome}” do catálogo?')
            else
              Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: item?.nome,
                      enabled: !_enviando,
                      decoration: const InputDecoration(labelText: 'Nome'),
                      onChanged: (value) => _nome = value,
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? 'Informe o nome.'
                          : null,
                    ),
                    TextFormField(
                      initialValue: item?.descricao,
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