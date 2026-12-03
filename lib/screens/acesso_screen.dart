import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/semente_service.dart';
import 'sementes_screen.dart';

class AcessoScreen extends StatelessWidget {
  const AcessoScreen({super.key, this.client});

  final SupabaseClient? client;

  @override
  Widget build(BuildContext context) {
    final supabase = client ?? Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = supabase.auth.currentUser;
        if (user == null) {
          return LoginScreen(
            entrar: (email, senha) async {
              await supabase.auth.signInWithPassword(
                email: email,
                password: senha,
              );
            },
          );
        }
        return _CatalogoDoMembro(
          key: ValueKey(user.id),
          client: supabase,
          userId: user.id,
        );
      },
    );
  }
}

class _CatalogoDoMembro extends StatefulWidget {
  const _CatalogoDoMembro({
    super.key,
    required this.client,
    required this.userId,
  });

  final SupabaseClient client;
  final String userId;

  @override
  State<_CatalogoDoMembro> createState() => _CatalogoDoMembroState();
}

class _CatalogoDoMembroState extends State<_CatalogoDoMembro> {
  late Future<bool> _acesso = _consultarAcesso();
  bool _saindo = false;

  Future<bool> _consultarAcesso() async {
    final membro = await widget.client
        .from('horta_membros')
        .select('user_id')
        .eq('user_id', widget.userId)
        .maybeSingle();
    return membro != null;
  }

  Future<void> _sair() async {
    if (_saindo) return;
    setState(() => _saindo = true);
    try {
      await widget.client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível sair. Tente novamente.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saindo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sair = IconButton(
      tooltip: 'Sair da conta',
      onPressed: _saindo ? null : _sair,
      icon: const Icon(Icons.logout),
    );
    return FutureBuilder<bool>(
      future: _acesso,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data == true) {
          return SementesScreen(
            service: SementeService(client: widget.client),
            acaoDaConta: sair,
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Horta Verde'), actions: [sair]),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.hasError
                        ? 'Não foi possível verificar seu acesso ao catálogo.'
                        : 'Sua conta ainda não tem acesso ao catálogo. '
                              'Peça à coordenação para incluí-la na equipe.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _acesso = _consultarAcesso();
                      });
                    },
                    child: const Text('Verificar novamente'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.entrar});

  final Future<void> Function(String email, String senha) entrar;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _entrando = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_entrando) return;
    final email = _email.text.trim();
    if (email.isEmpty || _senha.text.isEmpty) {
      setState(() => _erro = 'Preencha o e-mail e a senha.');
      return;
    }
    setState(() {
      _entrando = true;
      _erro = null;
    });
    try {
      await widget.entrar(email, _senha.text);
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro =
              'Não foi possível entrar. Confira o e-mail, a senha e a conexão.',
        );
      }
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Horta Verde')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Acesso ao catálogo',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _email,
                      autofillHints: const [AutofillHints.username],
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'E-mail'),
                    ),
                    TextField(
                      controller: _senha,
                      autofillHints: const [AutofillHints.password],
                      obscureText: true,
                      onSubmitted: (_) => _entrar(),
                      decoration: const InputDecoration(labelText: 'Senha'),
                    ),
                    if (_erro != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _erro!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _entrando ? null : _entrar,
                      child: Text(_entrando ? 'Entrando…' : 'Entrar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
