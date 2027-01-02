# Arquitetura - Open Tool

Status: aprovado em 2026-12-28, com os componentes escolhidos pelo Luis
Versão 1.6 · 30/12/2026 · atende ao `docs/PRD.md` 1.6

## 1. Fatores que decidem
- Tudo funciona sem internet, sem conta e sem servidor.
- Os módulos são independentes e entram um por vez: QR Code, depois PDF.
- Vários agentes podem trabalhar em paralelo sem mexer nos mesmos arquivos.
- O repositório é público, sob Apache 2.0. As dependências precisam ter licença compatível.
- O Luis pediu SOLID, Arquitetura Limpa e gerenciamento de estado bem aplicados.
- Projeto pessoal: cada camada extra precisa se justificar.

## 2. Opções comparadas
As duas usam Arquitetura Limpa por módulo e nenhum backend. A diferença está em estado, navegação e dados.

| Critério | A: Provider, Navigator e arquivo JSON | B: Riverpod, go_router e Drift |
|---|---|---|
| Aderência ao PRD | Alta; Provider já era a proposta do Luis | Alta |
| Complexidade | Menor, próxima do SDK | Maior: mais conceitos e geração de código |
| Custo mensal | Zero | Zero |
| Offline | Total | Total |
| Testabilidade | Alta, com fakes das interfaces | Alta, com troca de providers nos testes |
| Estado assíncrono | Escrito à mão, com estados `sealed` | Pronto na biblioteca |
| Histórico | Suficiente para uma lista curta | Melhor para busca, filtros e muitos registros |
| Saída futura | Fácil: domínio não conhece Provider nem JSON | Fácil no domínio; telas ficam presas ao Riverpod |

**Decisão do Luis:** uma combinação das duas, com **Provider, go_router e SQLite**. O projeto é aberto e deve receber novas ferramentas e telas da comunidade. O go_router e o SQLite acompanham esse crescimento, e o Provider atende bem ao estado do app. O custo aceito é ter mais estrutura no início do que a primeira ferramenta exige.

O SQLite usa `sqflite` em vez de Drift, para dispensar geração de código e facilitar contribuições. As justificativas de cada componente estão no `README.md`.

## 3. Decisões

| Tema | Escolha | Por quê | O que perdemos | Quando rever |
|---|---|---|---|---|
| Arquitetura de código | Arquitetura Limpa por módulo, com MVVM na apresentação | Isola regra de plugin e permite trabalho paralelo | Mais arquivos que um app em camada única | Se os módulos ficarem só repassando chamada |
| Gerenciamento de estado | `ChangeNotifier` com Provider e estados `sealed` | Simples e já previsto no PRD | Cuidado manual com assincronismo e `dispose` | Muito estado compartilhado entre módulos |
| Navegação | `go_router` | Cada módulo declara as próprias rotas; o projeto vai ganhar telas | Uma dependência a mais | Não previsto |
| Barra de navegação | Rota com abas do `go_router` e desfoque do próprio Flutter (`BackdropFilter`) | Mantém o estado de cada aba e não adiciona pacote | O vidro é uma aproximação do efeito nativo do iOS | Se o desfoque pesar em um aparelho real |
| Preferências | `shared_preferences` | Tema e favoritos | Não serve para dado sensível | Não previsto |
| Dados locais | SQLite com `sqflite`, atrás de interface | Consultas, transações e migrações conforme surgem ferramentas | Migrações escritas e testadas à mão | Muitas consultas complexas: avaliar Drift |
| Backend e autenticação | Nenhum | Requisito do PRD | Sem sincronização | QR Code dinâmico |
| Matriz do QR Code | Pacote `qr` | Só calcula a matriz; o desenho fica com o app | Escrever o desenho em PNG e SVG | Não previsto |
| Verificação de leitura | Detector da Apple, em Swift, via Pigeon | Leu corretamente os casos testados e não adiciona biblioteca | Precisa de outra implementação no Android | Início do Android |
| Plataforma | iOS 15 ou superior, testado no simulador | Mínimo atual do projeto; o app compila com ele | iOS antigos | Exigência de algum pacote |

