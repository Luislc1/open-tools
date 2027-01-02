# Identidade visual - Open Tool

Direção **Placa de balcão**, aprovada pelo Luis em 29/12/2026. Substitui a interface só em preto e branco de 28/12.

- Telas: [`telas/index.html`](telas/index.html). Animações: [`telas/movimento.html`](telas/movimento.html).
- Valores: [`tokens.json`](tokens.json).
- Ícones: [`icones/`](icones/). Fontes: [`licencas.md`](licencas.md).

## Conceito
O QR Code vai parar na parede do balcão, na porta e na mesa. O app parece a placa esmaltada que já está lá: azul chapado, filete branco, dois parafusos e letra condensada. O resto é papel branco ou fundo preto, com campos e botões simples.

**A cor é da ferramenta.** Azul quer dizer QR Code, verde quer dizer PDF e roxo-ameixa quer dizer Digitalizar. No início cada uma é uma placa; dentro da ferramenta, o cabeçalho. Fora dela, a tela é neutra.

Não usar: gradiente, sombra fora da barra, vidro fora da barra, emoji como ícone, ilustração genérica, textura de metal ou parafuso com relevo.

## A placa

| Onde | Forma |
|---|---|
| Início | Placa azul com o nome e quatro atalhos brancos |
| Criar, Aparência e Exportar | A placa virou cabeçalho: azul até o alto da tela, filete dos lados e embaixo |
| Perfil | Placa com o contato da pessoa e "Criar meu QR Code" |
| Histórico vazio ou desligado | Contorno tracejado de uma placa que ainda não existe |
| PDF | Placa verde com o nome e quatro atalhos: Unir, Dividir, Organizar e Imagens |
| Unir, Dividir, Organizar e Imagens para PDF | Cabeçalho verde, igual ao do QR Code |
| Digitalizar | Placa roxo-ameixa com o nome e dois atalhos: Câmera e Fotos |
| Revisar, Página, Ajustar cantos e Exportar do digitalizador | Cabeçalho roxo-ameixa, igual ao do QR Code. A câmera é a tela da Apple, sem placa |
| Ferramenta ainda não feita | Placa só de contorno. A cor dela se decide quando for feita |
| Histórico, Meu contato e Privacidade | Sem placa |

- No máximo uma superfície de cada cor por tela. Duas ferramentas nunca têm a mesma cor.
- O filete fica a 7 da borda, com traço de 1,5. Os furos ficam sobre ele, no meio da altura.
- Dentro da placa só entram branco e botões brancos. Erro e aviso ficam fora dela.
- O azul não é usado em link, seleção, foco nem botão. Quem marca a escolha é a tinta.

## Cores

| Papel | Branco | Contraste | Preto | Contraste |
|---|---|---|---|---|
| Fundo | `#FFFFFF` | | `#000000` | |
| Tinta: texto, ícone, botão, escolha atual | `#121416` | 18,4 | `#FFFFFF` | 21,0 |
| Secundária: rótulo, apoio, "Em breve" | `#5B6168` | 6,2 | `#A3A9B0` | 8,8 |
| Erro | `#C4001A` | 6,2 | `#FF7A7A` | 8,3 |
| Controle: borda de campo e opção | `#7C838B` | 3,8 | `#7F868E` | 5,7 |
| Placa, contra o fundo | `#0047AB` | 8,4 | `#1F62D0` | 3,7 |
| Branco sobre a placa | `#FFFFFF` | 8,4 | `#FFFFFF` | 5,6 |
| Placa do PDF, contra o fundo | `#00663A` | 7,0 | `#1B7A43` | 3,9 |
| Branco sobre a placa do PDF | `#FFFFFF` | 7,0 | `#FFFFFF` | 5,3 |
| Placa do digitalizador, contra o fundo | `#7E2A72` | 8,5 | `#A0338E` | 3,3 |
| Branco sobre a placa do digitalizador | `#FFFFFF` | 8,5 | `#FFFFFF` | 6,2 |
| Atalho da placa, texto `#121416` | `#FFFFFF` | 18,4 | `#FFFFFF` | 18,4 |
| Botão desligado, texto em secundária | `#E4E6E8` | 5,0 | `#26292D` | 6,1 |
| Leve: faixa de aviso, texto em tinta | `#F1F2F4` | 16,4 | `#1B1D20` | 16,8 |
| Linha: só separa conteúdo | `#E1E4E7` | 1,2 | `#2B2E32` | 1,5 |

O verde do PDF fica longe do vermelho de erro e não lembra marca de editor de PDF. Como o azul, clareia no tema preto.

Em `tokens.json`: `cores.placaPdf` e, em `contraste`, `placaPdfSobreFundo`, `sobrePlacaSobrePlacaPdf` e `barraSobrePlacaPdf`. Nos protótipos, `--placa-pdf`.

O roxo-ameixa do digitalizador lembra a tinta do mimeógrafo e do carimbo, as cópias de documento que todo mundo já viu. Foi escolhido por ficar longe das três cores que já existem também para quem tem daltonismo: na simulação de protanopia, deuteranopia e tritanopia, ele fica pelo menos tão afastado do azul, do verde e do vermelho de erro quanto o verde do PDF fica do vermelho na protanopia. Amarelo, laranja e marrom saíram porque se confundem com o verde ou com o erro nessas simulações; roxo-azulado, porque vira azul. Como as outras, clareia no tema preto, e o nome e o ícone sempre acompanham a cor.

Em `tokens.json`: `cores.placaScanner` e, em `contraste`, `placaScannerSobreFundo`, `sobrePlacaSobrePlacaScanner` e `barraSobrePlacaScanner`. Nos protótipos, `--placa-scanner`, em `telas/scanner.css`.

Texto exige 4,5 e controle exige 3. Os valores foram calculados pela fórmula da WCAG e cortados para baixo. O azul é mais claro no tema preto para a placa não sumir no fundo.

Erro sempre tem ícone e frase, além da cor. O QR Code mantém as cores do usuário nos dois temas.

## Tipografia
- **Barlow Condensed 700:** títulos e nomes. Aba 40, placa 34, título na ferramenta 30, nome 28, placa de contorno 22.
- **Barlow 400 e 600:** o resto. Botão e item 17, corpo 16, apoio 15, barra 12.

Não usar a condensada em campo, aviso ou texto corrido.

