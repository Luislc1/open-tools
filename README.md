# Open Tool

Uma caixa de ferramentas digital, gratuita e de código aberto, que processa seus arquivos no próprio aparelho. Sem cadastro, sem anúncios e sem telemetria.

> **Status:** em planejamento. O produto e a arquitetura estão definidos, e o código das ferramentas ainda não começou. O que está em `app/` é o projeto inicial do Flutter.

## Por que este projeto existe

Gerar um QR Code ou unir PDFs é simples, mas muitas opções pedem cadastro, mostram anúncios ou enviam o arquivo para um servidor. O Open Tool faz essas tarefas no aparelho, com código que qualquer pessoa pode ler, usar e melhorar.

## Roteiro

| Etapa | Módulo | Situação |
|---|---|---|
| 1 | **QR Code:** link, texto, Wi-Fi e contato, com cores, logo e exportação em PNG e SVG | Planejado |
| 2 | **PDF:** unir, dividir, comprimir, organizar, proteger e converter em imagens | Planejado |
| Depois | Digitalizador, imagens e utilitários | Sem ordem definida |

A primeira versão é para iOS e roda localmente no simulador. Ainda não há publicação em lojas.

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
**Por que escolhi:** cores e logo podem deixar um código ilegível. Antes de exportar, o app vai tentar ler o próprio código com o detector da Apple. Em um teste de viabilidade no Mac, esse detector leu corretamente 25 de 25 códigos, com e sem logo. O pacote `zxing2` errou acentos e emojis. O Pigeon gera uma ponte tipada entre Dart e Swift, o que evita erros de nome e de tipo.

**O que aceito em troca:** a versão para Android vai precisar de uma implementação própria.

A comparação completa, os contratos e os pacotes estão em [docs/ARQUITETURA.md](docs/ARQUITETURA.md). Os requisitos estão em [docs/PRD.md](docs/PRD.md).

## Estrutura planejada

```
app/lib/
├── app/         # composição, rotas, tema e tela inicial
├── core/        # contratos comuns e banco de dados
├── shared/      # componentes reutilizados
└── features/
    └── qr_generator/
        ├── domain/
        ├── data/
        └── presentation/
```

## Como rodar

Você precisa de um Mac com Xcode e do Flutter 3.50 ou superior.

```bash
cd app
flutter pub get
open -a Simulator
flutter run
```

## Como contribuir

O projeto ainda está no começo. Por enquanto, a melhor forma de participar é abrir uma [issue](https://github.com/Luislc1/open-tools/issues) com uma ideia ou sugestão. O guia de contribuição será publicado com a primeira ferramenta.

## Licença

[Apache 2.0](LICENSE). Você pode usar, modificar e distribuir o código, inclusive comercialmente, desde que cumpra os termos da licença. Escolhi a Apache 2.0 por ser permissiva e por tratar também de patentes.