### Evidências do teste de viabilidade (28/12/2026)
Feito em cópia temporária, sem alterar o app.
- Os pacotes escolhidos resolvem juntos e o app compila para o simulador do iOS.
- Rota com go_router, tela com Provider e migração de banco com `sqflite` passaram em testes automatizados.
- 25 de 25 códigos foram lidos pelo detector da Apple em um Mac: link, texto com acento e emoji, Wi-Fi, contato e texto longo, cada um sem logo e com logo quadrado de 20% a 35% da largura, com correção de erro alta.
- O pacote `zxing2` 0.2.4 leu acentos e emojis de forma errada. Por isso foi descartado na verificação.
- O teste com zxing2 não leu cinza-claro sobre branco nem código claro sobre fundo escuro. Isso sustenta o aviso de contraste e a regra de código mais escuro que o fundo.
- **Ainda não testado:** o detector dentro do app, no simulador, e a leitura pela câmera de um iPhone.

## 4. Diagrama do sistema
```mermaid
flowchart LR
  subgraph app[app: composição, tema, navegação]
    R[Registro de módulos]
  end
  subgraph qr[features/qr_generator]
    P[presentation] --> D[domain]
    I[data] --> D
  end
  R --> P
  R --> I
  I --> L[pacote qr]
  I --> F[SQLite e arquivos locais]
  I --> S[Swift via Pigeon]
```

## 5. Estrutura de pastas
```
app/
├── lib/
│   ├── main.dart
│   ├── app/                  # composição, registro de módulos, tema, navegação, menu, Perfil
│   ├── core/                 # Result, Failure, banco de dados e contratos usados por vários módulos
│   ├── shared/               # widgets e utilitários com pelo menos dois usos reais
│   └── features/
│       ├── doc_scanner/                   # mesmas pastas, sem banco
│       ├── pdf_tools/                     # mesmas pastas, sem banco
│       └── qr_generator/
│           ├── qr_generator_module.dart   # o ToolModule do módulo
│           ├── domain/
│           ├── data/
│           └── presentation/
├── pigeons/                  # definição da ponte com o Swift
├── ios/
└── test/                     # espelha lib/
```

Regras de dependência:
- `presentation → domain ← data`. Só `app/` conhece as implementações.
- `domain/` é Dart puro.
- O `<módulo>_module.dart` liga as telas às rotas: pode usar `domain/` e `presentation/`, nunca `data/`. As implementações chegam pelo construtor, montadas em `app/`.
- Um módulo não importa outro.
- Um teste automatizado lê os imports e falha se uma dessas regras for quebrada.

**Módulo novo sem alterar os existentes:** cada um expõe um `ToolModule` (nome, categoria, ícone, rotas e migrações do banco). O menu lista o que estiver registrado em `app/`. O módulo também pode declarar `shortcuts` (caminho, nome e ícone), que aparecem na placa do início e abrem a rota com a placa virando. Cada atalho pode informar o título da tela que abre e a largura que o seu nome pede, e o módulo pode dar a cor da própria placa (`plateColor`); sem isso, valem "Criar: nome" e o azul.

**Menu:** as ferramentas planejadas ficam em uma lista simples em `app/`, só com nome e ícone, sem rota. Quando o módulo é registrado, ele ocupa o lugar do item planejado.

**Abas:** Menu, Histórico e Perfil. As telas de uma ferramenta abrem por cima, sem a barra. O `ToolModule` pode oferecer a sua tela de histórico, e a aba Histórico mostra a do módulo de QR Code enquanto ele for o único. Também pode oferecer a seção do histórico no Perfil e uma limpeza que `app/` chama depois da primeira tela, sem esperar por ela. Quando o app volta à frente, `app/` chama o `onResume` de cada módulo, para o que venceu enquanto ele estava suspenso.

**Perfil e QR Code:** os módulos não se conhecem. `app/` lê o Perfil e abre a rota de contato do QR Code já preenchida.

## 6. Modelo de dados

