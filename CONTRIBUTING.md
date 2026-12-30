# Como contribuir

Obrigado pelo interesse no Open Tool. Este guia explica como propor uma ideia, preparar o ambiente, escrever código no padrão do projeto e criar uma ferramenta nova. Ao participar, você concorda com o [Código de Conduta](CODE_OF_CONDUCT.md).

## Antes de começar

- **Ideia de ferramenta:** abra uma issue com o modelo "Proposta de ferramenta". Ferramentas que dependem de servidor, conta ou internet ficam de fora (veja os princípios abaixo).
- **Defeito:** abra uma issue com o modelo "Defeito", com os passos para reproduzir. Não cole dados pessoais, senhas ou arquivos de outras pessoas.
- **Código:** comente na issue antes de começar algo grande, para evitar trabalho em dobro.

## Princípios que não mudam

- Tudo funciona no aparelho: sem servidor, sem conta, sem acesso à rede e sem telemetria.
- Nenhum log com conteúdo do usuário (texto do QR Code, Perfil, nomes de arquivos).
- Só entram pacotes listados na seção 9 de [docs/ARQUITETURA.md](docs/ARQUITETURA.md). Para propor outro, abra uma issue com o motivo, a licença e a data da última versão.
- O repositório é público: nada de segredos, chaves ou dados reais em código, testes, issues ou PRs. Nos testes, use valores fictícios, como "senha da padaria".

## Ambiente

Você precisa de um Mac com Xcode e do Flutter 3.50 ou superior. Todos os comandos rodam dentro de `app/`:

| Para | Comando |
|---|---|
| Instalar dependências | `flutter pub get` |
| Formatar | `dart format .` |
| Analisar | `flutter analyze` |
| Testar | `flutter test` |
| Rodar no simulador | `open -a Simulator` e depois `flutter run` |
| Testes de integração (simulador) | `flutter test integration_test -d <id do simulador>` |

Os testes de `test/` rodam em qualquer sistema. Os de `integration_test/` precisam do simulador do iOS, porque usam o detector de QR Code da Apple e a pasta protegida do app.

## Fluxo de trabalho

