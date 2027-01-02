# PRD - Open Tool

Status: aprovado em 2026-12-28
Versão 1.7 · 30/12/2026 · baseada no PRD 1.0 escrito pelo Luis

Mudança da 1.7, aprovada pelo Luis em 30/12/2026: critérios do digitalizador de documentos, a próxima etapa que ele escolheu, com a câmera de documentos da Apple.

Mudança da 1.6, aprovada pelo Luis: critérios da primeira versão do PDF, com as funções que ele escolheu.

Mudança da 1.5, aprovada pelo Luis: a placa do QR Code no início traz atalhos para Wi-Fi, Link, Texto e Contato.

Mudança da 1.4, decidida pelo Luis: histórico e Perfil ficam fora do backup do iPhone.

Mudanças da 1.3, com a interface aprovada pelo Luis: menu com todas as ferramentas, barra de navegação de vidro, Perfil local e cores em HEX ou RGB.

Itens marcados com **[suposição]** não foram ditos pelo Luis e podem ser corrigidos antes da aprovação.

## 1. Problema
Tarefas simples com arquivos, como gerar um QR Code ou unir PDFs, costumam ser feitas em sites ou apps que pedem cadastro, mostram anúncios, limitam o uso ou enviam o arquivo para um servidor.

O Open Tool é uma caixa de ferramentas gratuita, de código aberto e sem cadastro, que processa os arquivos no próprio aparelho.

## 2. Objetivo e métricas
Objetivo da primeira versão: gerar um QR Code personalizado e confiável no iOS, sem conta e sem internet, rodando localmente no simulador. Não há publicação em loja nesta etapa. É um projeto pessoal, sem prazo fixo.

O app não terá telemetria. Downloads e retenção só passam a existir se um dia houver publicação em loja.

| Métrica | Meta | Como medir |
|---|---|---|
| QR Codes exportados que são lidos corretamente | 100% dos casos de teste | Testes automatizados e leitura com a câmera do iPhone |
| Falhas do app | Nenhuma falha conhecida nos fluxos principais | Testes automatizados e uso no simulador |
| Stars, issues e contribuidores | Acompanhar, sem meta no início | GitHub |

## 3. Usuários e permissões
Não há contas nem perfis de acesso. Todos usam as mesmas funções.

| Perfil | Precisa de | Pode acessar |
|---|---|---|
| Usuário geral, estudante ou profissional | Criar e compartilhar um QR Code rapidamente | Todo o app |
| Pequeno estabelecimento | QR Code de Wi-Fi, link ou contato com a sua marca, para imprimir | Todo o app |
| Contribuidor | Entender o código e propor melhorias | Repositório no GitHub |

## 4. Escopo

### 4.1 MVP: QR Code Studio

| ID | Requisito | Prioridade | Critério de aceite |
|---|---|---|---|
| RF-01 | Gerar QR Code de link | Obrigatório | Dado um endereço válido, quando o usuário preenche o campo, então a prévia aparece e a câmera do iPhone abre esse endereço. Endereço inválido mostra o motivo. |
| RF-02 | Gerar QR Code de texto | Obrigatório | Dado um texto com acentos e emojis, quando o código é lido, então o texto é idêntico. Texto acima da capacidade mostra aviso e não gera código. |
| RF-03 | Gerar QR Code de Wi-Fi | Obrigatório | Dados o nome da rede, a segurança e a senha, quando o iPhone lê o código, então oferece a conexão. Caracteres especiais no nome e na senha funcionam. |
| RF-04 | Gerar QR Code de contato | Obrigatório | Dados nome e ao menos um telefone ou e-mail, quando o iPhone lê o código, então oferece adicionar o contato com os dados corretos. |
| RF-05 | Personalizar cor do código e do fundo, em HEX ou RGB | Obrigatório | Dado um valor em HEX ou RGB, quando o usuário o informa, então o outro formato e a prévia acompanham. Valor inválido não altera a cor atual. Dada uma combinação de baixo contraste, quando ela é escolhida, então o app avisa que o código pode não ser lido. |
| RF-06 | Inserir logo no centro | Obrigatório | Dada uma imagem da galeria, quando ela é inserida, então o código continua legível. Se a verificação falhar, o app avisa antes de exportar. |
| RF-07 | Exportar em PNG | Obrigatório | Dado um código pronto, quando o usuário exporta, então recebe um PNG nítido no tamanho escolhido. |
| RF-08 | Exportar em SVG | Obrigatório | Dado um código pronto, quando o usuário exporta, então recebe um SVG que abre em outro programa e é legível. |
| RF-09 | Salvar e compartilhar | Obrigatório | Dado um arquivo exportado, quando o usuário toca em compartilhar, então a folha do iOS abre. Cancelar não gera erro. |
| RF-10 | Tela inicial como menu de ferramentas | Obrigatório | Dado o app aberto, quando uma ferramenta está pronta, então ela tem destaque e abre com um toque. As planejadas aparecem em cinza, com "Em breve", e não abrem. O QR Code tem quatro atalhos, Wi-Fi, Link, Texto e Contato, e cada um abre direto na criação daquele tipo. |
| RF-11 | Tema claro e escuro | Obrigatório | Dado o tema do sistema, quando ele muda, então o app acompanha. O usuário também pode fixar um tema. |
| RF-12 | Tela Sobre | Obrigatório | Dado o app aberto, quando o usuário entra em Sobre, então vê versão, licença, licenças de terceiros e política de privacidade. |
| RF-13 | Histórico local | Desejável | Dado um código exportado, quando o usuário abre o histórico, então pode reabrir, apagar um item, apagar tudo ou desativar o histórico. Senha de Wi-Fi não é guardada. |
| RF-14 | Favoritos | Desejável | Dada uma ferramenta, quando o usuário a favorita, então ela aparece no topo. Só faz sentido a partir do segundo módulo. |
| RF-15 | Barra de navegação com Menu, Histórico e Perfil | Obrigatório | Dada uma das três telas principais, quando o usuário toca em um item, então a tela troca e o item atual fica indicado. A barra tem efeito de vidro, continua legível sobre qualquer conteúdo e não aparece dentro de uma ferramenta. |
| RF-16 | Perfil local, sem conta | Obrigatório | Dados o nome e o contato informados, quando o usuário toca em "Criar meu QR Code", então o formulário de contato abre preenchido. Os dados são opcionais, ficam só no aparelho e podem ser apagados. O Perfil também reúne tema, opções do histórico e Sobre. |