| Entidade | Conteúdo | Regras |
|---|---|---|
| `QrContent` | `LinkContent`, `TextContent`, `WifiContent`, `ContactContent` | Válida desde a criação; cada tipo sabe gerar seu texto com o escape correto |
| `QrStyle` | Cor do código, cor do fundo, logo opcional | Código mais escuro que o fundo; contraste mínimo de 4,5:1, abaixo disso o app avisa; logo de até 25% da largura |
| `QrMatrix` | Tamanho e módulos claros ou escuros | Sempre com correção de erro alta |
| `Profile` | Nome, telefone e e-mail, todos opcionais | Um só por aparelho, sem conta. Fica em `app/` e nunca aparece em log |
| `HistoryEntry` | Identificador, data, conteúdo e estilo | Senha de Wi-Fi nunca é gravada; ao reabrir, o app pede a senha |

O limite de 25% para o logo é menor que os 35% testados, como margem para impressão ruim e distância. 

**Local dos dados:** banco e logos ficam em uma pasta própria dentro de Application Support, marcada para não entrar no backup. A marca vai na pasta, para cobrir também os arquivos auxiliares do SQLite. O Flutter não oferece isso, então é um trecho em Swift via Pigeon. Se a marca falhar, o app não grava dados pessoais e avisa.

**Banco:** um único arquivo SQLite, aberto em `core/`. Cada módulo é dono das suas tabelas, com o nome do módulo como prefixo, e não lê as de outro.

| Tabela | Colunas | Índice |
|---|---|---|
| `qr_history` | `id` (texto, chave), `created_at` (inteiro, UTC), `type` (texto), `content` (JSON), `style` (JSON), `logo_path` (texto, opcional) | `created_at` |
| `app_profile` | `id` (inteiro, sempre 1), `name`, `phone`, `email` (textos, opcionais) | Nenhum |

Na abertura, o banco liga `secure_delete`, para o apagado não continuar no arquivo, e guarda os temporários do SQLite na memória.

Migrações são numeradas a partir de 1 para cada dono (um módulo ou `app/`), nunca editadas depois de publicadas, e cada uma tem teste. A tabela `schema_migrations` guarda o que cada dono já aplicou, então um módulo novo entra a qualquer momento. Banco mais novo que o código não é aberto. Consultas são parametrizadas e com limite de página. Apagar um item também apaga o logo salvo.

## 7. Contratos
Ficam em `domain/` de cada módulo, ou em `core/` quando vários módulos usam, e retornam `Result<T>`.

| Interface | Operação | Falhas esperadas |
|---|---|---|
| `QrEncoder` | `encode(QrContent)` → `QrMatrix` | Conteúdo acima da capacidade |
| `QrExporter` | `export(QrMatrix, QrStyle, formato, tamanho)` → arquivo | Falta de espaço, logo inválido |
| `QrReadabilityChecker` | `check(imagem, texto esperado)` → legível ou não | Verificação indisponível |
| `LogoPicker` | `pick()` → imagem ou cancelado | Permissão negada, formato não aceito |
| `FileSharer` (`core/sharing`) | `share(arquivos)` → concluído ou cancelado, numa só folha, com nome sugerido opcional | Compartilhamento indisponível, falta de espaço para a cópia com o nome |
| `ExportedFiles` (`core/sharing`) | `discard(caminho)` (apaga já) e `discardLater(caminho)` (apaga depois do compartilhamento) | Nenhuma: o que sobrar sai na próxima abertura |
| `HistoryRepository` | `list` (página a partir do último item, sem logos), `loadLogo`, `save`, `delete`, `clear` | Leitura ou gravação |
| `HistoryPreference` | `isEnabled`, `setEnabled` | Leitura ou gravação |
| `PdfReader` | `read(arquivo)` → páginas, tamanho e o que pode se perder; `thumbnail` | Senha, corrompido, restrição, páginas demais, memória |
| `PdfWriter` | `merge`, `split` e `organize`, com andamento e cancelamento | Falta de espaço ou memória, cancelado |
| `ImagePdfBuilder` | `build(imagens, tamanho da página)` → PDF | Imagem não aceita, espaço, memória, cancelado |
| `ImageThumbnailer` | `thumbnail(imagem, maior lado)` → imagem pequena | Imagem não aceita, memória, cancelado |
| `PdfFilePicker` | `pickPdfs`, `pickImages(origem)` e `discard` das cópias | Falta de espaço, cancelado, leitura |
| `PhotoPicker` (`core/photos`) | `pickImages(origem)`, da galeria ou dos Arquivos, e `discard` das cópias | Falta de espaço, cancelado, leitura |
| `TemporaryFiles` (`core/files`) | Classe, não interface: a pasta temporária de um módulo, com `newFilePath`, `contains`, `deleteAll`, `deleteExpiredFiles` e o que `ExportedFiles` pede | Falta de espaço ao criar a pasta |
| `DocumentCamera` | `scan()` → um arquivo por página, ou lista vazia na desistência | Câmera indisponível, permissão negada, espaço, memória |
| `PageProcessor` | `inspect`, `detectCorners`, `preview` e `discard` | Imagem não aceita, memória, cancelado |
| `ScanExporter` | `export(pedido)` → um PDF ou um JPEG por página, com andamento e cancelamento | Página não aceita, espaço, memória, cancelado |

