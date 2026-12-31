# Open Tool

Uma caixa de ferramentas digital, gratuita e de código aberto, que processa seus arquivos no próprio aparelho. Sem cadastro, sem anúncios e sem telemetria.

> **Status:** os módulos de QR Code e de PDF estão prontos e rodam no simulador do iOS. O digitalizador está no menu, com testes automatizados, e ainda precisa do teste no iPhone.

<p align="center">
  <img src="docs/capturas/menu.png" width="200" alt="Menu com a placa do QR Code e as ferramentas em breve">
  <img src="docs/capturas/criar.png" width="200" alt="Criação de um QR Code de link, com a leitura conferida">
  <img src="docs/capturas/aparencia.png" width="200" alt="Escolha da cor do código em HEX e RGB, com o contraste">
</p>
<p align="center">
  <img src="docs/capturas/exportar.png" width="200" alt="Exportação em PNG ou SVG, com a folha de compartilhamento do iOS">
  <img src="docs/capturas/historico.png" width="200" alt="Histórico com um Wi-Fi sem a senha guardada e um link">
  <img src="docs/capturas/menu-escuro.png" width="200" alt="Menu no tema escuro">
</p>
<p align="center">
  <img src="docs/capturas/pdf-menu.png" width="200" alt="Menu com a placa azul do QR Code e a placa verde do PDF">
  <img src="docs/capturas/pdf-unir.png" width="200" alt="Dois PDFs fictícios escolhidos para unir, com páginas e tamanho">
  <img src="docs/capturas/pdf-organizar.png" width="200" alt="Miniaturas das páginas de um PDF, com uma escolhida para girar, excluir ou extrair">
</p>

## Por que este projeto existe

Gerar um QR Code ou unir PDFs é simples, mas muitas opções pedem cadastro, mostram anúncios ou enviam o arquivo para um servidor. O Open Tool faz essas tarefas no aparelho, com código que qualquer pessoa pode ler, usar e melhorar.

## Roteiro

| Etapa | Módulo | Situação |
|---|---|---|
| 1 | **QR Code:** link, texto, Wi-Fi e contato, com cores, logo e exportação em PNG e SVG | Pronto |
| 2 | **PDF:** unir, dividir, organizar páginas e criar PDF com imagens | Pronto |
| 3 | **Digitalizar:** fotografar ou importar folhas, ajustar, filtrar e exportar em PDF ou JPEG | Implementado; falta o teste no iPhone |
| Depois | Imagens e utilitários | Sem ordem definida |

A primeira versão é para iOS e roda localmente no simulador. Ainda não há publicação em lojas.

## O que o QR Code faz

- Cria códigos de link, texto, Wi-Fi e contato, com prévia enquanto você digita.
- Cor do código e do fundo em HEX ou RGB, com aviso de contraste, e logo da galeria.
- Antes de exportar, lê o próprio código com o detector da Apple e avisa se não conseguir ler.
- Exporta em PNG (512 a 4096 px) ou SVG e entrega pela folha de compartilhamento do iOS.
- Guarda um histórico no aparelho, que pode ser desligado. A senha de Wi-Fi nunca é gravada.
- O Perfil gera o seu cartão de contato em QR Code.
- Tema branco ou preto, fixo ou seguindo o sistema, com suporte a fonte grande, VoiceOver e Reduzir Movimento.

## O que o PDF faz

- Une vários PDFs na ordem que você escolher, mantendo o texto selecionável.
- Divide por intervalos, como "1-3, 5", ou em uma página por arquivo.
- Organiza as páginas: reordena, gira, exclui e extrai, com desfazer.
- Cria um PDF com imagens JPEG, PNG ou HEIC, em A4 ou no tamanho da imagem, sem a localização, a data e os outros dados da foto.
- Trabalha em cópias: o arquivo original não muda. PDF com senha, corrompido ou com restrição é recusado com o motivo.

## O que o digitalizador faz

- Fotografa várias páginas com a câmera de documentos da Apple, que acha a folha, ou importa fotos da galeria e dos arquivos (JPEG, PNG ou HEIC).
- Ajusta os quatro cantos, gira, reordena, exclui e desfaz.
- Aplica os filtros Original, Cores vivas, Clarear, Tons de cinza e Preto e branco, em uma página ou em todas.
- Exporta um PDF ou um JPEG por página, sem a localização, a data e os outros dados da foto.
- O simulador não tem câmera: lá, o app avisa e oferece as fotos.

As capturas do digitalizador entram depois do teste no iPhone.

## Privacidade

Nada sai do aparelho sem você pedir. O app não acessa a internet, não tem conta nem telemetria. O banco e os logos ficam numa pasta fora do backup, o PDF e o digitalizador trabalham em cópias temporárias, apagadas ao sair da ferramenta, os arquivos exportados são apagados pouco depois do compartilhamento ou na próxima abertura, e a tela fica coberta no seletor de apps quando mostra uma senha de rede ou um documento.

## Decisões de arquitetura

O Open Tool precisa crescer: a comunidade pode propor ferramentas e telas que ainda não imaginei. Escolhi cada componente para que o projeto receba essas contribuições sem ser reescrito.

