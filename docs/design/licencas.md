# Licenças de design

| Item | Origem | Licença | Uso comercial |
|---|---|---|---|
| Fonte Schibsted Grotesk | Bakken & Bæck e Henrik Kongsvoll, para a Schibsted | SIL Open Font License 1.1 | Sim |
| Símbolo, logo e ícones | Criados para o Open Tool | Apache 2.0, a do repositório | Sim |

Não há foto, ilustração nem ícone de terceiros.

## Schibsted Grotesk
Licença conferida em 28/12/2026 no arquivo [`OFL.txt`](https://github.com/google/fonts/blob/df02f2927dd762dff37ea2228ef0fa9d32768c8d/ofl/schibstedgrotesk/OFL.txt) do Google Fonts: "Copyright 2023 The Schibsted-Grotesk Project Authors". Não há nome reservado.

O que a licença exige no app:
- incluir o texto da licença e o aviso de direitos autorais junto com a fonte;
- não vender a fonte sozinha.

O nome no logo foi convertido em curvas a partir da fonte, o que a licença permite.

## Como embutir no app
O app não acessa a rede, então a fonte precisa ir dentro dele. Não use o pacote `google_fonts`. Os arquivos ficam para a T-04:

1. Baixe da [pasta oficial](https://github.com/google/fonts/tree/df02f2927dd762dff37ea2228ef0fa9d32768c8d/ofl/schibstedgrotesk) `SchibstedGrotesk[wght].ttf` (176.068 bytes, variável, peso de 400 a 900) e `OFL.txt`. O itálico não é usado.
2. Confira com `git hash-object`: a fonte deve dar `78ad61cf65a390c517248f46d325a1e9b88d367d`, e a licença, `ba41e1147195c699cf6c9b91cf07d8a0e4f44cdb`.
3. Declare a família no `pubspec.yaml` e confira na tela se 400, 500, 700 e 800 saem diferentes. Se não saírem, use `FontVariation('wght', valor)`.
4. Registre o `OFL.txt` com `LicenseRegistry.addLicense`, para aparecer em "Licenças de terceiros".

Os protótipos em `telas/` carregam a fonte do Google Fonts. Sem internet, eles abrem com a fonte do sistema.