1. Crie uma branch a partir da `main`: `feat/<resumo>`, `fix/<resumo>`, `docs/<resumo>` ou `test/<resumo>`.
2. Faça commits no padrão [Conventional Commits](https://www.conventionalcommits.org/pt-br/), em português: `feat(qr): adiciona exportação em SVG`.
3. Antes de abrir o PR, rode `dart format .`, `flutter analyze` e `flutter test` dentro de `app/`.
4. Abra o PR para a `main` e preencha o modelo: objetivo, issue, critérios de aceite e evidência de teste. Mudança visual vai com captura do simulador.
5. O CI confere formatação, análise, testes e segredos. O merge depende da revisão do mantenedor.

Altere só o que a tarefa pede. Refatoração fora do escopo vai em outro PR.

## Como o código é organizado

```
app/lib/
├── main.dart
├── app/          # composição, registro de módulos, rotas, tema, menu e Perfil
├── core/         # Result, Failure, banco de dados, contrato ToolModule e pasta protegida
├── shared/       # widgets e utilitários com pelo menos dois usos reais
└── features/
    ├── pdf_tools/                     # mesmas pastas, sem banco
    └── qr_generator/
        ├── qr_generator_module.dart   # o ToolModule do módulo
        ├── domain/                    # Dart puro: entidades, regras e interfaces
        ├── data/                      # implementações: pacotes, banco, arquivos, Swift
        └── presentation/              # telas, widgets e ViewModels
```

### Regras de dependência

A dependência aponta sempre para dentro: `presentation → domain ← data`.

- `domain/` é Dart puro. Não importa `package:flutter`, plugins, `dart:io` nem JSON.
- `data/` converte o que vem de pacote ou do Swift em entidade do domínio, e exceção em falha tipada. Nenhum tipo de biblioteca atravessa essa fronteira.
- `presentation/` não importa `data/`.
- O `<módulo>_module.dart` pode usar `domain/` e `presentation/`, nunca `data/`. As implementações chegam pelo construtor.
- Só `app/` conhece as implementações e as entrega aos módulos.
- Um módulo não importa outro. O que é comum vai para `core/` ou `shared/`, e só depois do segundo uso real.

O teste `app/test/architecture/dependency_rules_test.dart` lê os imports e falha se uma dessas regras for quebrada.

## SOLID na prática

Princípio serve para reduzir o custo de mudar. Se aplicá-lo só aumenta o número de arquivos, não aplique.

| Princípio | Na prática | Sinal de problema |
|---|---|---|
| **S**, responsabilidade única | O widget desenha, o ViewModel coordena a tela, o domínio decide a regra, o repositório obtém os dados | Classe que valida, grava arquivo e mostra aviso |
| **O**, aberto e fechado | Um tipo novo entra como classe nova que cumpre o contrato | Cada tipo novo obriga a editar `if` ou `switch` em vários arquivos |
| **L**, substituição | Toda implementação cumpre o contrato inteiro, inclusive as falhas combinadas | `throw UnimplementedError()` ou `if (repo is RepoX)` |
| **I**, segregação de interfaces | Interfaces pequenas, do tamanho do que quem usa precisa | Fake de teste obrigado a implementar métodos que ninguém chama |
| **D**, inversão de dependência | O domínio define a interface e `data/` implementa; tudo chega pelo construtor | `final repo = RepoImpl()` dentro do ViewModel, ou singleton global |

- `switch` exaustivo sobre `sealed class` é o certo quando o conjunto é fechado, como estados de tela e falhas. Use polimorfismo quando o conjunto vai crescer.
- Crie interface só onde há fronteira real: plugin, disco, código nativo, relógio ou necessidade de fake no teste. Classe pura de regra não precisa de interface.
- Caso de uso só existe quando há regra, combinação de fontes ou reuso. Se ele só repassaria a chamada, o ViewModel chama o repositório direto.

## Erros

Falha esperada volta como valor, com `Result` de `core/result.dart`:

```dart
final result = await _exporter.export(
  matrix: matrix,
  style: style,
  format: QrExportFormat.png,
  width: 1024,
);
switch (result) {
  case Ok(:final value):
    // usa o arquivo
  case Err(:final failure):
    // mostra a falha
}
```

Exceção é para defeito de programação e não deve ser engolida. Exceção de plugin é convertida em `Failure` dentro de `data/`.

## Gerenciamento de estado

O app usa `ChangeNotifier` com Provider. Cada tela tem um ViewModel, e as dependências são entregues em `app/` ou no `<módulo>_module.dart`.

1. **Separe os tipos de estado.** Foco, animação e aba ficam no widget. O estado da tela fica no ViewModel. Tema e preferências ficam acima da navegação.
2. **Uma fonte de verdade.** O que pode ser calculado é getter, não outro campo para sincronizar.
3. **Sem combinação impossível.** Use `sealed class` em vez de `isLoading` + `error` + `data`. Num formulário, os dados preenchidos ficam separados do estado da operação, para não sumirem num erro.
4. **Fluxo em um sentido.** A tela chama um método, o ViewModel muda o estado e a tela redesenha. O ViewModel não recebe `BuildContext`.
5. **Evento de uma vez** (navegar, mostrar aviso) não é estado permanente: trate no retorno da ação.
6. **Assíncrono seguro.** Impeça disparo duplo, descarte resposta antiga e não notifique depois do `dispose`.
7. **Redesenhe pouco.** Use `context.select` ou `Selector` perto de quem usa. Em callbacks, use `context.read`, nunca `watch`.
8. **Trabalho pesado fora da interface**, com `Isolate.run` ou código nativo.

Um ViewModel típico, simplificado a partir do de exportação:

```dart
sealed class ExportState {
  const ExportState();
}

final class ExportIdle extends ExportState {
  const ExportIdle();
}

final class ExportRunning extends ExportState {
  const ExportRunning();
}

final class ExportDone extends ExportState {
  const ExportDone(this.file);
  final ExportedFile file;
}

final class ExportFailed extends ExportState {
  const ExportFailed(this.failure);
  final Failure failure;
}

class ExportViewModel extends ChangeNotifier {
  ExportViewModel(this._exporter);

  final QrExporter _exporter;
  ExportState _state = const ExportIdle();
  bool _disposed = false;

  ExportState get state => _state;

  Future<void> export(QrMatrix matrix, QrStyle style, int width) async {
    if (_state is ExportRunning) return;
    _set(const ExportRunning());
    final result = await _exporter.export(
      matrix: matrix,
      style: style,
      format: QrExportFormat.png,
      width: width,
    );
    _set(switch (result) {
      Ok(:final value) => ExportDone(value),
      Err(:final failure) => ExportFailed(failure),
    });
  }

  void _set(ExportState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
```

## Interface

- Os textos ficam em `app/lib/l10n/app_pt.arb`, em português do Brasil. Nada de texto escrito direto no widget.
- Cores, tipografia e espaçamentos vêm do tema e de [docs/design/tokens.json](docs/design/tokens.json). A direção visual está em [docs/design/identidade.md](docs/design/identidade.md).
- Toda tela funciona com fonte em 200%, nos temas claro e escuro, em telas de 320 pontos de largura, com VoiceOver e com Reduzir Movimento.
- Alvos de toque com pelo menos 44 por 44 pontos.

## Testes

| Camada | Tipo de teste | Exemplo no QR Code |
|---|---|---|
| `domain/` | Unidade, sem Flutter | `test/features/qr_generator/domain/` |
| `data/` | Unidade, com banco em memória (`sqflite_common_ffi`) ou pasta temporária | `test/features/qr_generator/data/` |
| ViewModel | Unidade, com fakes das interfaces | `test/features/qr_generator/presentation/` |
| Telas | Widget, com fonte grande, dois temas e larguras pequenas | `test/features/qr_generator/presentation/` |
| Fluxo completo | Integração, no simulador | `integration_test/qr_flow_test.dart` e `pdf_flow_test.dart` |

Teste o comportamento, não a implementação: um teste deve falhar quando o código quebra. Os fakes ficam em `test/.../support/`.

## Como criar uma ferramenta

Uma ferramenta é um módulo que implementa o contrato `ToolModule`, de `app/lib/core/module/tool_module.dart`. O app monta o menu, as rotas, o banco e as abas a partir dos módulos registrados, então uma ferramenta nova não altera as que já existem. O módulo de QR Code serve de exemplo em cada passo. O de PDF (`features/pdf_tools/`) é o exemplo de um módulo sem banco, com uma tela por atalho e cor própria. O digitalizador (`features/doc_scanner/`) mostra um fluxo em que o `<módulo>_module.dart` liga várias telas e o código Swift é chamado pelo Pigeon.

### 1. Crie a pasta

```
app/lib/features/<nome>/
├── <nome>_module.dart
├── domain/
├── data/
└── presentation/
```

O QR Code usa `features/qr_generator/`.

### 2. Escreva o domínio

Entidades imutáveis e válidas desde a criação, mais as interfaces das fronteiras. Se o módulo cria arquivos, use `TemporaryFiles`, de `core/files/`, com uma pasta própria, limpa em `cleanUpAtStartup` e `onResume`; para escolher imagens, há o `PhotoPicker`, de `core/photos/`.

- **Entidades:** `QrContent` é uma `sealed class` com `LinkContent`, `TextContent`, `WifiContent` e `ContactContent`. Cada tipo sabe gerar o próprio texto com o escape correto. `QrStyle` guarda a aparência e avalia o contraste das cores (`contrast`), para a tela avisar.
- **Interfaces:** `QrEncoder`, `QrExporter`, `QrReadabilityChecker`, `LogoPicker` e `HistoryRepository`. Cada uma devolve `Result`, com as falhas esperadas tipadas. O que vários módulos usam, como `FileSharer` e `ExportedFiles`, fica em `core/sharing/`.

### 3. Implemente `data/`

Cada interface ganha uma implementação que usa um pacote aprovado, o banco ou o Swift.

- `QrPackageEncoder` usa o pacote `qr`.
- `QrFileExporter` desenha PNG e SVG e cuida dos arquivos temporários.
- `AppleQrReadabilityChecker` chama o detector da Apple pela ponte do Pigeon, definida em `app/pigeons/`.
- `SqliteHistoryRepository` guarda o histórico em `qr_history`.

### 4. Declare as migrações, se precisar de banco

As tabelas levam o `id` do módulo como prefixo. Migrações são numeradas a partir de 1 e nunca editadas depois de publicadas:

```dart
const qrHistoryMigrations = <Migration>[
  Migration(1, [
    'CREATE TABLE qr_history (id TEXT NOT NULL PRIMARY KEY, ...)',
    'CREATE INDEX qr_history_created_at ON qr_history (created_at)',
  ]),
];
```

Declare a lista em `data/` e entregue ao módulo pelo construtor, em `app/module_registry.dart`: o `<módulo>_module.dart` não pode importar `data/`. Um módulo nunca lê a tabela de outro. Consultas são parametrizadas e paginadas.

### 5. Escreva as telas

Uma tela, um ViewModel e estados `sealed`. As telas recebem as interfaces do domínio pelo construtor e nunca importam `data/`. No QR Code, ficam em `presentation/form/`, `style/`, `export/` e `history/`.

### 6. Implemente o `ToolModule`

Regras que o app confere ao abrir (um `ArgumentError` aponta o que está errado):

- O `id` usa letras minúsculas, números e `_`, começa com letra e não pode ser `app`, `history` nem `profile`.
- Todas as rotas, atalhos e o `contactPath` ficam sob `/<id>`, e uma das rotas é o próprio `/<id>`.
- Os textos de `name`, `category` e `description` entram em `app/lib/l10n/app_pt.arb`. O Flutter gera as classes de tradução no `flutter pub get` ou com `flutter gen-l10n`.

Trecho resumido do `qr_generator_module.dart` (os `...` marcam o que foi omitido):

```dart
class QrGeneratorModule extends ToolModule {
  // As implementações e as migrações chegam pelo construtor, montadas em app/.
  QrGeneratorModule({
    required this._encoder,
    required this._exporter,
    required this.migrations,
  });

  final QrEncoder _encoder;
  final QrExporter _exporter;

  @override
  String get id => 'qr';                 // base das rotas e prefixo das tabelas

  @override
  String name(BuildContext context) => AppLocalizations.of(context).toolQrCode;

  @override
  String category(BuildContext context) => AppLocalizations.of(context).qrCategory;

  @override
  String description(BuildContext context) => AppLocalizations.of(context).qrDescription;

  @override
  ToolIcon get icon => LineIcons.qrCode;

  @override
  List<RouteBase> get routes => [
    GoRoute(path: '/qr', builder: (context, state) => QrFormScreen(...)),
    GoRoute(path: '/qr/export', builder: (context, state) => ExportScreen(...)),
  ];

  @override
  final List<Migration> migrations; // qrHistoryMigrations, de data/
}
```

Opcionais:

| Membro | Para quê | No QR Code |
|---|---|---|
| `shortcuts` | Botões na placa do menu. Cada um pode ter `title`, o título da tela que abre (sem ele, "Criar: nome"), `semanticLabel`, o que o VoiceOver diz (sem ele, o título), e `minWidth`, se o nome for longo | Wi-Fi, Link, Texto e Contato |
| `plateColor` | Cor da placa e do cabeçalho na virada; sem ela, o azul | Não usa; o PDF devolve o verde, e o digitalizador, o roxo-ameixa |
| `contactPath` | Rota que recebe um `ContactData` do Perfil | `/qr/contact` |
| `historyBuilder` | Tela da aba Histórico | Lista de códigos exportados |
| `historySectionBuilder` | Seção do histórico no Perfil | Opção de guardar e "Apagar histórico" |
| `cleanUpAtStartup` | Limpeza ao abrir o app, sem atrasar a primeira tela | Apaga exportados e cópias de logo esquecidos |
| `onResume` | Ação quando o app volta à frente | Apaga exportados com prazo vencido |

Cada módulo tem a sua placa, com os seus `shortcuts`. A aba Histórico e o botão do Perfil usam só o primeiro módulo que tiver `historyBuilder` ou `contactPath`. A seção do Perfil (`historySectionBuilder`) vale para todos. Quem precisar disso para um segundo módulo pode propor a mudança em `app/` numa issue.

Na rota vai só o necessário para abrir a tela, nunca conteúdo do usuário. Dados vão no `extra`, conferidos pelo tipo.

### 7. Registre o módulo

Em `app/lib/app/module_registry.dart`, monte as implementações e acrescente o módulo à lista. A ordem da lista é a ordem do menu:

```dart
List<ToolModule> registeredModules(
  AppDatabase database,
  PrivateFolder folder, {
  FileSharer? sharer,       // os opcionais são trocas feitas nos testes
  ...
}) {
  return [
    _qrGenerator(...),                // como já está
    _pdfTools(...),                   // como já está
    _docScanner(...),                 // como já está
    _suaFerramenta(database, folder), // a nova
  ];
}
```

Se a ferramenta já aparece em "Em breve", use o mesmo `id` de `app/lib/app/menu/planned_tools.dart`: o módulo registrado ocupa o lugar do item planejado.

### 8. Teste

Cubra domínio, `data/`, ViewModels e telas, como na tabela de testes. Rode `flutter test` e confira que `dependency_rules_test.dart` continua passando. Nos testes de `app/`, procure o módulo pelo `id`, nunca pela posição na lista.

## Dúvidas

Abra uma issue com a pergunta. As decisões de arquitetura e os motivos de cada escolha estão no [README](README.md) e em [docs/ARQUITETURA.md](docs/ARQUITETURA.md).