| Componente | Escolha | Alternativas avaliadas |
|---|---|---|
| Estado | Provider | Riverpod |
| Navegação | go_router | Navigator do Flutter |
| Dados locais | SQLite, com `sqflite` | Arquivo JSON, Drift |
| Código | Arquitetura Limpa por módulo | |
| Servidor | Nenhum | |
| Leitura do QR Code | Detector da Apple, em Swift, via Pigeon | `zxing2` |
| PDF | PDFKit e CoreGraphics, do iOS, via Pigeon | `pdfrx_engine` (PDFium) |

### Provider para o estado
**Por que escolhi:** ele atende bem ao que o app precisa e se apoia no `ChangeNotifier`, que já faz parte do Flutter. Quem quiser contribuir tem menos conceitos novos para aprender.

**O que aceito em troca:** operações assíncronas exigem mais cuidado manual do que no Riverpod. Para compensar, cada tela representa seus estados com classes `sealed`, o que impede combinações inválidas, como "carregando" e "erro" ao mesmo tempo.

### go_router para a navegação
**Por que escolhi:** o número de telas vai aumentar com novas ferramentas. Com o go_router, cada módulo declara as próprias rotas, e o app apenas as reúne. Ele também prepara o projeto para links que abrem uma ferramenta diretamente.

**O que aceito em troca:** uma dependência a mais. O `Navigator` bastaria para as primeiras telas, mas trocar a navegação depois custaria mais do que começar com ela pronta.

### SQLite para os dados locais
**Por que escolhi:** o histórico começa pequeno, mas outras ferramentas também vão guardar dados. O SQLite oferece consultas, filtros, transações e migrações, tudo no aparelho e sem servidor.

**O que aceito em troca:** mudanças no banco exigem migrações escritas e testadas. Um arquivo JSON seria mais simples agora, mas ficaria limitado quando os dados crescessem. Uso o `sqflite`, com SQL direto, porque ele dispensa a geração de código que o Drift exige.

### Arquitetura Limpa por módulo
**Por que escolhi:** cada ferramenta fica isolada em sua pasta, dividida em três partes:

- `domain`: regras em Dart puro, sem depender do Flutter ou de pacotes.
- `data`: banco, arquivos, pacotes e código nativo.
- `presentation`: telas e ViewModels.

Assim, uma pessoa pode criar uma ferramenta sem alterar as existentes, e as regras podem ser testadas sem abrir o app. Isso também aplica os princípios SOLID, principalmente responsabilidade única e inversão de dependência.

**O que aceito em troca:** mais arquivos do que em um app de camada única. Por isso, o projeto não cria interface ou camada que só repassa chamada.

### Nenhum servidor
**Por que escolhi:** privacidade é a base do projeto. Se os arquivos não saem do aparelho, não há dados de usuários para vazar, e tudo funciona sem internet.

**O que aceito em troca:** não há sincronização entre aparelhos, e QR Codes dinâmicos ficam de fora por enquanto.

### Swift e Pigeon para conferir o QR Code
**Por que escolhi:** cores e logo podem deixar um código ilegível. Antes de exportar, o app tenta ler o próprio código com o detector da Apple. Em um teste de viabilidade no Mac, esse detector leu corretamente 25 de 25 códigos, com e sem logo. O pacote `zxing2` errou acentos e emojis. O Pigeon gera uma ponte tipada entre Dart e Swift, o que evita erros de nome e de tipo.

**O que aceito em troca:** a versão para Android vai precisar de uma implementação própria.

A comparação completa, os contratos e os pacotes estão em [docs/ARQUITETURA.md](docs/ARQUITETURA.md). Os requisitos estão em [docs/PRD.md](docs/PRD.md).

## Estrutura

```
app/lib/
├── app/         # composição, registro de módulos, rotas, tema, menu e Perfil
├── core/        # Result, banco de dados, contrato ToolModule e pasta protegida
├── shared/      # componentes reutilizados
└── features/
    ├── doc_scanner/     # mesmas pastas do QR Code
    ├── pdf_tools/       # mesmas pastas do QR Code
    └── qr_generator/
        ├── domain/
        ├── data/
        └── presentation/
```

Cada ferramenta é um módulo que implementa `ToolModule` e é registrado em `app/lib/app/module_registry.dart`. O passo a passo, com o QR Code de exemplo, está no [guia de contribuição](CONTRIBUTING.md#como-criar-uma-ferramenta).

## Como rodar

Você precisa de um Mac com Xcode e do Flutter 3.50 ou superior.

```bash
cd app
flutter pub get
open -a Simulator
flutter run
```

Para os testes, rode `flutter test` dentro de `app/`. Os testes de integração, em `app/integration_test/`, precisam do simulador.

## Como contribuir

Ideias, defeitos e código são bem-vindos. O [guia de contribuição](CONTRIBUTING.md) explica o fluxo de trabalho, as regras de SOLID, camadas e estado, e como criar uma ferramenta nova. Ao participar, você concorda com o [Código de Conduta](CODE_OF_CONDUCT.md).

## Licença

[Apache 2.0](LICENSE). Você pode usar, modificar e distribuir o código, inclusive comercialmente, desde que cumpra os termos da licença. Escolhi a Apache 2.0 por ser permissiva e por tratar também de patentes.