### 4.2 Próxima etapa: PDF

Status: funções e critérios aprovados pelo Luis em 29/12/2026 (PR 34). O QR Code foi concluído em 29/12/2026, e o plano de tasks está em `docs/TASKS.md`.

| ID | Requisito | Prioridade | Critério de aceite |
|---|---|---|---|
| RF-17 | Escolher arquivos | Obrigatório | Dado o seletor de arquivos do iOS, quando o usuário escolhe um ou mais PDFs, então cada um aparece com nome, número de páginas e tamanho. Cancelar não gera erro. O arquivo original nunca é alterado, e as cópias temporárias são removidas. |
| RF-18 | Unir PDFs | Obrigatório | Dados dois ou mais PDFs, quando o usuário os une, então recebe um PDF com todas as páginas, na ordem que definiu na tela. O texto continua selecionável e as imagens não perdem qualidade. Título, marcadores e outros dados do documento vêm do primeiro arquivo. |
| RF-19 | Dividir PDF | Obrigatório | Dado um PDF, quando o usuário escolhe os intervalos, como "1-3, 5", ou "uma página por arquivo", então recebe um PDF por intervalo ou por página, com nomes em ordem. Intervalo inválido mostra o motivo antes de gerar. Links e marcadores que apontam para páginas de fora são retirados. |
| RF-20 | Organizar páginas | Obrigatório | Dadas as miniaturas de um PDF, quando o usuário reordena, gira, exclui ou extrai páginas, então o arquivo gerado corresponde ao que está na tela. O conteúdo das páginas excluídas não fica escondido no arquivo. Dá para desfazer antes de gerar. Não é possível excluir todas as páginas. |
| RF-21 | Criar PDF com imagens | Obrigatório | Dadas imagens JPEG, PNG ou HEIC da galeria ou dos arquivos, quando o usuário define a ordem e o tamanho da página (A4 ou o da imagem), então recebe um PDF com uma imagem por página, na orientação correta e sem corte. A localização, a data e os outros dados da foto não vão no arquivo. JPEG entra sem perder qualidade; HEIC é convertido para JPEG de alta qualidade. |
| RF-22 | Salvar e compartilhar o PDF | Obrigatório | Dado o arquivo pronto, quando o usuário toca em salvar ou compartilhar, então a folha do iOS abre com um nome sugerido, que pode ser trocado. Cancelar não gera erro, e os temporários são removidos. |
| RF-23 | Avisar sobre arquivos que não dá para usar | Obrigatório | Dado um PDF com senha, corrompido ou com qualquer restrição de uso, quando ele é escolhido, então o app explica o motivo e mantém os outros arquivos. O app não contorna senha nem restrição. PDF assinado é aceito, com aviso. |
| RF-24 | Processar arquivos grandes | Obrigatório | Dado um PDF de 300 páginas ou 100 MB **[suposição]**, quando ele é processado, então a tela mostra o andamento, continua respondendo e permite cancelar. Se a gravação final já começou, o app descarta o resultado quando ela termina. Falta de espaço ou de memória gera uma mensagem clara. |