## Formas
- Raio de 14 na placa, 10 em campo, opção e botão, 33 na barra.
- Campo e opção têm borda de 1 em controle. A opção atual tem borda de 2,5 em tinta e letra 600; na exportação, também um visto.
- Rótulo sempre acima do campo.
- Toque mínimo de 48 x 48.

## Ícones
Traço de 2,2 em grade de 24, pontas e cantos redondos, uma cor. Estão em [`icones/`](icones/), e o app os copia traço por traço. Substituem os ícones em pixel. No item atual da barra, as formas ficam cheias. Uma ferramenta nova segue a mesma grade.

Novos na etapa do PDF:

| Ícone | Uso |
|---|---|
| `unir`, `dividir`, `organizar`, `imagens-em-pdf` | Atalhos da placa do PDF e folha vazia de cada função |
| `favorito`, `favorito-marcado` | Estrela da placa. Marcada, a forma fica cheia: a diferença não é só de cor |
| `arrastar` | Alça para mudar a ordem na lista |
| `remover` | Tirar um arquivo da lista |
| `girar`, `apagar`, `extrair` | Ações das páginas escolhidas em Organizar |
| `desfazer` | Desfazer em Organizar |

`imagens-em-pdf` é a folha com uma foto dentro, para não repetir o ícone da futura ferramenta Imagens, que continua em "Em breve".

Novos na etapa do digitalizador:

| Ícone | Uso |
|---|---|
| `camera` | Atalho Câmera da placa, "Fotografar mais" na revisão |
| `fotos` | Atalho Fotos da placa e "Adicionar fotos". São duas fotos empilhadas, para não repetir o ícone da futura ferramenta Imagens |
| `cantos` | Ajustar os cantos da página |
| `camera-indisponivel` | Folha vazia de câmera indisponível e de permissão negada |

`digitalizar` continua no estado vazio do digitalizador. Girar, Excluir e Desfazer usam os ícones do PDF.

## Símbolo
A mesma ideia do anterior, o canto do QR Code com o lado direito aberto, agora com cantos redondos. Aprovado pelo Luis em 29/12/2026. Fica em [`app/assets/brand/`](../../app/assets/brand/).

| Arquivo | Uso |
|---|---|
| `simbolo.svg` | Uma cor só (`currentColor`), a partir de 24 px |
| `simbolo-16.svg` | 16 px |
| `simbolo-mono.svg` | Na tinta `#121416`, sobre fundo claro |
| `simbolo-claro.svg` | Branco, sobre fundo escuro ou sobre a placa |
| `icone.svg` | Ícone do app, branco sobre o azul da placa |

No início, o nome aparece só em texto, sem símbolo. O logo com o nome desenhado na fonte anterior saiu; não há um novo.

## Barra de vidro
- Só em Menu, Histórico e Perfil. Não aparece em ferramentas, Meu contato nem Privacidade.
- Vidro de verdade: desfoque com sigma 14 e saturação de 180% sobre o que passa atrás, por baixo da tinta do tema. Em Flutter, `BackdropFilter` com `ImageFilter.compose` do desfoque e da matriz `vidro.matrizSaturacao`, que continua a mesma.
- O item atual fica sobre uma marca cheia em tinta, com o ícone preenchido. Para o VoiceOver, "selecionado".
- O conteúdo passa por trás, com 116 de folga no fim da rolagem, ou 130 com fonte a partir de 150%.

| Texto da barra | Branco | Preto |
|---|---|---|
| Sobre o pior fundo possível | 6,8 | 7,5 |
| Sobre a placa azul | 9,7 | 13,2 |
| Sobre a placa verde | 10,3 | 12,8 |
| Sobre a placa roxo-ameixa | 9,4 | 13,3 |
| Item atual, sobre a marca | 18,4 | 21,0 |

O pior caso foi buscado em 5.832 cores de fundo. Não reduza a opacidade da tinta.

**Versão opaca:** com "Aumentar Contraste" (`MediaQuery.highContrast`), a barra perde desfoque e sombra, usa o fundo do tema e ganha borda de 1 em tinta. O Flutter não informa "Reduzir Transparência".

## Movimento
Quatro animações, cada uma com uma função. Veja em [`telas/movimento.html`](telas/movimento.html).

| Animação | Gatilho | O que muda | Duração | Curva | Reduzir Movimento |
|---|---|---|---|---|---|
| Virar a placa: mostra que a ferramenta é a mesma placa | Toque em um atalho | A placa gira no eixo horizontal, troca de face aos 90 graus e vira o cabeçalho. O início some em 140 ms; o conteúdo entra no fim, em 160 ms | 360 ms | `Cubic(0.4, 0, 0.1, 1)` | Transparência, 120 ms |
| Formar o código: mostra que ficou pronto | O conteúdo fica válido pela primeira vez | Os módulos aparecem dos três cantos para o centro | 240 ms, em 8 passos | Linear | Aparece inteiro |
| Deslizar a marca da barra: mostra para onde foi | Toque em outra aba | A marca corre até a aba. A tela troca na hora | 220 ms | `Cubic(0.2, 0, 0, 1)` | Troca direta |
| Confirmar a exportação: diz que deu certo | O iOS informa que o arquivo foi salvo ou enviado | O botão mostra o visto se desenhando e "Pronto", com um toque tátil leve | 200 ms o traço, 1.500 ms na tela | `easeOut` | Visto já desenhado |

- **Voltar usa a transição padrão do iOS**, com o gesto da borda. A placa não desvira: atrasaria a volta e brigaria com o gesto.
- Depois da primeira vez, o código troca direto a cada edição. Animar a cada letra atrapalha quem digita.
- Se a pessoa cancelar a folha do iOS, nada aparece.
- Os blocos de progresso continuam: só depois de 300 ms, parados com Reduzir Movimento.
- Toque em botão, opção e atalho: 80% de opacidade enquanto pressionado.
- Entre Criar, Aparência e Exportar, transição padrão do iOS.
- Nenhuma animação bloqueia o toque.