Se a verificação estiver indisponível, o app avisa que não conseguiu conferir e permite exportar.

## 8. Padrões
- SOLID, camadas, estado, testes e o passo a passo de um módulo novo estão no `CONTRIBUTING.md`, para quem contribui sem os agentes. A skill `padroes-flutter` dos agentes segue as mesmas regras.
- Falha esperada volta como `Result`. Exceção de plugin é convertida em `data/`.
- Injeção pelo construtor, montada com Provider em `app/`.
- Textos da interface em arquivos de tradução, em português do Brasil.
- Arquivos temporários ficam em pasta própria. O que não chegou a ser compartilhado é apagado na hora. O compartilhado é apagado 10 minutos depois (ou quando o app voltar à frente, se o prazo venceu com ele suspenso), ou na próxima abertura: o iOS não garante que o destino já copiou o arquivo quando a folha fecha.
- `core/files` tem a classe de pasta temporária, e `core/photos`, o seletor de imagens (PHPicker e `file_selector`), usados pelo PDF e pelo digitalizador. Cada módulo tem a sua pasta e a sua instância do seletor, montadas em `app/`.
- O digitalizador usa uma só instância da pasta `doc_scanner` (prefixo `scan_`) para a câmera, o seletor, o processamento, a exportação e a limpeza: a abertura apaga a pasta e a volta à frente apaga o compartilhado que venceu. Cada arquivo gerado tem nome único.
- O PDF tem uma pasta temporária própria, `pdf_tools`, e uma só instância de `PdfTemporaryFiles` para o gravador, o seletor e as telas. A abertura apaga essa pasta e as sobras do seletor de documentos; a volta à frente apaga o compartilhado que venceu.
- Nenhum log com conteúdo do QR Code ou do Perfil, nem nomes de arquivos.
- `ios/Runner/PrivacyInfo.xcprivacy` declara as APIs de motivo obrigatório: espaço em disco (`E174.1`), `UserDefaults` (`CA92.1`) e dados de arquivos do app (`C617.1`). Sem rastreamento e sem coleta. O identificador do app é `com.luis.opentool`.
- A barra de vidro usa fundo opaco quando o iOS pede mais contraste.
- **Testes:** unidade para domínio, ViewModel e dados; widget para os fluxos principais; leitura de todos os tipos de QR Code no simulador.
- **CI:** formatação, análise, testes e varredura de segredos em todo PR. A compilação para o simulador do iOS está desligada por decisão do Luis, para não gastar à toa: ela é feita uma vez no Mac antes do merge. Para religar no CI, crie a variável `BUILD_IOS_NO_PR` com o valor `true`; ela continua pulando PRs para a `main` que só mudam `docs/`, `README.md`, `CLAUDE.md`, `LICENSE`, `CONTRIBUTING.md` ou `CODE_OF_CONDUCT.md`. Sem assinatura nem envio a lojas.
- **Proibido:** acesso à rede, telemetria, dependência fora da seção 9 e regra de negócio em widget.