RF-14 (favoritos) entra nesta etapa, porque passa a haver duas ferramentas.

**Fora do histórico [suposição]:** PDFs não são guardados no app. O arquivo gerado vai para onde o usuário escolher.

**O que pode se perder:** o app avisa antes de gerar, só quando o arquivo escolhido tem o item.

| Item | O que acontece |
|---|---|
| Assinatura digital | Deixa de valer em qualquer arquivo alterado |
| Formulário | O valor preenchido continua visível, mas o campo pode deixar de ser editável |
| Marcadores | Na união, ficam só os do primeiro arquivo |
| Links internos | Os que apontam para páginas retiradas são removidos |
| Texto | Em PDFs com fontes malformadas, copiar o texto pode trazer espaços no meio das palavras |

**Depois da primeira versão:** comprimir, proteger com senha, converter PDF em imagens, marca d'água e numeração.

### 4.3 Próxima etapa: digitalizador de documentos

Status: escolhido e aprovado pelo Luis em 30/12/2026, com a câmera de documentos da Apple (opção A da arquitetura); plano de tasks em `docs/TASKS.md`. A referência dele é o fluxo dos apps de digitalização: fotografar o documento, ajustar à folha, deixar o texto mais visível e exportar.

| ID | Requisito | Prioridade | Critério de aceite |
|---|---|---|---|
| RF-25 | Fotografar documentos | Obrigatório | Dada a câmera, quando o usuário aponta para uma folha, então o app encontra as bordas sozinho e fotografa uma ou mais páginas seguidas. Dá para tirar a foto manualmente. Sem câmera ou com a permissão negada, o app explica o motivo e continua utilizável. |
| RF-26 | Ajustar à folha | Obrigatório | Dada uma foto, quando as bordas aparecem marcadas, então o usuário pode arrastar os quatro cantos, e a página sai recortada e endireitada, sem a mesa em volta e sem a perspectiva torta. |
| RF-27 | Deixar o texto mais visível | Obrigatório | Dada uma página, quando o usuário escolhe um filtro, então vê o resultado antes de exportar. Filtros, nesta ordem: Original, Cores vivas (sem sombra, fundo branco, mais contraste e cores realçadas), Clarear (sem sombra, fiel às cores), Tons de cinza (sem sombra) e Preto e branco (limiar por região, que não perde o texto na sombra). Páginas da câmera e fotos em que a folha foi encontrada entram em Cores vivas; foto sem folha entra em Original. O filtro vale para uma página ou para todas. A foto original não é alterada até exportar. |
| RF-28 | Revisar as páginas | Obrigatório | Dadas as páginas fotografadas, quando o usuário reordena, gira, exclui ou fotografa mais, então o arquivo exportado corresponde ao que está na tela. Sair sem exportar pede confirmação. |
| RF-29 | Exportar | Obrigatório | Dadas as páginas prontas, quando o usuário exporta, então escolhe PDF, com todas as páginas, ou JPEG, uma imagem por página. A folha do iOS abre com um nome sugerido, como `documento-30-12-2026`. A localização, a data e os outros dados da foto não vão no arquivo, e os temporários são removidos. |
| RF-30 | Usar fotos já tiradas | Desejável | Dada uma foto da galeria ou dos arquivos, quando o usuário a escolhe, então ela passa pelos mesmos passos de ajuste, filtro e exportação. |

**Fora do histórico [suposição]:** como no PDF, as digitalizações não são guardadas no app. O arquivo vai para onde o usuário escolher.

**Depois da primeira versão:** texto pesquisável e copiável no PDF (reconhecimento de texto do iOS, que funciona sem internet), assinatura e melhorar fotos tortas da galeria em lote.

**Teste [suposição]:** o simulador não tem câmera. A câmera só é testada no iPhone do Luis; o ajuste, os filtros e a exportação são testados no simulador com fotos fictícias.

### 4.4 Sem ordem definida
Ferramentas de imagem e ferramentas adicionais (texto, calculadoras, unidades, geradores e utilitários para desenvolvedores). O Luis escolhe a próxima funcionalidade.