## Telas
- **Início:** só com o QR Code, cabe em 375 x 812 sem rolar. Com a placa do PDF, "Em breve" passa a precisar de rolagem; as duas placas continuam visíveis sem rolar. Com a do digitalizador, a terceira placa começa a aparecer acima da barra e pede rolagem, como uma lista. "Em breve" é uma lista em cinza, sem cartão, para não parecer botão.
- **Criar:** em 375 x 812, a prévia, os campos e "Exportar" cabem sem rolagem nos quatro tipos. A prévia ocupa o que sobra, de 160 a 250. Se não couber, a tela rola e "Exportar" continua fixo.
- **Segurança** mostra as três opções. Código, Fundo e Logo ficam perto do polegar e abrem a Aparência na aba certa.
- **Aparência:** cada canal tem trilho com a cor que resulta dele e campo com o número.
- **Exportar:** largura em pixels e o maior tamanho impresso com boa nitidez.
- Na tela, o código tem margem de 2 módulos. O arquivo exportado precisa de 4, como pede o padrão do QR Code.

## Fonte ampliada
Conferido em 100%, 130% e 200%, em telas de 390, 375 e 320. O app para em 200%; os textos de 28 ou mais e o rótulo da barra param em 150%, e "Open Tool" no início não amplia.

| O que não cabe | A partir de | Como o app se adapta |
|---|---|---|
| Quatro atalhos na mesma linha | 112% em 375, sempre em 320 | Duas linhas de dois |
| "Calculadoras" em meia tela | 135% em 375, 105% em 320 | "Em breve" em uma coluna |
| Quatro tipos na mesma linha | 150% | Duas linhas de dois |
| Segurança, Código, Fundo e Logo, temas | Quando o texto não cabe | A opção desce para a linha de baixo |
| "Apagar tudo" ao lado do título | Quando o texto não cabe | Desce para a linha de baixo |
| Nome ao lado do código na exportação | 150% | Desce para baixo do código |
| Ação principal em duas linhas | Quando o texto não cabe | O botão cresce |
| "Histórico" na marca da barra | 150% | O rótulo para de crescer, e a margem lateral cai de 20 para 12 |
| Quatro atalhos do PDF na mesma linha | Até 430 de largura, em 100% | Duas linhas de dois. "Organizar" pede 72, contra 60 de "Contato": cada placa usa o seu maior atalho, e a do QR Code continua como está |
| Dois atalhos do PDF na mesma linha | 200% em 320 | Uma coluna, com o ícone ao lado do nome e 56 de altura |
| Miniaturas em Organizar | 320, ou fonte grande | De três para duas colunas: cada miniatura tem pelo menos 96 de largura |
| Miniatura da foto na lista | 150% | Some, para sobrar largura para o nome |
| "Trocar" ao lado do nome, em Dividir e Organizar | 150% | Desce para a linha de baixo, alinhado ao nome, que passa a usar a largura toda |
| Girar, Excluir e Extrair | 150% | Ficam numa linha só, com o rótulo parando em 150%, como na barra, e menos folga dos lados |
| Duas opções de tamanho da página lado a lado | Quando o texto não cabe | O texto da opção quebra linha dentro dela, sem sair da tela |
| Página da tela "Pronto" | 150% | O texto desce para baixo do desenho das folhas |
| Dois atalhos do digitalizador na mesma linha | 200% em 320 | Uma coluna, como no PDF (`data-atalho-minimo="60"`) |
| PDF e JPEG lado a lado na exportação | 150%, ou quando o texto de uma opção não cabe | Um embaixo do outro, com a largura toda |
| Três filtros na mesma linha | Quando "Original" não cabe: `(largura - 56) / 3 - 12 < 56 * escala`. Em 100% cabe até em 320 | Duas colunas. A prévia continua em cima do nome |
| Filtro atual ao lado de Anterior e Próxima | 150% | O nome do filtro sobe para uma linha só dele |
| "Fotografar mais" e "Adicionar fotos" lado a lado | Quando o texto não cabe | Um embaixo do outro; com fonte grande, o texto quebra dentro do botão |
| Foto em Ajustar cantos | Sempre | Ocupa a largura toda, até a altura que sobra; com fonte grande ou tela baixa, a tela rola e a foto fica com pelo menos 260 de altura |

Toda altura é mínima, nunca fixa. Se um erro aparecer fora da vista, a tela rola até ele e o VoiceOver o anuncia. Valor longo em campo rola dentro dele. No histórico, o nome longo quebra linha; no endereço, de preferência antes de ponto ou barra.

## Estados

