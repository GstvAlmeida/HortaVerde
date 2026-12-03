import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/acesso_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load();
    final url = Uri.tryParse(dotenv.env['SUPABASE_URL']?.trim() ?? '');
    final chave = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
    if (url == null ||
        !{'https', 'http'}.contains(url.scheme) ||
        url.host.isEmpty ||
        chave.isEmpty) {
      throw const FormatException('Configuração do Supabase incompleta.');
    }
    await Supabase.initialize(url: url.toString(), publishableKey: chave);
  } catch (_) {
    runApp(const HortaApp(configurado: false));
    return;
  }
  runApp(const HortaApp());
}

class HortaApp extends StatelessWidget {
  const HortaApp({super.key, this.configurado = true});

  final bool configurado;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Estoque Verde - Horta',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: configurado
          ? const AcessoScreen()
          : const Scaffold(
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Não foi possível iniciar o catálogo. Confira a URL e a '
                    'chave pública do Supabase no arquivo .env e reinicie o app.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
    );
  }
}
