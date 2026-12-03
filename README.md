# HortaVerde

Aplicativo Flutter para cadastrar, consultar, editar e excluir sementes. Os membros da equipe compartilham um catálogo no Supabase e entram com e-mail e senha.

## Preparar o Supabase

1. No projeto Supabase da equipe, habilite a autenticação por e-mail e senha. Para um projeto de uso interno, mantenha o cadastro público desativado e crie as contas da equipe no painel de autenticação.
2. Como administrador, execute no SQL Editor o conteúdo da [migração do catálogo](supabase/migrations/20261201000000_catalogo_sementes.sql). Ela cria as tabelas `semente` e `horta_membros` e configura as permissões de acesso. Se `semente` já existe, confira se ela possui `id_semente` inteiro gerado pelo banco, `nome` textual obrigatório e `descricao` textual opcional. A migração preserva os registros e passa a exigir que os usuários do app sejam membros para ler ou alterar o catálogo.
3. Crie a conta de cada integrante em **Authentication → Users**, com e-mail, senha e e-mail confirmado. Copie o UUID da conta e substitua o UUID de exemplo no comando abaixo. Execute o comando como administrador no SQL Editor. Somente contas incluídas em `horta_membros` acessam o catálogo.

```sql
insert into public.horta_membros (user_id)
values ('00000000-0000-0000-0000-000000000000')
on conflict (user_id) do nothing;
```

Para revogar o acesso ao catálogo, substitua o UUID de exemplo pelo do integrante e execute `delete from public.horta_membros where user_id = '00000000-0000-0000-0000-000000000000';`.

## Executar o aplicativo

Use o Flutter com uma versão do Dart compatível com o [pubspec.yaml](pubspec.yaml). Execute os comandos **na raiz deste repositório**, onde ficam `lib/main.dart` e `.env.example`.

1. Copie `.env.example` para `.env`. No PowerShell, execute `Copy-Item .env.example .env`. No macOS ou Linux, use `cp .env.example .env`.
2. Preencha `SUPABASE_URL` com a URL do projeto e `SUPABASE_ANON_KEY` com a chave **publishable** ou a chave legada **anon**. O Flutter inclui esses valores no aplicativo distribuído. Use apenas uma chave pública de cliente. [Chaves de API do Supabase](https://supabase.com/docs/guides/api/api-keys)
3. Instale as dependências, inicie o app e entre com o e-mail e a senha da conta provisionada.

```sh
flutter pub get
flutter run -d chrome
```

## Validar antes do push

Com o `.env` configurado e as dependências instaladas, execute na raiz do repositório os comandos abaixo. O último gera a versão web em `build/web/`.

```sh
flutter analyze
flutter test
flutter build web
```