| Estado | Regra | Tela |
|---|---|---|
| Vazio no formulário | Contorno tracejado com "O código aparece aqui", orientação e ação desligada | `criar-vazio` |
| Erro no campo | Borda de 2,5 na cor de erro, ícone e como corrigir; dados mantidos | `criar-erro` |
| Cor inválida | A cor atual, os canais e a prévia não mudam. Vale para HEX e para R, G e B fora de 0 a 255, vazios ou com letra. O canal pode ficar vazio durante a digitação; o erro aparece quando a pessoa sai dele | `personalizar-invalido`, `personalizar-rgb-invalido` |
| Baixo contraste, abaixo de 4,5 | "Contraste de 2,9 para 1, pode não ser lido", com o valor calculado. "Usar esta aparência" e "Exportar" continuam ativos | `personalizar-contraste`, `criar-contraste` |
| Código igual ou mais claro que o fundo | "O código precisa ser mais escuro que o fundo". "Usar esta aparência" continua ativo | Mesmo aviso de `personalizar-contraste` |
| Logo | "Trocar imagem" e "Remover"; sem logo, só "Escolher imagem" | `personalizar-logo`, `personalizar-sem-logo` |
| Fotos negadas | Reserva: o seletor do iOS costuma não pedir permissão. Só aparece se o acesso for negado; o resto funciona | `personalizar-fotos-negadas` |
| Imagem que não abre | Diz o motivo e oferece "Escolher imagem". O logo anterior, se houver, é mantido | `personalizar-imagem-invalida` |
| Exportando | Aparece após 300 ms; ação desligada com progresso em blocos; voltar cancela | `exportar-andamento` |
| Exportado | "Pronto" no botão, por 1.500 ms | `exportar-pronto` |
| Falha ao exportar | Motivo e "Tentar de novo"; escolhas mantidas | `exportar-falha` |
| Histórico vazio e desligado | Frase curta e uma ação. Desligado com itens, aviso no topo da lista com "Ligar" | `historico-vazio`, `historico-desativado`, `historico-desligado-com-itens` |
| Apagar | Um item: arrastar para a esquerda, e ação "Apagar" no VoiceOver. Tudo: pede confirmação | `historico-apagar-item`, `historico-apagar-tudo` |
| Perfil vazio e edição | Tudo opcional; "Apagar meus dados" na edição | `perfil-vazio`, `perfil-editar`, `perfil-editar-vazio` |
| Sem internet | Nada muda, nenhum aviso. Vale também para o PDF | |
| PDF: nada escolhido | Folha tracejada com o ícone da função, uma frase do que fazer e o botão de escolher | `pdf-unir-vazio`, `pdf-dividir-vazio`, `pdf-organizar-vazio`, `pdf-imagens-vazio` |
| PDF: lendo | Blocos de progresso no lugar das páginas e do tamanho; a ação espera | `pdf-unir-lendo`, `pdf-organizar-lendo` |
| PDF ou imagem que não dá para usar | Não entra na lista. Uma caixa com borda de erro diz quantos ficaram de fora e o motivo de cada um; os outros continuam. "Entendi" fecha | `pdf-unir-recusados`, `pdf-imagens-recusadas` |
| PDF assinado | Entra, com a etiqueta "Assinado" e o aviso de que a assinatura deixa de valer | `pdf-unir-avisos`, `pdf-dividir` |
| O que pode se perder | Faixa leve "Antes de unir", "Antes de dividir" ou "Antes de gerar", logo abaixo dos arquivos. Só os itens que o arquivo tem, e segue o estado: tirar o arquivo assinado tira o aviso; marcadores na união só quando um arquivo que não é o primeiro os tem; links e marcadores ao dividir e organizar só quando alguma página fica de fora, inclusive ao extrair parte das páginas. Sem nenhum item, a faixa some | `pdf-unir-avisos`, `pdf-dividir`, `pdf-organizar` |
| Intervalo inválido | Erro no campo, sem "Vai gerar" e com a ação desligada. Aparece ao sair do campo; some assim que o texto fica válido | `pdf-dividir-erro` |
| Todas as páginas escolhidas | "Excluir" desligado e o motivo no fim da área que rola, logo acima das ações | `pdf-organizar-todas` |
| Gerando | Após 300 ms: "Unindo as páginas: 120 de 300", a porcentagem, um trilho e "Cancelar". Alça, tirar e adicionar somem. Na gravação final, "Gravando o arquivo" com o trilho tracejado | `pdf-unir-andamento` |
| Falta de espaço | Erro no topo da área que rola, com quanto liberar, e "Tentar de novo" fixo; a lista fica. O rodapé fixo leva só a ação, para não engolir a tela com fonte grande | `pdf-unir-sem-espaco` |
| Erro sem motivo conhecido | Mesmo formato, com "Não deu para concluir". O iOS nem sempre diz o motivo | `pdf-unir-falha` |
| Pronto | Folhas desenhadas, páginas e tamanho, nome sugerido que pode ser trocado e "Salvar ou compartilhar". O app avisa que não guarda o PDF | `pdf-pronto`, `pdf-dividir-pronto`, `pdf-organizar-pronto`, `pdf-extrair-pronto`, `pdf-imagens-pronto` |
| Digitalizar: câmera indisponível | Folha tracejada com a câmera riscada, o motivo, "Escolher na galeria" e "Escolher nos arquivos". É o que o simulador mostra. Vinda da revisão, avisa que as páginas continuam lá | `scanner-camera-indisponivel` |
| Digitalizar: permissão negada | O motivo, os três passos até a chave da câmera, "Da galeria", "Dos arquivos" e, fixo embaixo, "Abrir os Ajustes" | `scanner-camera-negada` |
| Digitalizar: lendo as fotos | Uma folha tracejada com blocos de progresso por foto; "Exportar" espera | `scanner-importando` |
| Digitalizar: foto que não dá para usar | Mesma caixa de recusados do PDF; as outras fotos entram | `scanner-revisar-fotos` |
| Digitalizar: folha não encontrada | A foto entra inteira, com a etiqueta "Ajustar" e um aviso que diz qual página conferir | `scanner-revisar-fotos` |
| Digitalizar: de onde vêm as fotos | Folha por cima da tela com "Da galeria", "Dos arquivos" e "Cancelar". Vale para o atalho Fotos e para "Adicionar fotos" | `scanner-origem` |
| Digitalizar: páginas novas e página excluída | As novas entram no fim, com um aviso; depois de excluir, a grade se renumera e "Desfazer" fica ligado | `scanner-revisar-acrescentadas`, `scanner-revisar-excluida` |
| Digitalizar: sem páginas | Folha tracejada, "Nenhuma página", "Desfazer", "Fotos da galeria", "Fotos dos arquivos" e "Fotografar" | `scanner-vazio` |
| Digitalizar: todas as fotos recusadas | Caixa de recusados e "Nenhuma foto entrou", com as mesmas saídas | `scanner-vazio-recusadas` |
| Digitalizar: sair sem exportar | Pede confirmação: "Descartar e sair" ou "Continuar revisando" | `scanner-sair` |
| Digitalizar: cantos inválidos | Borda tracejada, erro abaixo da foto e "Usar este recorte" desligado; o recorte anterior continua valendo. Se o erro estiver fora da vista, a tela rola até ele ao soltar a alça, nunca durante o arrasto; pelo teclado ou pelo VoiceOver, na hora | `scanner-cantos-invalido` |
| Digitalizar: exportando | Igual ao PDF: após 300 ms, "Preparando as páginas: 2 de 3", trilho e "Cancelar"; na gravação final, trilho tracejado | `scanner-exportar-andamento` |
| Digitalizar: falta de espaço e página que não abre | Erro no topo, com o que fazer; as escolhas ficam | `scanner-sem-espaco`, `scanner-exportar-foto` |
| Digitalizar: pronto | Como no PDF. Em JPEG, "Começo do nome" e a lista dos arquivos | `scanner-pronto`, `scanner-pronto-jpeg` |

Nos dois avisos de cor, a conferência antes de exportar avisa de novo, sem impedir.

### Histórico
Desligar o histórico só para de guardar códigos novos: os que já existem ficam até a pessoa tocar em "Apagar histórico". A tela `historico-desativado` vale quando não há nada guardado; havendo itens, a lista continua visível, com o aviso no topo.