## 5. Fora do escopo
- **Cancelado:** doações via PIX.
- **Adiado:** conversão de DOCX, XLSX e PPTX; áudio e vídeo.
- **Adiado [suposição]:** formatos ODT, ODS e ODP, que dependem do mesmo tipo de motor de conversão.
- **Cancelado:** GitHub Sponsors, Open Collective e Ko-fi. O projeto não terá canal de doação.
- **Fora desta etapa:** publicação na App Store e no Google Play, TestFlight.
- QR Codes dinâmicos, que exigem servidor.
- Leitura de QR Code pelo app, contas, sincronização, anúncios, telemetria e backend.
- Android e outras plataformas na primeira versão.

## 6. Fluxos principais

**Digitalizar um documento**
1. Tocar em Digitalizar no menu.
2. Fotografar uma ou mais páginas.
3. Ajustar os cantos, se o recorte automático errar.
4. Escolher o filtro e revisar a ordem das páginas.
5. Exportar em PDF ou JPEG e salvar ou compartilhar.

**Criar um QR Code**
1. Abrir o app e tocar em QR Code no menu.
2. Escolher o tipo: link, texto, Wi-Fi ou contato.
3. Preencher os dados e ver a prévia.
4. Personalizar cores e logo, se quiser.
5. Exportar em PNG ou SVG e salvar ou compartilhar.

| Estado | Comportamento |
|---|---|
| Carregando | Exportação mostra andamento e não trava a tela |
| Vazio | Campos vazios mostram orientação, sem prévia falsa |
| Erro | A mensagem diz o que houve e como corrigir; os dados preenchidos são mantidos |
| Sem internet | Tudo funciona normalmente |
| Permissão negada | O app explica o motivo e continua utilizável sem a foto |

## 7. Requisitos não funcionais
- **Plataformas e versões mínimas:** iPhone, testado no simulador do iOS. iOS 15 ou superior, o mínimo atual do projeto **[suposição]**, a confirmar na arquitetura.
- **Offline:** 100% das funções do MVP.
- **Desempenho [suposição]:** a prévia responde em até 300 ms após a digitação; o processamento não bloqueia a interface.
- **Volume esperado:** uso individual. Sem servidor, não há limite de usuários a dimensionar.
- **Acessibilidade:** VoiceOver, fonte ampliada, contraste WCAG AA e área de toque adequada.
- **Idioma [suposição]:** português do Brasil, com textos preparados para tradução.
- **Privacidade e LGPD:** nenhum dado é coletado ou enviado. Histórico e Perfil ficam só no aparelho, com opção de apagar, e não entram no backup do iPhone nem do iCloud. Por isso não acompanham a troca de aparelho. Arquivos temporários são removidos após o uso. A política de privacidade é acessível no app.
- **Modularidade:** cada ferramenta é independente e pode ser adicionada sem alterar as demais.
- **Código aberto:** licença Apache 2.0. README, LICENSE, CONTRIBUTING e CODE_OF_CONDUCT no repositório. As licenças das dependências precisam ser compatíveis.

## 8. Modelo de negócio e custos
Gratuito, sem anúncios, compras ou função bloqueada.

Não há custo previsto nesta etapa: não existe servidor, e o simulador é gratuito. A anuidade da Apple (US$ 99) só seria necessária para TestFlight ou App Store. O Luis informou que o orçamento não é uma restrição.

## 9. Riscos e hipóteses

| Risco ou hipótese | Impacto | Como validar ou reduzir |
|---|---|---|
| A Apple considerar o app igual a outros já disponíveis (diretriz 4.3(b)) ou com pouca utilidade (4.2) | Recusa na App Store | Não se aplica agora. Reavaliar se houver publicação, de preferência com mais de um módulo |
| O simulador não reproduz câmera nem o desempenho de um aparelho real | Problema só aparece no iPhone | Ler com o iPhone os códigos exibidos na tela do Mac; testar no aparelho antes de uma publicação |
| Cores e logo deixarem o código ilegível | Usuário imprime um código que não funciona | Correção de erro alta, limite de tamanho do logo e verificação antes de exportar |
| Pessoas não trocarem sites gratuitos por um app só pela privacidade | Pouco uso | Teste com conhecidos antes de ampliar o escopo |
| Biblioteca abandonada ou com licença incompatível | Retrabalho | Conferir manutenção e licença antes de adotar |
| Escopo crescer sem prazo | O app nunca ser lançado | Um módulo por vez, com critérios de aceite fechados |

## 10. Dúvidas em aberto

Nenhuma dúvida bloqueia a arquitetura.

Decidido em 28/12/2026: sem envio às lojas por enquanto, sem canais de doação e identificador `com.example.app` mantido por enquanto. O identificador precisa ser trocado antes de qualquer publicação. Em 30/12/2026, o Luis escolheu `com.luis.opentool`, para testar pelo TestFlight.