## 9. Pacotes
Verificados no pub.dev em 28/12/2026. Todos declaram suporte a iOS.

| Pacote | Uso | Versão e data | Licença |
|---|---|---|---|
| `provider` | Estado e injeção | 6.1.6, 10/12/2026 | MIT |
| `qr` | Matriz do QR Code | 4.0.1, 29/10/2026 | BSD-3 |
| `share_plus` | Folha de compartilhamento | 13.3.1, 01/10/2026 | BSD-3 |
| `image_picker` | Logo da galeria (o PDF usa um seletor próprio) | 1.2.4, 06/10/2026 | Apache 2.0 e BSD-3 |
| `go_router` | Navegação | 18.2.1, 14/12/2026 | BSD-3 |
| `sqflite` | Banco SQLite | 2.4.8, 18/12/2026 | BSD-2 |
| `shared_preferences` | Preferências | 2.5.6, 05/10/2026 | BSD-3 |
| `path_provider` | Pastas do app | 2.1.7, 17/12/2026 | BSD-3 |
| `file_selector` | Escolher PDFs e imagens (etapa do PDF) | 1.1.0 | BSD-3 |
| `package_info_plus` | Versão na tela Sobre | 10.2.2, 01/10/2026 | BSD-3 |
| `material_ui` | Componentes visuais, já no projeto | 1.14.0, 14/12/2026 | BSD-3 |
| `flutter_localizations` e `intl` | Textos traduzíveis | Versões do SDK do Flutter | BSD-3 |
| `pigeon` (desenvolvimento) | Ponte tipada com o Swift | 31.1.0, 18/12/2026 | BSD-3 |
| `sqflite_common_ffi` (desenvolvimento) | Testes do banco sem simulador | 2.4.8, 11/12/2026 | BSD-2 |
| `integration_test` (desenvolvimento) | Testes no simulador | Versão do SDK do Flutter | BSD-3 |
| `flutter_lints` (desenvolvimento) | Análise, já no projeto | 6.0.0, 27/05/2025 | BSD-3 |

**Descartados:** `qr_flutter` (última versão em maio de 2023) e `zxing2` (erro com acentos). OpenCV e FFI, previstos no PRD 1.0, só entram se o digitalizador precisar.

### Motor de PDF
Decisão: **PDFKit e CoreGraphics, do próprio iOS**, pela ponte do Pigeon. O `file_selector` 1.1.0 (BSD-3, equipe do Flutter) entra para escolher os arquivos. As fotos da galeria vêm por um seletor próprio em Swift (PHPicker, do iOS), que entrega os bytes originais, porque o `image_picker` regrava o JPEG.

Teste de viabilidade feito em 29/12/2026, com PDFs fictícios, no Mac e no simulador (iOS 18.2):

| Critério | PDFKit e CoreGraphics | `pdfrx_engine` 0.11.1 (PDFium) |
|---|---|---|
| Tamanho a mais no app | 67 KB | 7,5 MB |
| Dependência nova | Nenhuma | Pacote, binário de terceiro e `http` |
| Unir, extrair, reordenar, girar e excluir | Funciona | A API pública salvou o arquivo sem a mudança ao reordenar e excluir; exige chamar o PDFium direto |
| Unir 300 páginas (134 MB), no Mac | 1,9 s e 470 MB de memória | 2,3 s e 910 MB pela API pública; 0,23 s e 324 MB pelo PDFium direto |
| Miniatura, no simulador | 12,6 ms por página | 8,9 ms por página |
| Android | Precisa de outro motor | Atende, segundo o pacote |
| Teste no CI (Linux) | Só com um motor falso | Deve funcionar, não testado |

**Por quê:** o app sai primeiro no iOS, não ganha dependência e continua pequeno. **O que se paga:** o Android vai precisar de outro motor, atrás da mesma interface, e os testes do motor real rodam no Mac.

