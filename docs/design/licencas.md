# Licenças de design

| Item | Origem | Licença | Uso comercial |
|---|---|---|---|
| Fontes Barlow e Barlow Condensed | Jeremy Tribby e autores do projeto Barlow | SIL Open Font License 1.1 | Sim |
| Símbolo e ícones | Criados para o Open Tool | Apache 2.0, a do repositório | Sim |

Não há foto, ilustração nem ícone de terceiros.

## Barlow e Barlow Condensed
Licença conferida em 29/12/2026 nos arquivos `OFL.txt` do Google Fonts, no commit `d50d12f162efc7bde4ce60f64b03949c56c9f317`: [Barlow](https://github.com/google/fonts/blob/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlow/OFL.txt) e [Barlow Condensed](https://github.com/google/fonts/blob/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlowcondensed/OFL.txt). O texto é igual nos dois: "Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow)". Não há nome reservado. O [repositório de origem](https://github.com/jpt/barlow) traz a mesma licença.

O que a licença exige no app:
- incluir o texto da licença e o aviso de direitos autorais junto com a fonte;
- não vender a fonte sozinha.

### Como foi embutida no app
O app não acessa a rede, então as fontes vão dentro dele, em `app/assets/fonts/`, sem o pacote `google_fonts`. São três arquivos, sem itálico, mais a licença:

| Arquivo | Uso | Bytes | `git hash-object` |
|---|---|---|---|
| [`Barlow-Regular.ttf`](https://github.com/google/fonts/tree/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlow) | 400 | 104.068 | `bb3faec4e243e812b288fbfb9235b12ea781eee4` |
| `Barlow-SemiBold.ttf`, na mesma pasta | 600 | 108.348 | `7c974a4aa67c689a4b2a844b48f624cb4eeaa6bd` |
| [`BarlowCondensed-Bold.ttf`](https://github.com/google/fonts/tree/d50d12f162efc7bde4ce60f64b03949c56c9f317/ofl/barlowcondensed) | 700 | 109.912 | `9e480f467d703009e3abfce290b2ec2b7d24e188` |
| `OFL.txt` | licença | 4.377 | `2f22ba6ca4dbc12145ae40b14c3368f387cba0e2` |

Os três arquivos e a licença foram baixados em 29/12/2026 e conferidos com `git hash-object`. As duas famílias estão no `pubspec.yaml`, com o peso de cada arquivo (são fontes estáticas), e o `OFL.txt` é registrado com `LicenseRegistry.addLicense`, para aparecer em "Licenças de terceiros".

## Protótipos
Os protótipos em `telas/` carregam a Barlow do Google Fonts. Sem internet, eles abrem com a fonte do sistema.
