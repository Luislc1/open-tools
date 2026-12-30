# Tasks - Open Tool, etapa digitalizador

Status: aprovado pelo Luis em 2026-12-30
Requisitos: RF-25 a RF-30 do `docs/PRD.md`. Tecnologia: câmera de documentos da Apple (`VNDocumentCameraViewController`), Vision e Core Image pela ponte do Pigeon, sem dependência nova (`docs/ARQUITETURA.md`, seção "Digitalizador"; opção A escolhida pelo Luis em 30/12/2026).
Cada task tem uma issue no GitHub, e as issues são a fonte de verdade do andamento.

## Visão geral

| Onda | Task | Agente | Depende de | Requisitos |
|---|---|---|---|---|
| 0, em paralelo | S-01 Desenhar as telas do digitalizador | `ux-ui` | | RF-25 a RF-30 |
| 0, em paralelo | S-02 Criar o domínio do digitalizador | `flutter-dev` | | RF-25 a RF-30 |
| 1, uma por vez | S-03 Levar para `core/` e `shared/` o que o PDF e o digitalizador dividem | `flutter-dev` | S-02 | RF-29, RF-30 |
| 1, uma por vez | S-04 Abrir a câmera de documentos no Swift | `flutter-dev` | S-02, S-03 | RF-25 |
| 1, uma por vez | S-05 Recortar, filtrar e exportar no Swift | `flutter-dev` | S-04 | RF-26, RF-27, RF-29 |
| 2, em paralelo | S-06 Tela de revisão, filtros e exportação | `flutter-dev` | S-01, S-05 | RF-25, RF-27 a RF-29 |
| 2, em paralelo | S-07 Tela de ajustar os cantos e fotos já tiradas | `flutter-dev` | S-01, S-05 | RF-26, RF-30 |
| 3, uma por vez | S-08 Integrar o módulo e documentar | `flutter-dev` | Ondas 1 e 2 | RF-25 a RF-30 |

**Em todo PR:** CI verde, validação do `qa`, revisão do `cybersec` e ok do Luis antes do merge.

**Compilação:** os agentes não compilam o app a cada rodada. Só as tasks com código Swift (S-03, S-04 e S-05) compilam e rodam o teste de integração no simulador "Open Tool testes", uma vez por entrega. Eu compilo uma vez antes de cada merge.

**Câmera:** o simulador não tem câmera. Lá, o app mostra o aviso de câmera indisponível, e o resto do fluxo é testado com fotos fictícias geradas pelos testes ou pela galeria. A câmera de verdade é conferida pelo Luis no iPhone dele, pelo TestFlight, antes do merge da S-08.

**Fotos de teste:** só imagens geradas pelos próprios testes, com conteúdo fictício. Nenhuma foto real de documento no repositório.

## Onda 0

