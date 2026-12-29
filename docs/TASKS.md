# Tasks - Open Tool, etapa QR Code

Status: aprovado em 2026-12-28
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