A chave "Guardar neste aparelho" vem ligada. Desligada, fica só com o contorno e o cursor à esquerda; toque nela em `perfil` para ver.

- **Miniatura:** link, texto e contato mostram o código. Wi-Fi não: o código leva a senha, e ela não é guardada.
- **Grupos:** "Hoje", "Ontem", "Últimos 7 dias" (de 2 a 7 dias atrás) e, para os mais antigos, mês e ano ("Novembro de 2026"). Contam dias do calendário, no fuso do aparelho. Grupo sem itens não aparece.
- **Título do item:** nome da rede; endereço sem `https://`, `http://` e `www.`; primeira linha do texto; nome do contato ou, na falta, telefone ou e-mail.

### Sobre
- "Licenças de terceiros" e "Privacidade" abrem telas, por isso têm seta. A de licenças pode usar a lista padrão do Flutter, com o tema do app.
- O texto de privacidade está em `privacidade`. O endereço do repositório é só texto: nenhum pacote aprovado abre o navegador.
- Histórico e Perfil não entram no backup do iPhone, por decisão do Luis. A tela de privacidade diz isso e avisa que os dados não acompanham a troca de aparelho.

### Mensagens

Mensagens sem tela própria, no mesmo formato de aviso:
- Código ilegível: "Este código pode não ser lido. Aumente o contraste ou tire o logo."
- Verificação indisponível: "Não deu para conferir a leitura neste aparelho. Teste com a câmera antes de imprimir."
- Texto longo demais: "O texto não cabe em um QR Code. Reduza o texto para gerar o código."
- Wi-Fi reaberto do histórico: "A senha não fica guardada. Escreva a senha para gerar o código."

## PDF

### Menu e favoritos
- Cada placa tem uma estrela no canto de cima, com toque de 48. Marcada, fica cheia. No VoiceOver é um botão "Favoritar PDF", com o estado "selecionado"; a placa também ganha essa ação.
- Favoritas sobem para o topo, na ordem em que foram marcadas; as outras ficam na ordem de sempre. A placa desliza até o lugar novo em 220 ms, com `Cubic(0.2, 0, 0, 1)`; com Reduzir Movimento, troca direto. O VoiceOver diz "PDF nos favoritos, no topo do menu".
- Não há título "Favoritos": com duas ferramentas, a estrela cheia basta. Reavaliar com quatro ou mais.

### Lista de arquivos
- Alça à esquerda, nome com páginas e tamanho, e tirar à direita, os dois com toque de 48. O nome longo quebra linha, de preferência no hífen.
- Arrastar pela alça: a linha ganha borda de 2,5 em tinta e as outras abrem espaço. No VoiceOver, ações "Mover para cima" e "Mover para baixo".
- O PDF sai na ordem da lista, e a tela diz isso. Tirar o último arquivo volta ao estado vazio.
- Em Dividir e Organizar há um arquivo só, com "Trocar" no lugar da alça e do tirar.
- Unir pede dois arquivos: com um, a ação fica desligada com "Escolha pelo menos dois PDFs".

### Dividir
- "Por intervalos de páginas" ou "Uma página por arquivo". Abaixo do campo, "Vai gerar 2 arquivos" e a lista, até quatro itens e "E mais 8".
- Hífen junta páginas e vírgula separa arquivos. Travessão curto (–) e sinal de menos (−), que vêm de teclado ou texto colado, valem como hífen.
- Espaços e vírgulas sobrando não são erro: partes vazias são ignoradas. Texto só com vírgulas ou espaços conta como vazio, com erro e ação desligada.
- Intervalos que se repetem são aceitos, e cada um vira um arquivo, mas nunca mais arquivos do que o PDF tem páginas.
- A ação diz quantos arquivos: "Dividir em 2 arquivos" ou "Criar 1 arquivo".

### Organizar
- Miniaturas de pelo menos 96 de largura. A página continua branca no tema preto, porque é o documento. O número embaixo é o da página no arquivo original; a ordem da grade é a do arquivo novo.
- Tocar escolhe e tocar de novo tira. A escolhida tem borda de 2,5 em tinta e o visto. Segurar por 400 ms e arrastar muda a ordem.
- Com páginas escolhidas, a ação principal dá lugar a Girar, Excluir e Extrair. Girar vira 90 graus para a direita a cada toque, e o rótulo diz "girada".
- "Desfazer" volta um passo de cada vez: ordem, giro e exclusão. Escolher não conta como passo. Desligado quando não há o que desfazer.
- Extrair cria um PDF só com as escolhidas e abre o "Pronto"; a organização da tela fica como estava.
- A faixa "Antes de gerar" aparece com página excluída e também com páginas escolhidas que não são todas, porque Extrair deixaria páginas de fora. O texto serve aos dois casos: "os que levam a páginas que ficarem de fora são retirados".
- Se a faixa está fora da vista, o primeiro toque em Extrair rola até ela e o VoiceOver a lê; o segundo extrai. Mudar a escolha volta a pedir os dois toques. Com a faixa à vista, um toque basta.

### Imagens para PDF
- Lista igual à de arquivos, com a miniatura da foto. "Da galeria" e "Dos arquivos" para adicionar.
- Tamanho da página: "A4" ou "Da imagem". No A4 não há margem: a folha fica de pé ou deitada como a imagem, e a imagem cresce ou encolhe até encostar em dois lados, centrada, sem corte nem distorção. "Da imagem" faz a página do tamanho da foto.
- A tela avisa que a localização, a data e os outros dados das fotos não vão para o PDF.

### Pronto e nome sugerido
- O PDF não fica no app. Voltar descarta o arquivo criado e mantém as escolhas.
- O nome aparece num campo, sem `.pdf`, que fica ao lado e não se apaga. Vazio, erro no campo e ação desligada. Barra, barra invertida e dois-pontos não são erro: o app os troca por `_` ao salvar, sem aviso.

| Função | Nome sugerido |
|---|---|
| Unir | Primeiro arquivo e `-unido`: `cardapio-verao-unido.pdf` |
| Dividir, por intervalos ou uma página por arquivo | Começo do nome, editável, e o número com pelo menos dois algarismos: `contrato-padaria-01.pdf`, `contrato-padaria-02.pdf`. A partir de 100 arquivos, três: `-001` a `-120` |
| Organizar | `-organizado` |
| Extrair | `-paginas-2-5`, ou `-paginas-escolhidas` se não forem seguidas |
| Imagens | `imagens-29-12-2026.pdf` |

