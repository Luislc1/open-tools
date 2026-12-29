# Identidade visual - Open Tool

Direção **Placa de balcão**, aprovada pelo Luis em 29/12/2026. Substitui a interface só em preto e branco de 28/12.

- Telas: [`telas/index.html`](telas/index.html). Animações: [`telas/movimento.html`](telas/movimento.html).
- Valores: [`tokens.json`](tokens.json).
- Ícones: [`icones/`](icones/). Fontes: [`licencas.md`](licencas.md).

## Conceito
O QR Code vai parar na parede do balcão, na porta e na mesa. O app parece a placa esmaltada que já está lá: azul chapado, filete branco, dois parafusos e letra condensada. O resto é papel branco ou fundo preto, com campos e botões simples.

**A cor é da ferramenta.** Azul quer dizer QR Code. No início ele é a placa; dentro da ferramenta, o cabeçalho. Fora dela, a tela é neutra.

Não usar: gradiente, sombra fora da barra, vidro fora da barra, emoji como ícone, ilustração genérica, textura de metal ou parafuso com relevo.

## A placa

| Onde | Forma |
|---|---|
| Início | Placa azul com o nome e quatro atalhos brancos |
| Criar, Aparência e Exportar | A placa virou cabeçalho: azul até o alto da tela, filete dos lados e embaixo |
| Perfil | Placa com o contato da pessoa e "Criar meu QR Code" |
| Histórico vazio ou desligado | Contorno tracejado de uma placa que ainda não existe |
| Segunda ferramenta pronta | Placa só de contorno. A cor dela se decide quando for feita |
| Histórico, Meu contato e Privacidade | Sem placa |

- No máximo uma superfície azul por tela.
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
| Atalho da placa, texto `#121416` | `#FFFFFF` | 18,4 | `#FFFFFF` | 18,4 |
| Botão desligado, texto em secundária | `#E4E6E8` | 5,0 | `#26292D` | 6,1 |
| Leve: faixa de aviso, texto em tinta | `#F1F2F4` | 16,4 | `#1B1D20` | 16,8 |
| Linha: só separa conteúdo | `#E1E4E7` | 1,2 | `#2B2E32` | 1,5 |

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
- **Início:** cabe em 375 x 812 sem rolar. "Em breve" é uma lista em cinza, sem cartão, para não parecer botão.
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
| Sem internet | Nada muda, nenhum aviso | |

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

**Ordem sugerida**
1. Fontes, tokens e teste.
2. Botão, campo, escolha, aviso e ícones, com a leitura de "Reduzir Movimento".
3. Placa, início e barra.
4. Cabeçalho, Criar e Aparência.
5. Exportar, Histórico e Perfil, já no desenho novo, nas tasks deles.
6. Movimento, por último: o app fica completo sem ele.
