import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horta_verde/main.dart';
import 'package:horta_verde/screens/acesso_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('orienta a configurar o projeto quando o Supabase não inicia', (
    tester,
  ) async {
    await tester.pumpWidget(const HortaApp(configurado: false));
    expect(find.textContaining('arquivo .env'), findsOneWidget);
    expect(find.text('Entrar'), findsNothing);
  });

  testWidgets('valida os campos e permite tentar o login novamente', (
    tester,
  ) async {
    var tentativas = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          entrar: (email, senha) async {
            tentativas++;
            expect(email, 'equipe@example.org');
            expect(senha, 'senha de teste');
            if (tentativas == 1) {
              throw const AuthException('Credenciais inválidas');
            }
          },
        ),
      ),
    );
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(find.text('Preencha o e-mail e a senha.'), findsOneWidget);
    expect(tentativas, 0);
    await tester.enterText(
      find.byType(TextField).first,
      ' equipe@example.org ',
    );
    await tester.enterText(find.byType(TextField).last, 'senha de teste');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível entrar.'), findsOneWidget);
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(tentativas, 2);
    expect(find.textContaining('Não foi possível entrar.'), findsNothing);
  });

  testWidgets('exige vínculo, permite rever o acesso e encerra a sessão', (
    tester,
  ) async {
    const id = '00000000-0000-4000-8000-000000000001';
    final requisicoes = <String>[];
    var membro = false;
    final httpClient = MockClient((request) async {
      final path = request.url.path;
      requisicoes.add(path);
      final Object resposta;
      switch (path) {
        case '/auth/v1/token':
          String parte(Object valor) => base64Url
              .encode(utf8.encode(jsonEncode(valor)))
              .replaceAll('=', '');
          final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
          final token = [
            parte({'alg': 'HS256'}),
            parte({'sub': id, 'exp': exp}),
            'teste',
          ].join('.');
          resposta = {
            'access_token': token,
            'refresh_token': 'teste',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {'id': id},
          };
        case '/rest/v1/horta_membros':
          expect(request.url.queryParameters['user_id'], 'eq.$id');
          resposta = membro
              ? [
                  {'user_id': id},
                ]
              : [];
        case '/rest/v1/semente':
          expect(membro, isTrue);
          resposta = [
            {'id_semente': 1, 'nome': 'Alface', 'descricao': null},
          ];
        case '/auth/v1/logout':
          return http.Response('', 204, request: request);
        default:
          throw StateError('Requisição inesperada: $path');
      }
      return http.Response(
        jsonEncode(resposta),
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'https://horta.example.org',
        'chave-de-teste',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: httpClient,
      ),
    ))!;
    addTearDown(() async {
      await client.dispose();
      httpClient.close();
    });
    await tester.pumpWidget(MaterialApp(home: AcessoScreen(client: client)));
    await tester.enterText(find.byType(TextField).first, 'equipe@example.org');
    await tester.enterText(find.byType(TextField).last, 'senha de teste');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Sua conta ainda não tem acesso'),
      findsOneWidget,
      reason:
          'Requisições: $requisicoes. Tela: ${tester.widgetList<Text>(find.byType(Text)).map((w) => w.data)}',
    );
    expect(requisicoes, isNot(contains('/rest/v1/semente')));
    membro = true;
    await tester.tap(find.text('Verificar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Alface'), findsOneWidget);
    await tester.tap(find.byTooltip('Sair da conta'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Alface'), findsNothing);
    expect(client.auth.currentSession, isNull);
  });
}
