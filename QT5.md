# TRAME Math Qt5

Execute `native/bin/tramemath` ou recompile com `make gui`. Mantenha a biblioteca libQt5Pas junto ao executável. O pacote Qt5 é o de revisão 0.9.0-1.

O projeto usa Qt5 Fusion e grava preferências em ~/.config/tramemath-qt5/state.ini. A lua ativa o tema escuro e o sol restaura o claro. A opção **Dark page** inverte as cores apenas na prévia, inclusive em imagens e gráficos.

A biblioteca local foi compilada com Qt 5.15.13 e as fontes do Lazarus 4.8, com declarações locais das funções de QX11Info e link direto à biblioteca X11Extras instalada no Mint x86_64. O alvo `make gui` compila a biblioteca local quando ela está ausente. Para gerá-la novamente, execute `make -B -j4 -C native bin/libQt5Pas.so`. O projeto Lazarus usa a biblioteca em `native/bin`.

Execute `make test-qt5` na raiz para verificar a troca de temas e a rolagem entre as dez páginas da galeria em uma sessão gráfica virtual.

## Área de trabalho

- **Folders** permite abrir uma pasta e consultar as dez pastas mais recentes e as favoritas. A estrela adiciona a pasta atual aos favoritos.
- **Side panel** alterna a exibição dos arquivos e das funções. **Line numbers** controla a numeração do editor.
- **F11** divide a tela em partes iguais entre o editor e a prévia. Use F11 ou Esc para voltar. Ctrl+Enter recalcula o documento.
- Quando o cálculo informa a linha do erro, ela fica destacada. Clique na mensagem de erro para ir até ela. A marca é removida na edição seguinte.
- Em **Options → Page → Summary**, desmarque **Number** para exibir títulos e sumário sem numeração. Com **Number** marcado, **Start at** define o número da primeira seção. Por exemplo, `summary-start: 4` no cabeçalho gera 4, 4.1, 5. A primeira página mantém sua numeração original.
- Ative **Autocomplete** no editor. Digite um prefixo como `@su`, `endf` ou `MP`, escolha uma sugestão com ↑ ou ↓ e pressione Tab. Esc fecha a lista.

## Diretivas de documento

Use as diretivas fora dos blocos de cálculo. O arquivo incluído deve estar na mesma pasta e pode conter Markdown, cálculos e outras inclusões. O programa continua lendo a antiga sintaxe de linha única para compatibilidade.

```text
@symbology
@include "dados.calc"
@decimals 4
>>
Momento = q*L^2/8 % kN*m % Momento máximo
<<
@decimals
```

A lista de símbolos reúne as variáveis definidas e suas descrições. A precisão aceita de 0 a 12 casas e afeta apenas a apresentação. Sem argumento, volta ao padrão do documento.

O bloco `>> code` até `<<` executa as instruções e exibe o código original em fonte monoespaçada sobre cinza claro. Para exibir sem executar, use `>> source`. Esse é o padrão da importação de `.m`. Marque **Import as calculation** para avaliar a sintaxe compatível. Ao exportar para Octave, o programa expande as inclusões e registra as escalas SI em comentários. Funções externas e comandos gráficos específicos podem exigir adaptação.

Em **Paste Image** e **Image**, escolha nome, descrição, largura de 10 a 500% e posição. Exemplo `![Imagem da peça](lig2.png){width=85%; align='center'}`. Ao renomear, o arquivo muda imediatamente no disco. Salve o documento para registrar as referências atualizadas.

### Options → System

O idioma e os atalhos são preferências locais. A opção inicial mantém a interface em inglês e usa o idioma do documento para os rótulos gerados. Escolher um dos 16 idiomas do TRAME-27 aplica o idioma à interface e aos rótulos da capa e do sumário, preservando o texto do arquivo.

Para mudar um atalho, selecione o campo e pressione a combinação. Delete libera um atalho. Use Restore shortcuts para restaurar os padrões e Apply para confirmar.

| Comando | Atalho |
|---|---|
| Side panel | Ctrl+B |
| Line numbers | Ctrl+Shift+L |
| Paste Image | Ctrl+Shift+V |
| Image | Ctrl+Shift+I |
| Table | Ctrl+Shift+T |
| Plot Editor | Ctrl+Shift+P |
| Render | Ctrl+Enter |
| Dark page | Ctrl+Shift+D |
| Options | Ctrl+, |
| Folders | Ctrl+O |
| New .calc | Ctrl+N |
| Save | Ctrl+S |
| Save as | Ctrl+Shift+S |
| Export | Ctrl+E |
| Full Screen | F11 |
| Help | F1 |
| Insert calculation | Ctrl+M |
| Dark mode | Ctrl+Shift+M |

### Substituição por trecho

O checkbox Substitution define o estado inicial. Em uma linha própria fora de `>>` e `<<`, use `@sub` para mostrar a substituição numérica e `@nosub` para ocultá-la. A escolha vale a partir dessa linha até outra diretiva, inclusive em arquivos incluídos. A configuração da interface permanece intacta.

```text
@nosub
>>
K = [2 -1; -1 2] % kN/m % Matriz de rigidez
F = [3; 0] % kN % Forças
u = K \ F % m % Deslocamentos
<<
@sub
>> desloc = u(1) <<
>> dobro = 2*desloc <<
```