### Mensagens do PDF
- Senha: "orcamento-2027.pdf tem senha. O Open Tool não abre arquivos com senha."
- Danificado: "tabela-precos-antiga.pdf está danificado e não abre."
- Restrição: "manual-forno.pdf não permite alterações. Quem criou o arquivo bloqueou mudanças."
- Imagem que não abre: "foto.heic não abriu. Escolha outra imagem."
- Mais intervalos que páginas: "São 13 intervalos, e o arquivo tem 12 páginas. Faça no máximo 12 arquivos."
- Assinatura: "A de contrato-padaria.pdf deixa de valer no arquivo novo."
- Formulário: "O que foi preenchido continua visível, mas os campos podem deixar de ser editáveis."
- Marcadores, na união: "Ficam só os do primeiro arquivo da lista. Os de cardapio-verao.pdf saem."
- Marcadores e links, ao dividir: "Os que levam a páginas de outro arquivo são retirados." Ao organizar e extrair: "Os que levam a páginas que ficarem de fora são retirados."
- Texto com fontes malformadas: **não é avisado**. O app não consegue detectar; copiar o texto desses PDFs pode trazer espaços no meio das palavras.
- Mais de 5.000 páginas: "catalogo-completo.pdf tem mais de 5.000 páginas. O Open Tool abre até 5.000."
- Imagem grande demais: "panorama-praia.jpg é grande demais para abrir neste aparelho. Use uma cópia menor da imagem." O limite é de 100 milhões de pixels.
- Formato de imagem: "convite-animado.gif não é JPEG, PNG nem HEIC."
- Arquivo muito grande: "Este arquivo é grande. Pode demorar e usar bastante memória."
- Intervalo: "A página 15 não existe. O arquivo tem 12 páginas." / "Escreva do menor para o maior: 3-7, não 7-3." / "As páginas começam em 1." / "Use só números, hífen e vírgula. Exemplo: 1-3, 5." / "Escreva as páginas de cada arquivo. Exemplo: 1-3, 5."
- Todas as páginas: "Não dá para excluir todas. Deixe pelo menos uma página."
- Cancelar: "Se cancelar, nada é salvo. Os originais não mudam." Durante a gravação final: "Cancelando. O arquivo é descartado assim que a gravação terminar."
- Falta de espaço: "Não deu para criar o PDF porque falta espaço no aparelho. Libere uns 110 MB e tente de novo."
- Erro sem motivo conhecido: "Não deu para concluir. Os originais não mudaram. Tente de novo."
- Falta de memória: "Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo."
- Pronto: "O Open Tool não guarda PDFs. Salve ou compartilhe antes de sair desta tela."

## Digitalizador

Telas com o prefixo `scanner-` em [`telas/`](telas/), com os estilos em `telas/scanner.css` e o comportamento em `telas/scanner.js`. As folhas de exemplo são desenhadas no próprio protótipo, com conteúdo fictício ("Padaria Sol Nascente", "Pedido 0042").

### Fluxo
1. Menu: placa Digitalizar, com Câmera e Fotos.
2. Primeira captura, pelo atalho Câmera: a tela da Apple (`VNDocumentCameraViewController`), que não é desenhada aqui. Ela acha a folha, fotografa sozinha ou pelo botão e devolve as páginas. Desistir volta ao menu sem aviso. `scanner-camera` só simula os resultados.
3. Fotos: uma folha pergunta "De onde vêm as fotos?", com "Da galeria" (o seletor de fotos do iOS) e "Dos arquivos" (o seletor de arquivos). As fotos passam por "Lendo 3 fotos" enquanto a folha é procurada em cada uma (`scanner-origem`, `scanner-importando`).
4. Revisar: a grade das páginas, com "Fotografar mais", "Adicionar fotos" e "Exportar". "Fotografar mais" abre a mesma câmera da Apple, mas com páginas na sessão: desistir, câmera indisponível, permissão negada ou voltar de qualquer uma dessas telas volta à revisão, sem perder nada. As fotos novas, da câmera ou das fotos, entram no fim (`scanner-revisar-acrescentadas`). "Adicionar fotos" abre a mesma folha de origem.
   Sem páginas ("Nenhuma página" ou "Nenhuma foto entrou"), "Fotografar" também abre a câmera: desistir, câmera indisponível, permissão negada ou voltar dessas telas volta ao estado sem páginas, com o "Desfazer" quando ele existe, e não ao menu.
5. Página: prévia grande, filtro, girar, ajustar os cantos e excluir.
6. Exportar: PDF ou JPEG, andamento e a tela "Pronto" com o nome.

### Câmera
- A permissão da câmera só é pedida quando a pessoa toca em Câmera, "Fotografar" ou "Fotografar mais". Nunca ao abrir o app nem ao abrir o digitalizador pelo atalho Fotos.
- Câmera indisponível (simulador, aparelho sem câmera ou câmera ocupada) e permissão negada levam às telas próprias, com cabeçalho roxo-ameixa. As duas oferecem as fotos já tiradas, da galeria e dos arquivos: a ferramenta continua útil. Vindas de "Fotografar mais", dizem que as páginas continuam na revisão, e voltar leva até elas.
- "Abrir os Ajustes" abre a página do Open Tool nos Ajustes do iPhone, onde fica a chave da câmera. Ao voltar ao app, a câmera é tentada de novo só quando a pessoa tocar em Câmera.

### Revisar
- Miniaturas de pelo menos 96 de largura, como em Organizar. A página continua clara no tema preto, porque é o documento. Embaixo, a posição e o filtro: "2 · Cores vivas". A informação não depende da cor da miniatura.
- Tocar abre a página. Segurar por 400 ms e arrastar muda a ordem: a miniatura ganha borda de 2,5 em tinta e as outras abrem espaço; os números se refazem ao soltar.
- "Desfazer" volta um passo: ordem, giro, filtro e exclusão. Desligado quando não há o que desfazer.
- No VoiceOver, cada miniatura diz "Página 2 de 3, Cores vivas. Toque para editar" e tem as ações "Mover para antes", "Mover para depois", "Girar", "Ajustar os cantos" e "Excluir".
- Novas páginas, da câmera ou das fotos, entram no fim, com o filtro inicial (veja Filtros).
- Excluir, na página, volta à grade sem perguntar: o VoiceOver diz "Página 2 excluída. Dá para desfazer." e "Desfazer" fica ligado.
- Voltar com páginas pede confirmação. Depois de salvar ou compartilhar, voltar não pergunta mais. Excluir a última página leva a "Nenhuma página", com "Desfazer" (`scanner-revisar-excluida`, `scanner-vazio`). Se todas as fotos escolhidas forem recusadas e não houver outras páginas, a tela é "Nenhuma foto entrou" (`scanner-vazio-recusadas`).

