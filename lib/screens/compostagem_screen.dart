import 'package:flutter/material.dart';

import '../models/compostagem.dart';
import '../services/compostagem_service.dart';

const _origensCompostagem = [
  'Restaurante Universitário (RU)',
  'Laboratório (LAB/Técnica)',
  'Borra de café',
  'Poda da horta',
  'Não informado',
];

const _materiaisSugeridos = [
  'Cascas de frutas',
  'Casca de macaxeira',
  'Restos de hortaliças',
  'Cascas de chuchu e cebola',
  'Borra de café e poda',
];

class _InfoStatusCompostagem {
  const _InfoStatusCompostagem({
    required this.pronta,
    required this.baiaKey,
    this.detalhes,
  });

  final bool pronta;
  final String baiaKey;
  final String? detalhes;
}

_InfoStatusCompostagem _parseStatus(String status) {
  final partes = status.split('::');
  final base = partes.first;
  final pronta = base.startsWith('pronta');
  final match = RegExp(r'baia_([1-4])').firstMatch(base);
  final baiaKey = match != null ? 'baia_${match.group(1)}' : 'baia_1';
  final detalhes = partes.length > 1 && partes.sublist(1).join('::').trim().isNotEmpty
      ? partes.sublist(1).join('::').trim()
      : null;
  return _InfoStatusCompostagem(
    pronta: pronta,
    baiaKey: baiaKey,
    detalhes: detalhes,
  );
}

String _codificarStatus({
  required bool pronta,
  required String baiaKey,
  String? detalhes,
}) {
  final base = '${pronta ? 'pronta' : 'em_andamento'}:$baiaKey';
  if (detalhes == null || detalhes.trim().isEmpty) return base;
  return '$base::${detalhes.trim()}';
}

String _rotuloBaia(String baiaKey) => 'Baia ${baiaKey.split('_').last}';