**Cuidados da implementação:**
- Editar uma cópia do documento original em vez de montar um novo, para manter marcadores, links e dados.
- Retirar links e marcadores das páginas excluídas antes de gravar: o PDFKit os redireciona para a página 1.
- Remover o EXIF das fotos antes de pôr no PDF, com teste automatizado: sem isso, a localização vai junto.
- Conferir o espaço livre antes de gravar: o PDFKit só informa que falhou, sem o motivo.
- Avisar em entradas muito grandes: 400 MB chegaram a usar 1,1 GB de memória no Mac.

**Não medido:** iPhone real, falta de memória e PDFs reais de terceiros.

### Digitalizador
Decidido pelo Luis em 30/12/2026: opção A, a câmera de documentos da Apple. Tudo vem do próprio iOS, pela ponte do Pigeon, sem dependência nova. Os recursos foram conferidos no SDK do iOS instalado no Mac; o comportamento ainda passa por um teste de viabilidade.

| Peça | Recurso do iOS | Desde |
|---|---|---|
| Câmera de documentos, com bordas e foto automáticas e várias páginas | `VNDocumentCameraViewController` (VisionKit) | iOS 13 |
| Encontrar a folha numa foto já tirada | `VNDetectDocumentSegmentationRequest` (Vision) | iOS 15 |
| Recortar e endireitar pelos quatro cantos | `CIPerspectiveCorrection` (Core Image) | iOS 13 |
| Cores vivas e Clarear: tiram a sombra dividindo a página pela luz do papel, medida só no que parece papel | Core Image e contas próprias em `ScannerImage.swift` | iOS 14 |
| Tons de cinza e preto e branco (limiar local) | Filtros do Core Image, sobre a mesma luz do papel | iOS 14 |
| PDF com as páginas | O gerador de imagens para PDF da etapa anterior (P-06) | já no app |

Duas formas de fotografar:

| Critério | A: câmera de documentos da Apple | B: câmera própria |
|---|---|---|
| Código novo | Pouco: abrir a tela da Apple e receber as páginas | Muito: câmera, contorno ao vivo, foco, foto automática |
| Qualidade da detecção | A da Apple, já ajustada | A que conseguirmos ajustar |
| Visual | O da Apple, em português, fora do nosso visual | O nosso |
| Ajustar os cantos depois | Só dentro da tela da Apple, antes de voltar ao app | A qualquer momento, porque a foto original fica guardada |
| Teste | Só no iPhone, nos dois casos: o simulador não tem câmera | Só no iPhone |

**Decisão: A.** A detecção da Apple é a parte mais difícil e já vem pronta. O ajuste dos cantos e os filtros da nossa tela são feitos de qualquer forma, porque as fotos da galeria (RF-30) precisam deles. Se o visual da câmera incomodar, a B entra depois atrás da mesma interface, sem mudar o resto.

**Primeira medição, no Mac, com uma página fictícia de 1200 × 1600:** o `CIDocumentEnhancer` levou o fundo de 0,63 (lado com sombra) e 0,82 para 0,96 e 0,94, com o texto legível, em 171 ms. O `VNDetectDocumentSegmentationRequest` achou os quatro cantos de uma folha em perspectiva sobre uma mesa escura com confiança de 0,99 e erro abaixo de 1% da imagem.

**A conferir no teste de viabilidade, no simulador e no iPhone:** se a tela da Apple devolve a página já recortada e com o filtro dela; o tempo do recorte e do filtro numa foto de 12 MP; a memória de 20 páginas; e fotos reais com sombra e papel amassado.

**Cuidados da implementação:**
- Pedir a câmera só quando a pessoa toca em Câmera, "Fotografar" ou "Fotografar mais", e não ao abrir o digitalizador, com o texto `NSCameraUsageDescription` em português.
- "Abrir os Ajustes" é um método fixo da ponte, que só usa `UIApplication.openSettingsURLString`.
- Remover os dados da foto (EXIF, localização) antes de exportar, com teste automatizado, como no PDF.
- Guardar as páginas numa pasta temporária própria, `doc_scanner`, com a classe de pasta temporária que a S-03 leva para `core/`, e apagar ao exportar, ao sair e na abertura do app.
- Cobrir a tela no seletor de apps, porque documentos costumam ter dados pessoais.