### Filtros
- Nesta ordem, cada um com a prévia da própria página. O atual tem borda de 2,5, letra 600 e o visto. Três por linha; dois quando "Original" não couber, como em fonte grande.

| Filtro | O que faz |
|---|---|
| Original | A foto recortada e girada, sem tratamento |
| Cores vivas | Tira a sombra, deixa o papel branco, inclusive o amarelado, e realça o texto e as cores de carimbo, caneta e marca-texto |
| Clarear | Tira a sombra com mais suavidade e mantém as tintas e parte do tom do papel |
| Tons de cinza | Tira a sombra e a cor |
| Preto e branco | Só tinta e papel, decidido região por região, sem perder o texto na sombra |

- Filtro inicial: Cores vivas para páginas da câmera e fotos em que a folha foi encontrada. Foto sem folha entra em Original, porque tratar a mesa junto piora a foto; depois de ajustar os cantos, a pessoa escolhe o filtro. O antigo Realçar saiu: Cores vivas ocupa o lugar dele.
- Caixa de cor, foto e sobra de mesa não são tratadas como papel: perdem a sombra, mas não são clareadas. Página escura, como um slide, só ganha contraste. Na dúvida, o filtro preserva o conteúdo, mesmo que sobre um resto de sombra. Tarja, faixa ou página de fundo escuro com texto claro continua como está. Onde um detalhe sumiria no filtro, o trecho volta quase como era na foto.
- "Usar o filtro em": "Esta página" ou "Todas as 3 páginas". Tocar em "Todas" aplica o filtro atual a todas na hora; enquanto "Todas" estiver marcado, trocar o filtro troca em todas. Voltar a "Esta página" não desfaz nada: só as próximas trocas ficam nesta página. O VoiceOver diz "Preto e branco em todas as 3 páginas".
- A prévia é reduzida e pedida sob demanda. A foto original não muda: o filtro só é aplicado ao exportar, e a tela diz isso.
- Girar vira 90 graus para a direita a cada toque, com a mesma animação do Organizar. "Anterior" e "Próxima" trocam de página sem voltar à grade; arrastar a prévia para o lado faz o mesmo.

### Ajustar cantos
- Mostra a foto inteira, como veio, com o lado de fora da folha escurecido. As quatro alças começam no recorte automático.
- Alça: círculo branco de 26 com anel em `#121416` e outro branco, para aparecer em qualquer foto; toque de 48. Arrastando, ela vira um anel vazio, para o ponto exato ficar à vista. A alça não sai da foto.
- Lupa: círculo de 112 com aumento de 3 vezes e uma mira no centro, no meio da borda oposta ao canto arrastado, longe do dedo e das outras alças. Só aparece enquanto o dedo está na tela. Com Reduzir Movimento, aparece e some sem transição.
- "Voltar ao recorte automático" devolve as alças ao que o app encontrou; desligado quando elas já estão lá. Numa página da câmera da Apple, o recorte automático é a página como a câmera a devolveu.
- Cantos inválidos: a borda fica tracejada, o erro aparece abaixo da foto e "Usar este recorte" desliga. Se o erro ficar fora da vista, a tela rola até ele só ao soltar a alça: rolar durante o arrasto tira a alça de baixo do dedo. O recorte anterior continua valendo até a pessoa corrigir ou voltar.
- VoiceOver: cada alça é um elemento ajustável, "Canto de cima, à esquerda", com o valor "a 17% da esquerda e 16% do alto". Deslizar para cima ou para baixo move 1% na vertical; as ações "Mover para a esquerda", "Mover para a direita", "Mover para cima" e "Mover para baixo" movem 1% de cada vez. Ao parar, se houver erro, ele é lido. No protótipo, as setas do teclado fazem o papel dessas ações.

### Exportar
- PDF, com todas as páginas num arquivo, ou JPEG, uma imagem por página. A ação diz o que vai sair: "Criar PDF" ou "Criar 3 imagens JPEG".
- A tela avisa que a localização, a data e os outros dados das fotos não vão para o arquivo.
- Andamento, falta de espaço e "Pronto" seguem o PDF. Voltar do "Pronto" ou de um erro descarta o arquivo criado e mantém as páginas e o formato escolhido.

| Formato | Nome sugerido |
|---|---|
| PDF | `documento-30-12-2026.pdf` |
| JPEG | `documento-30-12-2026-01.jpg` a `-03.jpg`; a partir de 100 páginas, três algarismos |

A data é a do aparelho, no formato dia, mês e ano. O nome segue as regras do PDF: sem extensão no campo, vazio é erro, e barra, barra invertida e dois-pontos viram `_` ao salvar.

