# Identidade visual - Open Tool

Direção escolhida pelo Luis em 28/12/2026: interface branca e preta com barra de vidro.
Valores em [`tokens.json`](tokens.json), telas em [`telas/index.html`](telas/index.html), marca e ícones em `app/assets/brand/`.

## Conceito
O QR Code é a primeira ferramenta, e a interface nasce dele: preto, branco e módulos quadrados. Hierarquia vem de tamanho, peso e inversão de cor, não de enfeite. A única peça curva e translúcida é a barra de navegação, que flutua sobre o conteúdo.

A cor só aparece em dois casos: a que o usuário escolhe para o código e o vermelho de erro.

Não usar: gradiente, sombra fora da barra, canto arredondado fora da barra, emoji como ícone, ilustração genérica.

## Símbolo e logo
O símbolo é o canto localizador do QR Code com o lado direito aberto: a caixa de ferramentas aberta. Grade de 7 x 7.

| Arquivo | Uso |
|---|---|
| `simbolo.svg`, `simbolo-claro.svg` | Sobre branco, sobre preto |
| `simbolo-mono.svg`, `logo-mono.svg` | Uma cor só (`currentColor`) |
| `simbolo-16.svg` | 16 px, 32 px e 48 px: a grade cai em pixels inteiros |
| `logo.svg`, `logo-claro.svg` | Símbolo e nome, com o nome em curvas |

- Tamanhos do símbolo: múltiplos de 7 (14, 21, 28, 35). No menu, 35.
- Área livre em volta: 1 módulo do símbolo (1/7 da largura).
- Não girar, não fechar o lado aberto, não colorir, não arredondar.

## Cores

| Papel | Branco | Contraste | Preto | Contraste |
|---|---|---|---|---|
| Fundo | `#FFFFFF` | | `#000000` | |
| Tinta: texto, ícone, botão | `#000000` | 21,0 | `#FFFFFF` | 21,0 |
| Secundária: rótulo, apoio, "Em breve" | `#595959` | 7,0 | `#A6A6A6` | 8,6 |
| Erro | `#C4001A` | 6,2 | `#FF7A7A` | 8,3 |
| Controle: borda de campo e botão | `#858585` | 3,6 | `#7D7D7D` | 5,1 |
| Linha: só separa conteúdo | `#D6D6D6` | 1,4 | `#333333` | 1,6 |

Texto exige 4,5 e controle exige 3. Destaque é inversão: tinta no fundo, fundo no texto. Erro sempre tem ícone e frase, além da cor. O QR Code mantém as cores do usuário nos dois temas.

## Tipografia
Schibsted Grotesk, pesos 400, 500, 700 e 800. Título de aba 40, destaque 26, nome no menu 20, botão 18, corpo 17, apoio 15, legenda 14, barra 12. Títulos usam espaçamento negativo. Licença em [`licencas.md`](licencas.md).

## Ícones
- **Ferramentas:** grade de 11 x 11 módulos, uma cor, sem suavização. Usar em múltiplos de 11 (66 no menu, 22 no mínimo). Uma ferramenta nova segue a mesma grade.
- **Barra e ações:** traço de 2,4 em 24 x 24, cantos retos. No item atual, Menu e Perfil ficam preenchidos.
- A arquitetura não prevê pacote de SVG. As grades também estão em `tokens.json`, em `icones`, para desenhar com `CustomPainter`.

## Barra de vidro
- Só em Menu, Histórico e Perfil. Não aparece em ferramentas nem na edição do contato.
- Desfoque com sigma 14 e saturação de 180%, por baixo da tinta do tema. Em Flutter, `BackdropFilter` com `ImageFilter.compose` do desfoque e da matriz que está nos tokens.
- O item atual é indicado por fundo, peso da fonte e, em Menu e Perfil, ícone preenchido. Para o VoiceOver, "selecionado".
- O conteúdo passa por trás, com 116 de folga no fim da rolagem, ou 130 com fonte a partir de 150%.

| Texto da barra sobre o pior fundo | Item | Item atual |
|---|---|---|
| Branco, com conteúdo preto atrás | 7,8 | 6,4 |
| Preto, com conteúdo branco atrás | 7,5 | 4,8 |

O pior caso foi buscado em 5.832 cores de fundo e conferido nos pixels renderizados. Não reduza a opacidade da tinta: no tema preto a folga é pequena.

**Versão opaca:** com "Aumentar Contraste" no iOS (`MediaQuery.highContrast`), a barra perde desfoque e sombra, usa o fundo do tema e ganha borda de 1 na cor da tinta. Item atual em `#E6E6E6` (16,8) ou `#2B2B2B` (14,1). O Flutter não informa "Reduzir Transparência".

## Medidas e toque
- Margem lateral de 20. Toque mínimo de 44 x 44: "Link", "Logo" e "Editar" são estreitos, então a área de toque passa 8 para cada lado do texto.
- As telas foram desenhadas em 390 x 844. As distâncias da área segura estão nos tokens.
- Nas ferramentas, o conteúdo rola e a ação principal fica fixa embaixo.
- Na tela, o código tem margem de 2 módulos. O arquivo exportado precisa de 4, como pede o padrão do QR Code.

