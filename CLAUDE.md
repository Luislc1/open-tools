# Open Tool

Caixa de ferramentas gratuita e de código aberto que processa os arquivos no próprio aparelho.

## Leia antes de alterar
- `docs/PRD.md`: o que construir
- `docs/ARQUITETURA.md`: como construir, pastas, contratos e pacotes
- `docs/TASKS.md`: plano aprovado; o andamento está nas issues do GitHub

## Comandos
Rode dentro de `app/`:
- Instalar: `flutter pub get`
- Formatar: `dart format .`
- Analisar: `flutter analyze`
- Testar: `flutter test`
- Compilar para o simulador: `flutter build ios --simulator --debug`
- Rodar: `flutter run`

## Regras
- Altere só o que a task pede e só os arquivos permitidos. Sem refatoração extra.
- Uma branch por task (`feat/T-00-resumo`) e PR para a `main`. O merge depende do ok do Luis.
- Commits no padrão Conventional Commits, em português.
- O repositório é público: nada de segredos ou dados pessoais em código, logs, issues ou PRs.
- Não adicione dependência que não esteja em `docs/ARQUITETURA.md`.
- Sem acesso à rede, telemetria ou backend no app.
- O usuário também edita à mão: não reverta mudanças que você não fez.
