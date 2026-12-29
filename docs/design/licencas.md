# Licenças de design

| Item | Origem | Licença | Uso comercial |
|---|---|---|---|
| Fonte Schibsted Grotesk | Bakken & Bæck e Henrik Kongsvoll, para a Schibsted | SIL Open Font License 1.1 | Sim |
| Fontes Barlow e Barlow Condensed | Jeremy Tribby e autores do projeto Barlow | SIL Open Font License 1.1 | Sim |
| Símbolo, logo e ícones | Criados para o Open Tool | Apache 2.0, a do repositório | Sim |

Não há foto, ilustração nem ícone de terceiros.

A Barlow substitui a Schibsted Grotesk na direção Placa de balcão. A Schibsted continua registrada enquanto o app a usa e enquanto o logo atual tiver o nome desenhado com ela.

## Barlow e Barlow Condensed
Licença conferida em 29/12/2026 nos arquivos `OFL.txt` do Google Fonts, no commit `d50d12f162efc7bde4ce60f64b03949c56c9f317`: [Barlow](https://github.com/google/fonts/blob/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlow/OFL.txt) e [Barlow Condensed](https://github.com/google/fonts/blob/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlowcondensed/OFL.txt). O texto é igual nos dois: "Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow)". Não há nome reservado. O [repositório de origem](https://github.com/jpt/barlow) traz a mesma licença.

As obrigações são as mesmas da Schibsted, abaixo.

### Como levar ao app
Nenhum arquivo de fonte foi baixado nesta etapa. São três, sem itálico:

| Arquivo | Uso | Bytes | `git hash-object` |
|---|---|---|---|
| [`Barlow-Regular.ttf`](https://github.com/google/fonts/tree/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlow) | 400 | 104.068 | `bb3faec4e243e812b288fbfb9235b12ea781eee4` |
| `Barlow-SemiBold.ttf`, na mesma pasta | 600 | 108.348 | `7c974a4aa67c689a4b2a844b48f624cb4eeaa6bd` |
| [`BarlowCondensed-Bold.ttf`](https://github.com/google/fonts/tree/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlowcondensed) | 700 | 109.912 | `9e480f467d703009e3abfce290b2ec2b7d24e188` |
| `OFL.txt` | licença | 4.377 | `2f22ba6ca4dbc12145ae40b14c3368f387cba0e2` |

1. Baixe só dessas pastas e confira o `git hash-object` de cada arquivo.
2. Declare duas famílias no `pubspec.yaml`, com o peso de cada arquivo. São fontes estáticas: não use `FontVariation`.
3. Registre o `OFL.txt` das duas com `LicenseRegistry.addLicense`.
4. Não use o pacote `google_fonts`: ele acessa a rede.

## Schibsted Grotesk
Licença conferida em 28/12/2026 no arquivo [`OFL.txt`](https://github.com/google/fonts/blob/df02f2927dd762dff37ea2228ef0fa9d32768c8d/ofl/schibstedgrotesk/OFL.txt) do Google Fonts: "Copyright 2023 The Schibsted-Grotesk Project Authors". Não há nome reservado.

O que a licença exige no app:
- incluir o texto da licença e o aviso de direitos autorais junto com a fonte;
- não vender a fonte sozinha.

O nome no logo foi convertido em curvas a partir da fonte, o que a licença permite.

### Como foi embutida no app
O app não acessa a rede, então a fonte vai dentro dele, sem o pacote `google_fonts`:

1. Baixe da [pasta oficial](https://github.com/google/fonts/tree/df02f2927dd762dff37ea2228ef0fa9d32768c8d/ofl/schibstedgrotesk) `SchibstedGrotesk[wght].ttf` (176.068 bytes, variável, peso de 400 a 900) e `OFL.txt`. O itálico não é usado.
2. Confira com `git hash-object`: a fonte deve dar `78ad61cf65a390c517248f46d325a1e9b88d367d`, e a licença, `ba41e1147195c699cf6c9b91cf07d8a0e4f44cdb`.
3. Declare a família no `pubspec.yaml` e confira na tela se 400, 500, 700 e 800 saem diferentes. Se não saírem, use `FontVariation('wght', valor)`.
4. Registre o `OFL.txt` com `LicenseRegistry.addLicense`, para aparecer em "Licenças de terceiros".

## Protótipos
Os protótipos em `telas/` carregam a Barlow do Google Fonts. Sem internet, eles abrem com a fonte do sistema.
