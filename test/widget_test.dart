import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horta_verde/models/semente.dart';
import 'package:horta_verde/screens/sementes_screen.dart';
import 'package:horta_verde/services/semente_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _ServicoEmMemoria implements SementeService {
  final sementes = <int, Semente>{};
  int _proximoId = 1;
  int cadastrosSolicitados = 0;
  String? falharEm;
  Completer<void>? aguardarCadastro;

  void _verificarFalha(String operacao) {
    if (falharEm == operacao) {
      falharEm = null;
      throw const PostgrestException(
        message: 'Permissão negada',
        code: '42501',
      );
    }
  }

  @override
  Future<List<Semente>> listar() async {
    _verificarFalha('listar');
    return sementes.values.toList();
  }

  @override
  Future<void> adicionar(Semente semente) async {
    cadastrosSolicitados++;
    _verificarFalha('adicionar');
    await aguardarCadastro?.future;
    final id = _proximoId++;
    sementes[id] = Semente(
      idSemente: id,
      nome: semente.nome,
      descricao: semente.descricao,
    );
  }

  @override
  Future<void> atualizar(int idSemente, String nome, String? descricao) async {
    _verificarFalha('atualizar');
    if (!sementes.containsKey(idSemente)) throw StateError('Registro ausente');
    sementes[idSemente] = Semente(
      idSemente: idSemente,
      nome: nome,
      descricao: descricao,
    );
  }

  @override
  Future<void> remover(int idSemente) async {
    _verificarFalha('remover');
    if (sementes.remove(idSemente) == null) {
      throw StateError('Registro ausente');
    }
  }
}

Future<void> _abrirCatalogo(WidgetTester tester, SementeService service) async {
  await tester.pumpWidget(MaterialApp(home: SementesScreen(service: service)));
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('valida o nome, cadastra, edita e exclui mediante confirmação', (
    tester,
  ) async {
    final service = _ServicoEmMemoria();
    await _abrirCatalogo(tester, service);
    expect(find.text('Nenhuma semente cadastrada.'), findsOneWidget);

    await _tocar(tester, find.byTooltip('Cadastrar semente'));
    final nome = find.byType(TextFormField).first;
    final descricao = find.byType(TextFormField).last;
    await tester.enterText(nome, '  ');
    await _tocar(tester, find.text('Salvar'));
    expect(find.text('Informe o nome da semente.'), findsOneWidget);
    expect(service.cadastrosSolicitados, 0);

    await tester.enterText(nome, '  Alface  ');
    await tester.enterText(descricao, '  Crespa  ');
    await _tocar(tester, find.text('Salvar'));
    expect(find.text('Alface'), findsOneWidget);
    expect(find.text('Crespa'), findsOneWidget);
    final id = service.sementes.keys.single;

    await _tocar(tester, find.byTooltip('Editar Alface'));
    final campos = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(campos.map((campo) => campo.controller.text), ['Alface', 'Crespa']);
    await tester.enterText(nome, 'Rúcula');
    await tester.enterText(descricao, ' ');
    await _tocar(tester, find.text('Salvar'));
    expect(service.sementes.keys.single, id);
    expect(service.sementes[id]!.descricao, isNull);
    expect(find.text('Rúcula'), findsOneWidget);
    expect(find.text('Sem descrição'), findsOneWidget);

    await _tocar(tester, find.byTooltip('Excluir Rúcula'));
    await _tocar(tester, find.text('Cancelar'));
    expect(find.text('Rúcula'), findsOneWidget);
    await _tocar(tester, find.byTooltip('Excluir Rúcula'));
    await _tocar(tester, find.text('Excluir'));
    expect(find.text('Nenhuma semente cadastrada.'), findsOneWidget);
    expect(service.sementes, isEmpty);
  });

  testWidgets('recupera a lista após erro de leitura', (tester) async {
    final service = _ServicoEmMemoria();
    await service.adicionar(Semente(nome: 'Feijão'));
    service.falharEm = 'listar';
    await _abrirCatalogo(tester, service);
    expect(find.text('Não foi possível carregar as sementes.'), findsOneWidget);
    await _tocar(tester, find.text('Tentar novamente'));
    expect(find.text('Feijão'), findsOneWidget);
  });

  testWidgets('mantém o formulário e permite repetir escritas que falharam', (
    tester,
  ) async {
    final service = _ServicoEmMemoria();
    await _abrirCatalogo(tester, service);
    await _tocar(tester, find.byTooltip('Cadastrar semente'));
    await tester.enterText(find.byType(TextFormField).first, 'Tomate');
    service.falharEm = 'adicionar';
    await _tocar(tester, find.text('Salvar'));
    expect(
      find.text('Não foi possível salvar. Tente novamente.'),
      findsOneWidget,
    );
    expect(service.sementes, isEmpty);
    await _tocar(tester, find.text('Salvar'));
    expect(find.text('Tomate'), findsOneWidget);

    await _tocar(tester, find.byTooltip('Editar Tomate'));
    await tester.enterText(find.byType(TextFormField).first, 'Couve');
    service.falharEm = 'atualizar';
    await _tocar(tester, find.text('Salvar'));
    expect(
      find.text('Não foi possível salvar. Tente novamente.'),
      findsOneWidget,
    );
    expect(service.sementes.values.single.nome, 'Tomate');
    await _tocar(tester, find.text('Salvar'));
    expect(find.text('Couve'), findsOneWidget);

    await _tocar(tester, find.byTooltip('Excluir Couve'));
    service.falharEm = 'remover';
    await _tocar(tester, find.text('Excluir'));
    expect(
      find.text('Não foi possível excluir. Tente novamente.'),
      findsOneWidget,
    );
    expect(service.sementes.values.single.nome, 'Couve');
    await _tocar(tester, find.text('Excluir'));
    expect(find.text('Nenhuma semente cadastrada.'), findsOneWidget);
  });

  testWidgets('dois toques em salvar geram um único cadastro', (tester) async {
    final service = _ServicoEmMemoria()..aguardarCadastro = Completer<void>();
    await _abrirCatalogo(tester, service);
    await _tocar(tester, find.byTooltip('Cadastrar semente'));
    await tester.enterText(find.byType(TextFormField).first, 'Manjericão');
    await tester.tap(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    expect(service.cadastrosSolicitados, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    service.aguardarCadastro!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Manjericão'), findsOneWidget);
    expect(service.sementes, hasLength(1));
  });
}