### Mensagens do digitalizador
- Câmera indisponível: "A câmera não está disponível. Este aparelho não tem câmera, ou outro app está usando a câmera agora. Dá para digitalizar fotos que você já tirou."
- Permissão negada: "O Open Tool não tem acesso à câmera. Para fotografar documentos, permita a câmera nos Ajustes do iPhone. O Open Tool não envia as fotos para lugar nenhum."
- Texto do pedido de permissão do iOS (`NSCameraUsageDescription`): "A câmera fotografa os documentos que você digitalizar. O Open Tool não envia as fotos para lugar nenhum." Não prometer que as fotos "não saem do aparelho": a pessoa compartilha o resultado depois.
- Origem das fotos: "De onde vêm as fotos?", "Cada foto vira uma página. Pode ser JPEG, PNG ou HEIC.", "Da galeria", "Dos arquivos" e "Cancelar".
- Vindo da revisão, sem câmera: "As 3 páginas continuam na revisão. Voltar leva até elas."
- Páginas novas: "2 páginas novas entraram no fim, com o filtro Cores vivas."
- Excluída: "Página 2 excluída. Dá para desfazer."
- Todas recusadas: "Nenhuma das 2 fotos entrou.", "Nenhuma foto entrou" e "As fotos escolhidas não dão para usar. Escolha outras ou fotografe uma folha."
- Lendo: "Lendo 3 fotos" e "Procurando a folha em cada foto. A localização e a data das fotos não são usadas."
- Folha não encontrada: "Na página 3 a folha não foi encontrada, e a foto entrou inteira. Toque nela e ajuste os cantos."
- Fotos recusadas: as mesmas do PDF ("panorama-praia.jpg é grande demais...", "convite-animado.gif não é JPEG, PNG nem HEIC.", "foto.heic não abriu. Escolha outra imagem."), com o título "2 fotos não entraram. As outras continuam aqui."
- Cantos que se cruzam: "Os cantos não formam uma folha. Arraste até as linhas não se cruzarem."
- Área pequena: "A área ficou pequena demais. Afaste os cantos."
- Sair: "Sair sem exportar?" e "As 3 páginas são descartadas. O Open Tool não guarda digitalizações."
- Sem páginas: "Nenhuma página" e "Você excluiu todas as páginas. Fotografe uma folha ou escolha fotos já tiradas."
- Cancelar a exportação: "Se cancelar, nada é salvo. As páginas continuam aqui."
- Falta de espaço: "Não deu para criar o PDF porque falta espaço no aparelho. Libere uns 40 MB e tente de novo." Em JPEG, "as imagens" no lugar de "o PDF".
- Página que não abre na exportação: "A página 2 não abriu, e o arquivo não foi criado. Exclua essa página ou fotografe de novo e tente outra vez."
- Falta de memória: "Não deu para terminar porque o aparelho ficou sem memória. Feche outros apps ou use menos páginas e tente de novo."
- Erro sem motivo conhecido: "Não deu para concluir. As páginas continuam aqui. Tente de novo."
- Pronto: "O Open Tool não guarda digitalizações. Salve ou compartilhe antes de sair desta tela."
- Sem internet: nada muda, nenhum aviso.

## Tom de voz
Direto e calmo, em português do dia a dia. Diz o que aconteceu e o que fazer. Verbo na ação: "Exportar", "Tentar de novo". Sem exclamação, sem jargão, sem culpar o usuário e sem promessa vaga.

| Em vez de | Escreva |
|---|---|
| "Ops! Algo deu errado." | "Não deu para criar o arquivo porque falta espaço no aparelho." |
| "URL inválida" | "O endereço tem um espaço. Tire o espaço depois de “padaria” para gerar o código." |
| "Seus dados estão 100% seguros" | "Fica só neste aparelho." |

## Para o `flutter-dev`

**Mudam**
- `tokens.dart` e `tokens_test.dart`: leem a raiz de `tokens.json`.
- `tool_header`: vira o cabeçalho azul, com a versão neutra para Meu contato e Privacidade.
- `labeled_field`: rótulo acima e borda em volta. "Rede" passa a "Nome da rede", sem o exemplo dentro do campo.
- `text_tabs`: vira a escolha com borda, usada em tipo, segurança, aparência, formato, largura e tema.
- `primary_button` e `secondary_button`: raio de 10, 56 de altura e o estado "Pronto".
- `primary_button` só lê `MediaQuery.disableAnimationsOf`. No iOS, "Reduzir Movimento" chega em `reduceMotion`: leia os dois, em um lugar só.
- `line_icon`: traço redondo de 2,2 e os ícones novos. `pixel_grid` sai, exceto se o símbolo atual continuar em uso.
- `notice`, `empty_state`, `list_row`, `section_title` e `tab_title`: tipografia, medidas e placa tracejada.
- Barra: marca em tinta que desliza. O vidro continua o mesmo.

**Novos**
- Placa (filete e furos em `CustomPainter`), atalhos, placa de contorno e transição de virar.
- Prévia que ocupa o espaço que sobra e o código que se forma.

**Novos na etapa do PDF**
- Cor da placa do PDF e a regra de colunas por placa (`data-atalho-minimo` nos protótipos).
- Estrela de favorito na placa e a reordenação do menu.
- Linha de arquivo (alça, dados, etiqueta, tirar), faixa "Antes de...", caixa de arquivos recusados, trilho de andamento, grade de miniaturas com escolha, barra de ações de página e a tela "Pronto" com o nome.

**Novos na etapa do digitalizador**
- Cor da placa do digitalizador (`placaScanner`) e a placa com dois atalhos, que cai para uma coluna com `data-atalho-minimo="60"`.
- Grade de páginas da revisão: miniatura da página com filtro e giro, legenda "posição · filtro", segurar e arrastar, desfazer e as ações do VoiceOver. Aproveita a grade de Organizar, sem a escolha por toque.
- Seletor de filtro com prévia: cinco botões com a miniatura da página em cada filtro, em três ou duas colunas, e a escolha "Esta página" ou "Todas as N páginas".
- Prévia grande da página, com Anterior e Próxima e a barra Girar, Cantos e Excluir (a barra de ações de página do PDF).
- Alças de canto com lupa: foto inteira com véu fora da folha, quatro alças de 48, lupa de 112 com aumento de 3, borda tracejada quando inválido, "Voltar ao recorte automático" e as ações do VoiceOver.
- Escolha PDF ou JPEG (opção larga com explicação e visto) e a tela "Pronto" com a lista dos JPEGs.
- Folha "De onde vêm as fotos?" (galeria ou arquivos), usada pelo atalho Fotos e por "Adicionar fotos".
- Sessão do digitalizador: com páginas, cancelar ou falhar a câmera e voltar dos avisos levam à revisão.
- Avisos de câmera indisponível e de permissão negada, com os passos numerados até os Ajustes e a abertura dos Ajustes pela ponte nativa.
- Etiqueta "Ajustar" na miniatura sem folha encontrada.

**Ordem sugerida**
1. Fontes, tokens e teste.
2. Botão, campo, escolha, aviso e ícones, com a leitura de "Reduzir Movimento".
3. Placa, início e barra.
4. Cabeçalho, Criar e Aparência.
5. Exportar, Histórico e Perfil, já no desenho novo, nas tasks deles.
6. Movimento, por último: o app fica completo sem ele.