String _montarDetalhes({
  required String origem,
  required String material,
  required String obsLivre,
  String? detalhesAnteriores,
}) {
  final partes = <String>[];
  if (origem.trim().isNotEmpty) partes.add('Origem: ${origem.trim()}');
  if (material.trim().isNotEmpty) partes.add('Material: ${material.trim()}');
  if (obsLivre.trim().isNotEmpty) partes.add('Obs: ${obsLivre.trim()}');

  final atual = partes.join(' | ');
  if (detalhesAnteriores == null || detalhesAnteriores.trim().isEmpty) {
    return atual;
  }
  if (atual.isEmpty) return detalhesAnteriores.trim();
  return '${detalhesAnteriores.trim()} || $atual';
}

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

  Future<void> _registrarNaBaia({
    required List<Compostagem> lotesAtuais,
    String? baiaInicial,
  }) async {
    final alterou = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoCompostagemBaia(
        service: _service,
        lotesAtuais: lotesAtuais,
        baiaInicial: baiaInicial ?? 'baia_1',
      ),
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
        title: const Text('Excluir registro'),
        content: Text('Excluir o registro #${lote.idCompostagem} de compostagem?'),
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
        title: const Text('Compostagem (4 Baias)'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: 'Atualizar baias',
            onPressed: _recarregar,
            icon: const Icon(Icons.refresh),
          ),
          ?widget.acaoDaConta,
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
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.25,
                children: List.generate(4, (i) {
                  final baiaKey = 'baia_${i + 1}';
                  Compostagem? ativoNaBaia;
                  _InfoStatusCompostagem? infoAtivo;
                  for (final c in lista) {
                    final info = _parseStatus(c.status);
                    if (!info.pronta && info.baiaKey == baiaKey) {
                      ativoNaBaia = c;
                      infoAtivo = info;
                      break;
                    }
                  }
                  final detalhesAtivo = infoAtivo?.detalhes;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _rotuloBaia(baiaKey),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            ativoNaBaia != null
                                ? 'Início: ${ativoNaBaia.dataInicio} • ${ativoNaBaia.pesoTotal} kg'
                                    '${detalhesAtivo != null ? '\n$detalhesAtivo' : ''}'
                                : 'Sem composto ativo',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 4,
                            children: [
                              TextButton(
                                onPressed: () => _registrarNaBaia(
                                  lotesAtuais: lista,
                                  baiaInicial: baiaKey,
                                ),
                                child: Text(
                                  ativoNaBaia != null ? 'Somar kg' : 'Iniciar',
                                ),
                              ),
                              if (ativoNaBaia != null)
                                TextButton(
                                  onPressed: () => _concluirLote(ativoNaBaia!),
                                  child: const Text('Pronta'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              Text(
                'Registros por baia (início, detalhes e conclusão)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (lista.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: Text('Nenhuma compostagem registrada.')),
                )
              else
                ...lista.map((c) {
                  final info = _parseStatus(c.status);
                  final baiaNome = _rotuloBaia(info.baiaKey);
                  final detalhesObs =
                      info.detalhes != null ? '\n${info.detalhes}' : '';
                  return ListTile(
                    leading: Icon(
                      info.pronta ? Icons.check_circle : Icons.autorenew,
                      color: info.pronta ? Colors.green : Colors.orange,
                    ),
                    title: Text('$baiaNome • ${c.pesoTotal} kg'),
                    subtitle: Text(
                      'Início: ${c.dataInicio} • '
                      '${info.pronta ? 'Pronta em: ${c.dataPronta ?? '-'}' : 'Em andamento'}'
                      '$detalhesObs',
                    ),
                    isThreeLine: detalhesObs.isNotEmpty,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!info.pronta)
                          FilledButton.tonal(
                            onPressed: () => _concluirLote(c),
                            child: const Text('Pronta'),
                          ),
                        IconButton(
                          tooltip: 'Excluir registro',
                          onPressed: () => _excluir(c),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Registrar ou somar composto em uma baia',
        onPressed: () async {
          final atuais = await _lotes;
          if (mounted) {
            await _registrarNaBaia(lotesAtuais: atuais);
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DialogoCompostagemBaia extends StatefulWidget {
  const _DialogoCompostagemBaia({
    required this.service,
    required this.lotesAtuais,
    required this.baiaInicial,
  });

  final CompostagemService service;
  final List<Compostagem> lotesAtuais;
  final String baiaInicial;

  @override
  State<_DialogoCompostagemBaia> createState() => _DialogoCompostagemBaiaState();
}

class _DialogoCompostagemBaiaState extends State<_DialogoCompostagemBaia> {
  final _form = GlobalKey<FormState>();
  final _materialCtrl = TextEditingController();
  late String _baiaSelecionada = widget.baiaInicial;
  String _origemSelecionada = _origensCompostagem.first;
  String _peso = '';
  String _obsLivre = '';
  late final String _dataInicio =
      DateTime.now().toIso8601String().split('T').first;
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _materialCtrl.dispose();
    super.dispose();
  }

  Compostagem? _loteAtivoDaBaia(String baiaKey) {
    for (final c in widget.lotesAtuais) {
      final info = _parseStatus(c.status);
      if (!info.pronta && info.baiaKey == baiaKey) {
        return c;
      }
    }
    return null;
  }

  Future<void> _confirmar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final pesoNovo = double.parse(_peso.trim().replaceAll(',', '.'));
    final ativo = _loteAtivoDaBaia(_baiaSelecionada);
    final detalhesAnteriores =
        ativo != null ? _parseStatus(ativo.status).detalhes : null;
    final detalhesFormatados = _montarDetalhes(
      origem: _origemSelecionada,
      material: _materialCtrl.text,
      obsLivre: _obsLivre,
      detalhesAnteriores: detalhesAnteriores,
    );
    final statusCodificado = _codificarStatus(
      pronta: false,
      baiaKey: _baiaSelecionada,
      detalhes: detalhesFormatados,
    );

    try {
      if (ativo != null) {
        await widget.service.atualizar(
          Compostagem(
            idCompostagem: ativo.idCompostagem,
            dataInicio: ativo.dataInicio,
            dataPronta: ativo.dataPronta,
            status: statusCodificado,
            pesoTotal: ativo.pesoTotal + pesoNovo,
          ),
        );
      } else {
        await widget.service.adicionar(
          Compostagem(
            dataInicio: _dataInicio,
            status: statusCodificado,
            pesoTotal: pesoNovo,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível salvar na ${_rotuloBaia(_baiaSelecionada)}.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final ativo = _loteAtivoDaBaia(_baiaSelecionada);
    final materialAtual = _materialCtrl.text.trim();
    return PopScope(
      canPop: !_enviando,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          ativo != null
              ? 'Somar na ${_rotuloBaia(_baiaSelecionada)}'
              : 'Iniciar ${_rotuloBaia(_baiaSelecionada)}',
        ),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _baiaSelecionada,
                decoration: const InputDecoration(labelText: 'Baia de destino'),
                items: const [
                  DropdownMenuItem(value: 'baia_1', child: Text('Baia 1')),
                  DropdownMenuItem(value: 'baia_2', child: Text('Baia 2')),
                  DropdownMenuItem(value: 'baia_3', child: Text('Baia 3')),
                  DropdownMenuItem(value: 'baia_4', child: Text('Baia 4')),
                ],
                onChanged: _enviando
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _baiaSelecionada = v);
                        }
                      },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _origemSelecionada,
                decoration: const InputDecoration(labelText: 'Origem do resíduo'),
                items: _origensCompostagem
                    .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                    .toList(),
                onChanged: _enviando
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _origemSelecionada = v);
                        }
                      },
              ),
              TextFormField(
                enabled: !_enviando,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: ativo != null ? 'Peso a somar (kg)' : 'Peso inicial (kg)',
                ),
                onChanged: (v) => _peso = v,
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null || n <= 0) return 'Informe um peso > 0.';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _materialCtrl,
                enabled: !_enviando,
                decoration: const InputDecoration(
                  labelText: 'Material predominante',
                  hintText: 'Ex.: Cascas de frutas, casca de macaxeira',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _materiaisSugeridos
                    .map((m) => ChoiceChip(
                          label: Text(m),
                          selected: materialAtual == m,
                          onSelected: _enviando
                              ? null
                              : (_) => setState(() => _materialCtrl.text = m),
                        ))
                    .toList(),
              ),
              TextFormField(
                enabled: !_enviando,
                decoration: const InputDecoration(labelText: 'Observação (opcional)'),
                onChanged: (v) => _obsLivre = v,
              ),
              const SizedBox(height: 8),
              Text(
                ativo != null
                    ? 'Já em andamento: ${ativo.pesoTotal} kg (início ${ativo.dataInicio})'
                    : 'Novo lote • Data de início: $_dataInicio',
                style: Theme.of(context).textTheme.bodySmall,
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
            child: Text(ativo != null ? 'Somar' : 'Iniciar'),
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

  double? _pesoDigitado() {
    return double.tryParse(_peso.trim().replaceAll(',', '.'));
  }

  String? _taxaConversaoTexto() {
    final entrada = widget.compostagem.pesoTotal;
    final saida = _pesoDigitado();
    if (entrada <= 0 || saida == null || saida < 0) return null;
    final taxa = (saida / entrada) * 100;
    return 'Taxa de conversão: ${taxa.toStringAsFixed(1)}% (entrada: ${entrada.toStringAsFixed(1)} kg)';
  }

  Future<void> _confirmar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final pesoFinal = double.parse(_peso.trim().replaceAll(',', '.'));
    final info = _parseStatus(widget.compostagem.status);
    final taxaPct = widget.compostagem.pesoTotal > 0
        ? ((pesoFinal / widget.compostagem.pesoTotal) * 100).toStringAsFixed(1)
        : null;
    final detalhesComTaxa = taxaPct != null
        ? _montarDetalhes(
            origem: '',
            material: '',
            obsLivre: 'Conversão: $taxaPct%',
            detalhesAnteriores: info.detalhes,
          )
        : info.detalhes;
    final hoje = DateTime.now().toIso8601String().split('T').first;
    try {
      await widget.service.atualizar(
        Compostagem(
          idCompostagem: widget.compostagem.idCompostagem,
          dataInicio: widget.compostagem.dataInicio,
          dataPronta: hoje,
          status: _codificarStatus(
            pronta: true,
            baiaKey: info.baiaKey,
            detalhes: detalhesComTaxa,
          ),
          pesoTotal: pesoFinal,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = 'Não foi possível marcar como pronta.';
      });
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final info = _parseStatus(widget.compostagem.status);
    final baiaNome = _rotuloBaia(info.baiaKey);
    final taxaTexto = _taxaConversaoTexto();
    return PopScope(
      canPop: !_enviando,
      child: AlertDialog(
        scrollable: true,
        title: Text('$baiaNome pronta'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Iniciada em: ${widget.compostagem.dataInicio}'),
              const SizedBox(height: 4),
              Text('Peso registrado na baia: ${widget.compostagem.pesoTotal} kg'),
              TextFormField(
                initialValue: _peso,
                enabled: !_enviando,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Peso pronto (kg)'),
                onChanged: (v) => setState(() => _peso = v),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null || n < 0) return 'Informe um peso >= 0.';
                  if (n > widget.compostagem.pesoTotal) {
                    return 'Saída (${n.toStringAsFixed(1)} kg) não pode exceder a entrada (${widget.compostagem.pesoTotal.toStringAsFixed(1)} kg).';
                  }
                  return null;
                },
              ),
              if (taxaTexto != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    taxaTexto,
                    style: Theme.of(context).textTheme.bodySmall,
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
        ),
        actions: [
          TextButton(
            onPressed: _enviando ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _enviando ? null : _confirmar,
            child: const Text('Marcar pronta'),
          ),
        ],
      ),
    );
  }
}