### S-01 Desenhar as telas do digitalizador
- **Status:** feita ([PR #83](https://github.com/Luislc1/open-tools/pull/83)).
- **Objetivo:** as telas seguirem a direção Placa de balcão antes do código.
- **Arquivos:** `docs/design/telas/**`, `docs/design/icones/**`, `docs/design/identidade.md` e `docs/design/tokens.json` (só a cor da placa nova e os contrastes dela).
- **Critérios de aceite:**
  - [ ] Cor própria da placa, diferente do azul do QR Code, do verde do PDF e do vermelho de erro, com contraste conferido nos dois temas.
  - [ ] Placa Digitalizar no menu, com os atalhos Câmera e Fotos.
  - [ ] Câmera indisponível e permissão negada, com o caminho para os Ajustes do iPhone.
  - [ ] Revisão: páginas em grade, reordenar por arrastar, girar, excluir, fotografar mais e confirmar a saída sem exportar.
  - [ ] Filtros Original, Realçar, Tons de cinza e Preto e branco, com prévia de cada um e a escolha entre "esta página" e "todas".
  - [ ] Ajustar os cantos: quatro alças, lupa ao arrastar, voltar ao recorte automático e uso pelo VoiceOver.
  - [ ] Exportar em PDF ou JPEG, com nome sugerido, andamento com cancelar, falta de espaço e foto que não dá para usar.
  - [ ] Telas claras e escuras, com fonte em 200% e 320 pontos de largura.

### S-02 Criar o domínio do digitalizador
- **Status:** feita ([PR #82](https://github.com/Luislc1/open-tools/pull/82)).
- **Objetivo:** regras do digitalizador em Dart puro, testáveis sem o iOS.
- **Arquivos:** `app/lib/features/doc_scanner/domain/**`, testes e fakes correspondentes.
- **Critérios de aceite:**
  - [ ] `ScanPage` (arquivo de trabalho, quatro cantos, rotação e filtro) e `ScanSession` com reordenar, girar, excluir, acrescentar e aplicar o filtro a uma página ou a todas.
  - [ ] Cantos validados: dentro da imagem, formando um quadrilátero convexo e com tamanho mínimo; canto inválido mostra o motivo e não troca o recorte atual.
  - [ ] Nomes sugeridos: `documento-dd-mm-aaaa.pdf` e, em JPEG, `documento-dd-mm-aaaa-01.jpg` em diante.
  - [ ] Interfaces `DocumentCamera`, `PageProcessor` e `ScanExporter`, com falhas tipadas: câmera indisponível, permissão negada, cancelado, foto que não abre, falta de espaço e falta de memória.
  - [ ] Andamento e cancelamento descritos no contrato, inclusive "a gravação final já começou", como no PDF.
- **Testes:** unidade, com cantos inválidos, limites e a sessão vazia.

## Onda 1

### S-03 Levar para `core/` e `shared/` o que o PDF e o digitalizador dividem
- **Status:** feita ([PR #84](https://github.com/Luislc1/open-tools/pull/84)).
- **Objetivo:** o digitalizador usar a mesma pasta temporária, o mesmo seletor de fotos e a mesma capa de privacidade do PDF e do QR Code, sem um módulo importar o outro. É o segundo uso real, como pede a regra de `shared/` e `core/`.
- **Arquivos:** `app/lib/core/files/**`, `app/lib/core/photos/**`, `app/pigeons/photos.dart` (novo), `app/pigeons/pdf.dart`, `app/ios/Runner/Photo*.swift`, `app/ios/Runner/PdfPhotoPicker.swift`, `app/ios/Runner/AppDelegate.swift`, `app/ios/Runner.xcodeproj/project.pbxproj`, `app/lib/shared/widgets/privacy_cover.dart`, `app/lib/features/qr_generator/presentation/**` (só os imports), `app/lib/features/pdf_tools/**` (só imports, classes movidas e a capa nas telas), `app/lib/app/module_registry.dart`, `app/integration_test/pdf_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] A pasta temporária vira uma classe de `core/` com o nome da pasta como parâmetro; o PDF continua em `pdf_tools`, com o mesmo comportamento.
  - [ ] O seletor de fotos (PHPicker) ganha ponte própria em `core/`, sem pedir permissão da fototeca e com os bytes originais.
  - [ ] `core/photos` também escolhe imagens pelos Arquivos, com o `file_selector`.
  - [ ] `PrivacyCover` vai para `shared/` e passa a cobrir também as telas do PDF no seletor de apps (pendência da etapa anterior).
  - [ ] As suítes do QR Code e do PDF continuam passando sem mudar os testes de comportamento.

### S-04 Abrir a câmera de documentos no Swift
- **Status:** feita ([PR #85](https://github.com/Luislc1/open-tools/pull/85)).
- **Objetivo:** fotografar uma ou mais páginas com a câmera de documentos da Apple.
- **Arquivos:** `app/pigeons/scanner.dart` (novo), `app/ios/Runner/Scanner*.swift`, `app/ios/Runner/AppDelegate.swift`, `app/ios/Runner.xcodeproj/project.pbxproj`, `app/ios/Runner/Info.plist` (só `NSCameraUsageDescription`), `app/lib/features/doc_scanner/data/camera/**`, `app/integration_test/scanner_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Cada página vira um JPEG na pasta temporária `doc_scanner` assim que volta da câmera, sem guardar todas na memória e sem os dados da foto.
  - [ ] Desistir devolve lista vazia; câmera indisponível (simulador) e permissão negada voltam como falhas tipadas.
  - [ ] Texto da permissão em português, com a frase aprovada "O Open Tool não envia as fotos para lugar nenhum."
  - [ ] Registro na issue: se a câmera da Apple devolve a página já recortada e com o filtro dela, conferido no iPhone do Luis.
- **Testes:** unidade com câmera falsa no CI; integração no simulador para o caso de câmera indisponível.

### S-05 Recortar, filtrar e exportar no Swift
- **Status:** feita ([PR #86](https://github.com/Luislc1/open-tools/pull/86)).
- **Objetivo:** encontrar a folha, endireitar, aplicar o filtro e gerar o PDF ou os JPEGs.
- **Arquivos:** `app/pigeons/scanner.dart`, `app/ios/Runner/Scanner*.swift`, `app/ios/Runner/PdfImagePages.swift` e `app/ios/Runner/PdfJpeg.swift` (só para reaproveitar, sem mudar o comportamento do PDF), `app/ios/Runner.xcodeproj/project.pbxproj`, `app/lib/features/doc_scanner/data/processing/**`, `app/lib/features/doc_scanner/data/export/**`, `app/integration_test/scanner_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Encontra os quatro cantos com `VNDetectDocumentSegmentationRequest`; sem folha encontrada, devolve a imagem inteira como recorte.
  - [ ] Recorta e endireita com `CIPerspectiveCorrection`; aplica a rotação e o filtro (Realçar com `CIDocumentEnhancer`).
  - [ ] Prévia reduzida, pedida sob demanda e cancelável; o arquivo final na resolução original.
  - [ ] PDF com uma página por imagem, usando o gerador de imagens da etapa do PDF; JPEG de alta qualidade, um por página; nenhum dado da foto nos arquivos, com teste automatizado.
  - [ ] Confere o espaço livre antes de gravar; andamento e cancelamento; foto acima de 100 MP recusada com motivo.
- **Testes:** integração no simulador com fotos geradas no teste (folha em perspectiva sobre fundo escuro, sombra, EXIF com localização fictícia), conferindo os cantos com tolerância, o tamanho das páginas e a ausência de metadados.

## Onda 2

### S-06 Tela de revisão, filtros e exportação
- **Status:** feita ([PR #88](https://github.com/Luislc1/open-tools/pull/88)).
- **Objetivo:** o fluxo principal do digitalizador, seguindo a S-01.
- **Arquivos:** `app/lib/features/doc_scanner/presentation/review/**`, `app/lib/l10n/**` (só as chaves novas com prefixo `scanner`), testes correspondentes.
- **Critérios de aceite:**
  - [ ] Abre a câmera ao entrar pelo atalho Câmera; mostra o aviso de câmera indisponível ou de permissão negada sem travar.
  - [ ] Reordenar, girar, excluir e fotografar mais; sair sem exportar pede confirmação.
  - [ ] Filtro com prévia, para uma página ou para todas, sem alterar a foto original até exportar.
  - [ ] Exportar em PDF ou JPEG pela folha do iOS, com nome sugerido; andamento depois de 300 ms, cancelar, e mensagem clara para falta de espaço ou memória.
  - [ ] Capa de privacidade no seletor de apps; fonte em 200%, dois temas, 320 pontos, VoiceOver e Reduzir Movimento.
- **Testes:** widget e ViewModel com câmera e processador falsos.

### S-07 Tela de ajustar os cantos e fotos já tiradas
- **Status:** feita ([PR #87](https://github.com/Luislc1/open-tools/pull/87)).
- **Objetivo:** corrigir o recorte de qualquer página e digitalizar fotos da galeria ou dos arquivos.
- **Arquivos:** `app/lib/features/doc_scanner/presentation/crop/**`, `app/lib/features/doc_scanner/presentation/import/**`, `app/lib/l10n/**` (só as chaves novas com prefixo `scannerCrop` ou `scannerImport`), testes correspondentes.
- **Critérios de aceite:**
  - [ ] Quatro alças que começam no recorte automático, lupa ao arrastar, voltar ao automático e cantos inválidos recusados com motivo.
  - [ ] Ajuste pelo VoiceOver, com ações para mover cada canto.
  - [ ] Fotos da galeria (seletor da S-03) e dos arquivos passam pelo ajuste, pelo filtro e pela exportação, como as da câmera.
  - [ ] Fonte em 200%, dois temas, 320 pontos e Reduzir Movimento.
- **Testes:** widget e ViewModel com processador falso.

## Onda 3

### S-08 Integrar o módulo e documentar
- **Objetivo:** o digitalizador aparecer no menu e funcionar de ponta a ponta.
- **Arquivos:** `app/lib/features/doc_scanner/doc_scanner_module.dart`, `app/lib/app/**`, `app/integration_test/**`, `app/test/app/**`, `app/lib/l10n/**` (só chaves novas com prefixo `scanner` e o texto de privacidade do Perfil), `README.md`, `CONTRIBUTING.md`, `docs/ARQUITETURA.md`.
- **Critérios de aceite:**
  - [ ] `DocScannerModule` registrado com `id` `scanner`, ocupando o item "Digitalizar" de "Em breve", com os atalhos da S-01.
  - [ ] Limpeza da pasta `doc_scanner` na abertura e ao voltar ao app.
  - [ ] O texto de privacidade do Perfil cita as cópias temporárias do PDF e do digitalizador (pendência da etapa anterior).
  - [ ] Teste de integração com fotos fictícias: importar, ajustar, filtrar, exportar em PDF e em JPEG, e cancelar.
  - [ ] README com a situação e capturas do digitalizador; guia atualizado onde o terceiro módulo mudou algo.
  - [ ] Câmera conferida pelo Luis no iPhone, pelo TestFlight, antes do merge.
- **Fora:** texto pesquisável no PDF, assinatura e câmera própria (depois da primeira versão).

---

# Tasks - Open Tool, etapa PDF

Status: aprovado pelo Luis em 2026-12-29
Requisitos: RF-14 e RF-17 a RF-24 do `docs/PRD.md`. Motor: PDFKit e CoreGraphics pela ponte do Pigeon, e `file_selector` para escolher arquivos (`docs/ARQUITETURA.md`, seção 9).
Cada task tem uma issue no GitHub, e as issues são a fonte de verdade do andamento.

## Visão geral

| Onda | Task | Agente | Depende de | Requisitos |
|---|---|---|---|---|
| 0, em paralelo | P-01 Desenhar as telas do PDF e dos favoritos | `ux-ui` | | RF-14, RF-17 a RF-24 |
| 0, em paralelo | P-02 Criar o domínio do PDF | `flutter-dev` | | RF-17 a RF-24 |
| 1, uma por vez | P-03 Levar o compartilhamento para `core/` | `flutter-dev` | P-02 | RF-22 |
| 1, uma por vez | P-04 Ler PDFs e gerar miniaturas no Swift | `flutter-dev` | P-02 | RF-17, RF-20, RF-23 |
| 2, uma por vez | P-05 Gravar: unir, dividir e organizar | `flutter-dev` | P-04 | RF-18 a RF-20, RF-24 |
| 2, uma por vez | P-06 Criar PDF com imagens | `flutter-dev` | P-04 | RF-21, RF-24 |
| 2, uma por vez | P-14 Escolher fotos da galeria sem recompressão | `flutter-dev` | P-04, P-07 | RF-21 |
| 3, depois da P-11 | P-15 Miniaturas de imagens no Swift | `flutter-dev` | P-06, P-11 | RF-21 |
| 2, em paralelo | P-07 Escolher arquivos e cuidar dos temporários | `flutter-dev` | P-02, P-03 | RF-17, RF-22 |
| 3, em paralelo | P-08 Tela de unir | `flutter-dev` | P-01, P-05, P-07 | RF-18, RF-22 a RF-24 |
| 3, em paralelo | P-09 Tela de dividir | `flutter-dev` | P-01, P-05, P-07 | RF-19, RF-22 a RF-24 |
| 3, em paralelo | P-10 Tela de organizar páginas | `flutter-dev` | P-01, P-05, P-07 | RF-20, RF-22 a RF-24 |
| 3, em paralelo | P-11 Tela de imagens para PDF | `flutter-dev` | P-01, P-06, P-07 | RF-21, RF-22, RF-24 |
| 3, em paralelo | P-12 Favoritos no menu | `flutter-dev` | P-01 | RF-14 |
| 4, uma por vez | P-13 Integrar o módulo e documentar | `flutter-dev` | Ondas 2 e 3 | RF-17 a RF-24 |

**Em todo PR:** CI verde, validação do `qa`, revisão do `cybersec` e ok do Luis antes do merge.

**Compilação:** os agentes não compilam o app a cada rodada. Só as tasks com código Swift (P-04, P-05, P-06, P-14 e P-15) compilam e rodam o teste de integração no simulador, uma vez por entrega. Eu compilo uma vez antes de cada merge.

**PDFs de teste:** só arquivos gerados pelos próprios testes, com conteúdo fictício. Nenhum PDF real de terceiros no repositório.

## Onda 0

### P-01 Desenhar as telas do PDF e dos favoritos
- **Objetivo:** as telas do PDF seguirem a direção Placa de balcão antes do código.
- **Arquivos:** `docs/design/telas/**`, `docs/design/icones/**`, `docs/design/identidade.md`.
- **Critérios de aceite:**
  - [ ] Placa do PDF no menu, com os atalhos Unir, Dividir, Organizar e Imagens.
  - [ ] Lista de arquivos escolhidos (nome, páginas, tamanho), ordem por arrastar, remover.
  - [ ] Dividir com intervalos e "uma página por arquivo", com o erro do intervalo inválido.
  - [ ] Organizar com miniaturas: reordenar, girar, excluir, extrair e desfazer.
  - [ ] Imagens para PDF com ordem e tamanho da página (A4 ou da imagem).
  - [ ] Avisos do que pode se perder (assinatura, formulário, marcadores, links), andamento com cancelar, falta de espaço e arquivo que não dá para usar.
  - [ ] Favoritar uma ferramenta e o menu com favoritos no topo.
  - [ ] Telas claras e escuras, com fonte em 200% e 320 pontos de largura.

### P-02 Criar o domínio do PDF
- **Objetivo:** regras do PDF em Dart puro, testáveis sem o iOS.
- **Arquivos:** `app/lib/features/pdf_tools/domain/**`, testes e fakes correspondentes.
- **Critérios de aceite:**
  - [ ] `PdfSource` (nome, páginas, tamanho e o que pode se perder: assinatura, formulário, marcadores, links).
  - [ ] Intervalos como "1-3, 5" com validação e motivo do erro; "uma página por arquivo"; nomes em ordem.
  - [ ] Plano de páginas para organizar: reordenar, girar, excluir e extrair, com desfazer e sem permitir excluir todas.
  - [ ] Página de imagem: A4 ou tamanho da imagem, orientação correta e sem corte.
  - [ ] Interfaces `PdfReader`, `PdfWriter`, `PdfFilePicker` e `ImagePdfBuilder`, com falhas tipadas: senha, corrompido, restrição, falta de espaço, falta de memória e cancelado.
  - [ ] Andamento e cancelamento descritos no contrato, inclusive "a gravação final já começou".
- **Testes:** unidade, com intervalos inválidos, limites e desfazer.

## Onda 1

### P-03 Levar o compartilhamento para `core/`
- **Objetivo:** o PDF usar a mesma folha do iOS e a mesma limpeza de temporários do QR Code, sem um módulo importar o outro. É o segundo uso real, como pede a regra de `shared/` e `core/`.
- **Arquivos:** `app/lib/core/sharing/**`, `app/lib/features/qr_generator/**` (só os imports e as classes movidas), `app/lib/app/module_registry.dart`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] `FileSharer` e `ExportedFiles` saem do domínio do QR Code para `core/`, sem mudar o comportamento.
  - [ ] O nome sugerido do arquivo pode ser trocado na folha (RF-22).
  - [ ] A suíte do QR Code continua passando sem mudar os testes de comportamento.

### P-04 Ler PDFs e gerar miniaturas no Swift
- **Objetivo:** abrir um PDF escolhido e mostrar suas páginas.
- **Arquivos:** `app/pigeons/pdf.dart`, `app/ios/Runner/Pdf*.swift`, `app/lib/features/pdf_tools/data/reader/**`, `app/integration_test/pdf_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Informa páginas, tamanho e o que pode se perder, sem alterar o original.
  - [ ] Recusa com motivo: senha, corrompido e restrição de uso. PDF assinado é aceito, com aviso.
  - [ ] Miniaturas sob demanda, sem carregar o documento inteiro na memória.
- **Testes:** unidade com motor falso no CI; integração no simulador com PDFs gerados no teste.

## Onda 2

### P-05 Gravar: unir, dividir e organizar
- **Objetivo:** gerar os PDFs de RF-18 a RF-20 sobre uma cópia do original.
- **Arquivos:** `app/pigeons/pdf.dart`, `app/ios/Runner/Pdf*.swift`, `app/lib/features/pdf_tools/data/writer/**`, `app/integration_test/pdf_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Unir mantém o texto selecionável, as imagens e os dados do primeiro arquivo.
  - [ ] Dividir e excluir retiram links e marcadores que apontariam para páginas de fora.
  - [ ] O conteúdo das páginas excluídas não fica escondido no arquivo.
  - [ ] Confere o espaço livre antes de gravar; andamento e cancelamento; descarta o resultado se a gravação final já tiver começado.
- **Testes:** integração no simulador conferindo páginas, ordem, rotação, texto e links do arquivo gerado.

### P-06 Criar PDF com imagens
- **Objetivo:** uma imagem por página, sem dados da foto.
- **Arquivos:** `app/pigeons/pdf.dart`, `app/ios/Runner/Pdf*.swift`, `app/lib/features/pdf_tools/data/images/**`, `app/integration_test/pdf_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] JPEG entra sem recompressão; HEIC vira JPEG de alta qualidade; PNG aceito.
  - [ ] Orientação correta, sem corte, em A4 ou no tamanho da imagem.
  - [ ] Localização, data e demais metadados da foto não vão no arquivo, com teste automatizado.
- **Testes:** integração no simulador com imagens geradas no teste, inclusive com EXIF de localização fictícia.

### P-07 Escolher arquivos e cuidar dos temporários
- **Objetivo:** escolher PDFs e imagens sem tocar no original e sem deixar cópias.
- **Arquivos:** `app/lib/features/pdf_tools/data/picker/**`, `app/lib/features/pdf_tools/data/files/**`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] `file_selector` para PDFs e imagens; cancelar não gera erro.
  - [ ] Cópias de trabalho em pasta temporária própria, apagadas ao terminar, cancelar, falhar e na próxima abertura.
  - [ ] Nada de nome de arquivo ou conteúdo em log.

### P-14 Escolher fotos da galeria sem recompressão
Incluída em 30/12/2026, com o ok do Luis: o `image_picker` regrava o JPEG da galeria, e o RF-21 pede o JPEG sem perda.
- **Objetivo:** fotos da galeria chegarem com os bytes originais, por um seletor próprio em Swift (PHPicker), sem dependência nova.
- **Arquivos:** `app/pigeons/pdf.dart`, `app/ios/Runner/Pdf*.swift`, `app/ios/Runner/AppDelegate.swift`, `app/ios/Runner.xcodeproj/project.pbxproj`, `app/lib/features/pdf_tools/data/reader/pdf.g.dart`, `app/lib/features/pdf_tools/data/picker/**`, `app/integration_test/pdf_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] JPEG, PNG e HEIC chegam como estão na fototeca, sem decodificar nem regravar; outros formatos chegam como estão, e a P-06 recusa os que não usa.
  - [ ] Sem pedir permissão da fototeca; desistir devolve lista vazia.
  - [ ] Cópias na pasta própria do PDF, apagadas ao cancelar e ao falhar; foto só no iCloud sem rede dá falha, sem travar.
  - [ ] A etapa do PDF deixa de usar o `image_picker`, que segue só no logo do QR Code.

### P-15 Miniaturas de imagens no Swift
Incluída em 30/12/2026: na P-11, as miniaturas são abertas pelo Flutter, que decodifica PNG e HEIC no tamanho original. Para não estourar a memória, a P-11 fica no ícone acima de 16 MP, e as fotos HEIC de 24 MP das câmeras atuais do iPhone ficam sem miniatura.
- **Objetivo:** a miniatura de cada imagem sair do ImageIO já reduzida e na orientação certa, sem dependência nova.
- **Arquivos:** `app/pigeons/pdf.dart`, `app/ios/Runner/Pdf*.swift`, `app/ios/Runner/AppDelegate.swift`, `app/ios/Runner.xcodeproj/project.pbxproj`, `app/lib/features/pdf_tools/data/reader/pdf.g.dart`, `app/lib/features/pdf_tools/data/images/**`, `app/lib/features/pdf_tools/domain/**` (só o contrato da miniatura), `app/lib/features/pdf_tools/presentation/images/**`, `app/integration_test/pdf_*`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Miniatura de JPEG, PNG e HEIC até o limite de 100 MP da P-06, com o maior lado pedido e a orientação EXIF aplicada (as 8), sem decodificar a imagem inteira.
  - [ ] Imagem que não abre, ou de formato sem suporte, fica no ícone, sem travar.
  - [ ] Pedidos fora da tela ou depois de sair são cancelados ou descartados; nada de nome ou conteúdo em log.
  - [ ] A tela de imagens deixa de decodificar no Flutter e de ter o limite de 16 MP.

## Onda 3

### P-08 a P-11 Telas de unir, dividir, organizar e imagens para PDF
- **Objetivo:** cada função com a sua tela e o seu ViewModel, seguindo o P-01.
- **Arquivos:** `app/lib/features/pdf_tools/presentation/<função>/**` (`merge`, `split`, `organize` ou `images`), `app/lib/l10n/**` (só as chaves novas da função), testes correspondentes.
- **Critérios de aceite (cada tela):**
  - [ ] Os critérios do RF da função, mais RF-22 (salvar e compartilhar com nome sugerido) e RF-23 (aviso de arquivo que não dá para usar, mantendo os outros).
  - [ ] Avisa antes de gerar só o que pode se perder naquele arquivo.
  - [ ] Andamento depois de 300 ms, cancelar, e mensagem clara para falta de espaço ou memória (RF-24).
  - [ ] Fonte em 200%, dois temas, 320 pontos, VoiceOver e Reduzir Movimento.
- **Testes:** widget e ViewModel com motor falso.

### P-12 Favoritos no menu
- **Objetivo:** a ferramenta favorita aparecer no topo (RF-14).
- **Arquivos:** `app/lib/app/menu/**`, `app/lib/app/settings/**`, `app/lib/l10n/**` (só as chaves novas), testes correspondentes.
- **Critérios de aceite:**
  - [ ] Favoritar e desfavoritar pela placa, com ação no VoiceOver.
  - [ ] Favoritos no topo, na ordem em que foram marcados, guardados com `shared_preferences`.
  - [ ] Ferramenta favorita que deixar de existir some sem erro.

## Onda 4

### P-13 Integrar o módulo e documentar
- **Objetivo:** o PDF aparecer no menu e funcionar de ponta a ponta.
- **Arquivos:** `app/lib/features/pdf_tools/pdf_tools_module.dart`, `app/lib/app/**`, `app/integration_test/**`, `app/test/app/**`, `README.md`, `CONTRIBUTING.md`, `docs/ARQUITETURA.md`. Incluídos em 30/12/2026: `app/ios/Runner.xcodeproj/project.pbxproj`, `app/ios/Runner/Info.plist` e `app/ios/Runner/PrivacyInfo.xcprivacy` (identificador e manifesto de privacidade para o TestFlight), `app/lib/features/pdf_tools/presentation/merge/**` e o teste dela (foco do VoiceOver ao mover, anotado na #52), `app/lib/l10n/**` (só chaves novas com prefixo `pdf`) e `app/lib/core/module/tool_module.dart` com os testes dele (título opcional do atalho e cor da placa por módulo, com o comportamento atual como padrão).
- **Critérios de aceite:**
  - [ ] `PdfToolsModule` registrado com `id` `pdf`, ocupando o item "PDF" de "Em breve", com os atalhos do P-01.
  - [ ] Teste de integração: escolher, unir, dividir, organizar, imagens, salvar e cancelar.
  - [ ] Os testes que esperam um único módulo passam a procurar pelo `id`.
  - [ ] README com a situação e capturas do PDF; guia atualizado onde o segundo módulo mudou algo.
  - [ ] Identificador do app `com.luis.opentool` (decisão do Luis em 30/12/2026, para testar pelo TestFlight) e `PrivacyInfo.xcprivacy` com os motivos das APIs usadas (espaço em disco, `UserDefaults`, data de arquivo), sem coleta de dados nem rastreamento.
  - [ ] Limpeza dos temporários do PDF na abertura e ao voltar ao app, com a mesma instância de `PdfTemporaryFiles` no gravador, no seletor e nas telas.
- **Fora:** comprimir, proteger com senha, PDF para imagens, marca d'água e numeração (depois da primeira versão).

---

# Tasks - Open Tool, etapa QR Code

Status: aprovado em 2026-12-28 e concluído em 2026-12-29
Cada task tem uma issue no GitHub, e as issues são a fonte de verdade do andamento.

## Visão geral

| Onda | Task | Agente | Depende de | Requisitos |
|---|---|---|---|---|
| 0, em paralelo | T-01 Configurar repositório e CI | `devops` | | |
| 0, em paralelo | T-02 Criar identidade visual e protótipos | `ux-ui` | | RF-10, RF-11, RF-15, RF-16 |
| 1, uma por vez | T-03 Montar a base do app | `flutter-dev` | T-01 | RF-10, RF-15 |
| 1, uma por vez | T-04 Aplicar o tema e os componentes comuns | `flutter-dev` | T-02, T-03 | RF-11, RF-15 |
| 1, uma por vez | T-05 Criar o domínio do QR Code | `flutter-dev` | T-03 | RF-01 a RF-06 |
| 2, em paralelo | T-06 Gerar a matriz e os arquivos PNG e SVG | `flutter-dev` | T-05 | RF-07, RF-08 |
| 2, em paralelo | T-07 Conferir a leitura com o detector da Apple | `flutter-dev` | T-05 | RF-05, RF-06 |
| 2, em paralelo | T-08 Criar o formulário e a prévia | `flutter-dev` | T-04, T-05 | RF-01 a RF-04 |
| 3, antes das demais | T-14 Guardar os dados fora do backup | `flutter-dev` | T-07 | RF-13, RF-16 |
| 3, em paralelo | T-09 Personalizar cores e logo | `flutter-dev` | T-07, T-08 | RF-05, RF-06 |
| 3, em paralelo | T-10 Guardar o histórico no SQLite | `flutter-dev` | T-05, T-14 | RF-13 |
| 3, em paralelo | T-11 Criar o Perfil | `flutter-dev` | T-04, T-14 | RF-10, RF-11, RF-12, RF-16 |
| 4, uma por vez | T-12 Integrar o fluxo e compartilhar | `flutter-dev` | Ondas 2 e 3 | RF-07 a RF-09, RF-13 |
| 4, uma por vez | T-13 Escrever o guia de contribuição | `flutter-dev` | T-12 | |

RF-14 (favoritos) fica para a etapa de PDF, porque só faz sentido com duas ferramentas.

**Em todo PR:** CI verde, validação do `qa`, revisão do `cybersec` e ok do Luis antes do merge.

## Onda 0

### T-01 Configurar repositório e CI
- **Objetivo:** todo PR ser verificado automaticamente.
- **Arquivos:** `.gitignore`, `.worktreeinclude`, `.github/**`.
- **Critérios de aceite:**
  - [ ] Todo PR roda formatação, análise, testes e varredura de segredos.
  - [ ] Todo PR compila o app para o simulador do iOS, sem assinatura.
  - [ ] Flutter 3.50.0 fixo, permissões mínimas e actions fixadas por SHA.
  - [ ] Existem modelos de PR e de issue.
  - [ ] A main exige PR e CI verde.
- **Testes:** link de uma execução real do CI.
- **Fora:** deploy, assinatura e lojas.

### T-02 Criar identidade visual e protótipos
- **Objetivo:** o app ter identidade própria antes das telas.
- **Arquivos:** `docs/design/**`, `app/assets/brand/**`.
- **Critérios de aceite:**
  - [ ] Duas direções visuais diferentes, e o Luis escolhe uma antes do restante.
  - [ ] Tokens de tema claro e escuro, com contraste AA calculado.
  - [ ] Protótipos de menu, formulário, personalização, exportação, histórico e Perfil, com vazio, carregando e erro.
  - [ ] Logo em SVG e licenças de fontes registradas.
- **Fora:** mídia para lojas e redes.

## Onda 1

### T-03 Montar a base do app
- **Objetivo:** a estrutura que permite criar módulos sem alterar os existentes.
- **Arquivos:** `app/pubspec.*`, `app/lib/main.dart`, `app/lib/app/**`, `app/lib/core/**`, `app/lib/l10n/**`, `app/l10n.yaml`, `app/test/**`.
- **Critérios de aceite:**
  - [ ] Todas as dependências da seção 9 da arquitetura instaladas, e mais nenhuma.
  - [ ] `Result`, `Failure`, `ToolModule`, go_router, composição com Provider e banco com migrações numeradas.
  - [ ] Registrar um módulo de teste o faz aparecer no menu com a sua rota, sem alterar outro arquivo além do registro.
  - [ ] Menu, Histórico e Perfil são abas que mantêm o estado, e as telas de ferramenta abrem sem a barra.
  - [ ] Um teste falha se as regras de dependência entre camadas e módulos forem quebradas.
- **Testes:** unidade, rota, migração do banco e regras de import.

### T-04 Aplicar o tema e os componentes comuns
- **Arquivos:** `app/lib/app/**`, `app/lib/shared/**`, `app/lib/l10n/**`, `app/lib/core/module/tool_module.dart`, `app/assets/fonts/**`, seção de assets e fontes do `app/pubspec.yaml`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Tema claro e escuro gerados a partir dos tokens escolhidos.
  - [ ] O menu destaca as ferramentas prontas e mostra as planejadas como "Em breve", sem abrir.
  - [ ] Barra de vidro legível sobre qualquer conteúdo nos dois temas, e opaca quando o iOS pede mais contraste.
  - [ ] Componentes usados em mais de um protótipo, com fonte ampliada e rótulos do VoiceOver.
- **Testes:** widget nos dois temas e com fonte ampliada.

### T-05 Criar o domínio do QR Code
- **Arquivos:** `app/lib/features/qr_generator/domain/**`, testes e fakes correspondentes.
- **Critérios de aceite:**
  - [ ] Link, texto, Wi-Fi e contato validados na criação, com o motivo quando inválidos.
  - [ ] Escape correto de `;`, `,`, `:`, `\` e aspas em Wi-Fi, e do formato vCard em contato.
  - [ ] Regras de contraste, código mais escuro que o fundo e logo de até 25%.
  - [ ] Interfaces da seção 7 da arquitetura, com fakes para as próximas tasks.
- **Testes:** unidade em Dart puro, com acentos, emojis e limites.

## Onda 2

### T-06 Gerar a matriz e os arquivos PNG e SVG
- **Arquivos:** `app/lib/features/qr_generator/data/encoding/**`, `data/export/**`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Matriz com correção de erro alta e texto em UTF-8; acima da capacidade, retorna falha.
  - [ ] PNG nítido no tamanho escolhido e SVG válido, ambos com margem, cores e logo.
  - [ ] A exportação não trava a interface.
- **Testes:** unidade da matriz e dos arquivos gerados.

### T-07 Conferir a leitura com o detector da Apple
- **Arquivos:** `app/pigeons/**`, `app/ios/**`, `app/lib/features/qr_generator/data/readability/**`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Dada uma imagem e o texto esperado, informa se o código é legível.
  - [ ] Funciona no simulador com os quatro tipos, acentos e emojis.
  - [ ] Se o detector falhar, retorna "verificação indisponível", sem derrubar o app.
- **Testes:** contrato em Dart e teste no simulador.

### T-08 Criar o formulário e a prévia
- **Arquivos:** `app/lib/features/qr_generator/presentation/form/**`, `presentation/preview/**`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Os quatro tipos podem ser preenchidos, com erro explicado no campo.
  - [ ] A prévia acompanha a digitação em até 300 ms e some quando o conteúdo é inválido.
  - [ ] Trocar de tipo e voltar não apaga o que foi digitado.
  - [ ] A senha de Wi-Fi fica oculta por padrão.
- **Testes:** ViewModel e widget, com os fakes da T-05.

## Onda 3

### T-14 Guardar os dados fora do backup
- **Objetivo:** cumprir a promessa de que histórico e Perfil ficam só no aparelho.
- **Arquivos:** `app/pigeons/**`, `app/ios/**`, `app/lib/core/database/**`, `app/lib/core/storage/**`, `app/lib/app/composition.dart`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Banco e logos ficam em pasta própria de Application Support, marcada para não entrar no backup.
  - [ ] A marca é conferida depois de aplicada, inclusive com os arquivos auxiliares do SQLite, em teste no simulador.
  - [ ] Se a marca falhar, nenhum dado pessoal é gravado e quem pediu recebe a falha.
- **Testes:** contrato em Dart e teste no simulador.

### T-09 Personalizar cores e logo
- **Arquivos:** `app/lib/features/qr_generator/presentation/style/**`, `data/logo/**`, permissão de fotos em `app/ios/Runner/Info.plist`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Cor do código e do fundo aceitam HEX e RGB, um acompanha o outro, e valor inválido não altera a cor.
  - [ ] Cores e logo atualizam a prévia; baixo contraste mostra aviso.
  - [ ] Código ilegível avisa antes da exportação.
  - [ ] Permissão negada ou imagem inválida tem mensagem clara, e o app continua utilizável.
- **Testes:** ViewModel e widget.

### T-10 Guardar o histórico no SQLite
- **Arquivos:** `app/lib/features/qr_generator/data/history/**`, `presentation/history/**`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] Listar, reabrir, apagar um, apagar tudo e desativar.
  - [ ] A senha de Wi-Fi nunca é gravada, com teste que lê o banco e comprova.
  - [ ] Apagar um item remove também o logo salvo.
- **Testes:** repositório com banco real, migração e widget.

### T-11 Criar o Perfil
- **Arquivos:** `app/lib/app/**`, exceto `theme/`, testes correspondentes.
- **Critérios de aceite:**
  - [ ] O Perfil guarda nome e contato só no aparelho, permite apagar e abre o QR Code de contato preenchido.
  - [ ] Sobre mostra versão, licença, licenças de terceiros e política de privacidade.
  - [ ] O tema pode seguir o sistema ou ser fixado, e a escolha permanece.
- **Testes:** widget, persistência do tema e do Perfil.

## Onda 4

### T-12 Integrar o fluxo e compartilhar
- **Arquivos:** `app/lib/app/**`, `app/lib/features/qr_generator/**`, `app/integration_test/**`, `app/ios/Runner/Info.plist`, `app/ios/Runner/Assets.xcassets/**`.
- **Critérios de aceite:**
  - [ ] Criar, personalizar, conferir, exportar em PNG e SVG e compartilhar funciona de ponta a ponta no simulador.
  - [ ] Cancelar o compartilhamento não gera erro, e temporários são removidos.
  - [ ] Tudo funciona sem internet.
  - [ ] O ícone do app usa o símbolo aprovado.
- **Testes:** integração no simulador. A leitura com a câmera do iPhone é um teste manual do Luis.

### T-13 Escrever o guia de contribuição
- **Arquivos:** `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `README.md`, `docs/ARQUITETURA.md`.
- **Critérios de aceite:**
  - [ ] Explica como criar um módulo, com o de QR Code como exemplo.
  - [ ] As regras de SOLID, camadas e estado ficam no repositório, acessíveis a quem não usa os agentes.
  - [ ] O README mostra capturas reais do app e a situação atual.