## Fonte ampliada
Testado em 100%, 130% e 200%, em telas de 390, 375 e 320 de largura. O iOS vai além de 200%; o app para em 200%, e os textos de 26 ou mais param em 150%.

| O que quebra no desenho original | A partir de | Como o app se adapta |
|---|---|---|
| "Endereço" encosta no valor, e o link é cortado | 120% | Rótulo acima do valor |
| Descrição do PNG é cortada, porque a altura é fixa | 120% | Toda altura é mínima, nunca fixa |
| "Calculadoras" passa da meia tela | 118% em 390, 112% em 375, sempre em 320 | Menu em uma coluna, ícone ao lado do nome |
| "Apagar tudo" se espreme ao lado do título | 130% | Desce para a linha de baixo |
| Ação principal em duas linhas é cortada | 150% | O botão cresce |
| Cores saem da tela ao lado da prévia | 150% | Cores abaixo da prévia |
| Abas e formatos se sobrepõem | 200% | Abas quebram linha; formatos e temas empilham, já em 150% |
| Ação principal cobre o fim do conteúdo | 200%, ou tela baixa | O conteúdo rola acima da ação |
| Rótulos da barra ficam justos em tela de 320 | 200% | Margem lateral da barra cai de 32 para 12, já em 150% |

Se um erro aparecer fora da vista, a tela rola até ele e o VoiceOver o anuncia. Valor longo em campo rola dentro dele. No histórico, o nome longo termina em reticências até 150% e depois quebra linha.

## Estados

| Estado | Regra | Tela |
|---|---|---|
| Vazio no formulário | Três cantos em cinza, orientação e ação desligada | `criar-vazio` |
| Erro no campo | Linha de 3 na cor de erro, ícone e como corrigir; dados mantidos | `criar-erro` |
| Cor inválida | A cor atual, os canais e a prévia não mudam. Vale para HEX e para R, G e B fora de 0 a 255, vazios ou com letra. O canal pode ficar vazio durante a digitação; o erro aparece quando a pessoa sai dele | `personalizar-invalido`, `personalizar-rgb-invalido` |
| Baixo contraste, abaixo de 4,5 | "Contraste de 2,9 para 1, pode não ser lido", com o valor calculado. "Usar esta aparência" continua ativo | `personalizar-contraste` |
| Código igual ou mais claro que o fundo | "O código precisa ser mais escuro que o fundo". "Usar esta aparência" continua ativo | Mesmo aviso de `personalizar-contraste` |
| Logo | "Trocar imagem" e "Remover"; sem logo, só "Escolher imagem" | `personalizar-logo` |
| Fotos negadas | Reserva: o seletor do iOS costuma não pedir permissão. Só aparece se o acesso for negado; o resto funciona | `personalizar-fotos-negadas` |
| Imagem que não abre | Diz o motivo e oferece "Escolher imagem". O logo anterior, se houver, é mantido | `personalizar-imagem-invalida` |
| Exportando | Aparece após 300 ms; ação desligada com progresso em blocos; voltar cancela | `exportar-andamento` |
| Falha ao exportar | Motivo e "Tentar de novo"; escolhas mantidas | `exportar-falha` |
| Histórico vazio e desligado | Frase curta e uma ação. Desligado com itens, aviso no topo da lista com "Ligar" | `historico-vazio`, `historico-desativado`, `historico-desligado-com-itens` |
| Apagar | Um item: arrastar para a esquerda, e ação "Apagar" no VoiceOver. Tudo: pede confirmação | `historico-apagar-item`, `historico-apagar-tudo` |
| Perfil vazio e edição | Tudo opcional; "Apagar meus dados" na edição | `perfil-vazio`, `perfil-editar` |
| Sem internet | Nada muda, nenhum aviso | |

Nos dois avisos de cor, a conferência antes de exportar avisa de novo, sem impedir.

### Histórico
Desligar o histórico só para de guardar códigos novos: os que já existem ficam até a pessoa tocar em "Apagar histórico". A tela `historico-desativado` vale quando não há nada guardado; havendo itens, a lista continua visível, com o aviso no topo.

A chave "Guardar neste aparelho" vem ligada. Desligada, fica só com o contorno e o cursor à esquerda; toque nela em `perfil` para ver.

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
| "URL inválida" | "O endereço tem um espaço. Tire o espaço depois de “open” para gerar o código." |
| "Seus dados estão 100% seguros" | "Fica só neste aparelho." |

## Diferenças em relação ao desenho aprovado
Em 390 x 844 e fonte normal, o resto é idêntico, pixel a pixel.
- O texto "Opcional" do campo vazio usa a cor secundária, em vez do cinza padrão do navegador.
- A área de toque de textos estreitos foi ampliada, sem mudança visível.
- A aba Logo ganhou "Remover".
- No Histórico, "Semana passada" virou "Últimos 7 dias".
- No Perfil, "Licenças de terceiros" e "Privacidade" ganharam seta, porque abrem telas.
- R, G e B deixaram de corrigir sozinhos um valor inválido: agora mostram erro, como o HEX.
