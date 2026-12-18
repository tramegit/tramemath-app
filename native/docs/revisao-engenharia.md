# TRAME Math — revisão para aplicações de engenharia

## Implementação 0.9.0

- Solução LAPACK (LU com pivoteamento e SVD para mínimos quadrados ou sistemas deficientes de posto), múltiplos vetores de carga, sem inversa explícita. Condicionamento via rcond, posto via rank, fatorações chol, lu (duas saídas) e qr.
- Arrays: reshape, find, concatenação em blocos, expansão unitária aritmética, min/max por dimensão, norm fro, diff, cumsum, interp1 linear, trapz/cumtrapz para vetores, std, var, median, prctile.
- Métodos iterativos: fzero e quadgk com funções anônimas, limites de avaliações e erro em caso de não convergência; sem opções de tolerância ou saídas adicionais.
- sparse, speye, spdiags e eigs para modelos pequenos em armazenamento denso; eigs simétrico, inclusive generalizado, com lm/sm, ordem até 256. Não há economia de memória esparsa.
- Controle: switch/case numérico, assert(condição), try/catch sem objeto de erro.
- Importação CSV/TSV com prévia da conversão, cabeçalho opcional, separadores e decimal configuráveis. O arquivo .calc resultante declara a matriz adimensional data; atribua unidades explicitamente depois da importação. Exportação CSV/TSV de uma variável existente, valores em SI e ponto decimal.
- Verificação explícita: @check demanda ; resistência % referência. Grandezas reais escalares e compatíveis, demanda não negativa, resistência positiva. PASS/FAIL e utilização são calculados sem arredondamento prévio. O autor define o critério; não é verificação normativa automatizada.

### Reprodução dos testes

Na pasta native, com GNU Octave, FPC, LAPACK e Typst disponíveis, execute make test-engineering, make test-octave-reductions e make test-engineering-doc.

O arquivo tests/engineering-cases.txt contém os casos e o script tests/test-engineering.py calcula as referências no Octave instalado, compara valores e formas e compila cada documento para PDF. Resultado local: 47/47 expressões e PDFs, incluindo as 28 da revisão original; 80/80 reduções. A planilha examples/34-engineering-verification.calc demonstra deslocamentos, resíduo relativo e utilização.

### Pendências e limites

O TRAME Math é um subconjunto da linguagem Octave. Ainda não há armazenamento esparso real, avisos automáticos de condicionamento/resíduo durante cada solução, temperatura independente, unidades mistas por grau de liberdade, painel geral de variáveis, recuperação automática, rastreabilidade de dependências ou recálculo seletivo. O importador tabular não interpreta unidades por coluna. Para sistemas mal condicionados, avalie rcond e o resíduo explicitamente (e a sensibilidade física). Para fzero, confirme o resíduo da raiz e a continuidade da função. Não utilizar a atualização como certificação de cálculo de engenharia.

---

## Diagnóstico original — 0.8.0-5

## Decisão recomendada

Começar pela compatibilidade dos resultados com o GNU Octave e pelo diagnóstico de sistemas lineares. A próxima entrega pode combinar essas correções com leitura de tabelas e interpolação. Deixar a expansão para modelos grandes e análises dinâmicas para uma etapa com testes de desempenho e referências numéricas próprias.

A revisão cobriu o avaliador de expressões, as unidades, os solucionadores, a execução de blocos, a biblioteca de funções, a interface e a geração de relatórios. Os testes abaixo são dirigidos a casos de engenharia. Não constituem validação normativa ou certificação de resultados.

## Divergência corrigida nesta revisão

```octave
A = [1 2; 3 4]
totalValue = sum(A)
avgValue = mean(A)
```

| Expressão | TRAME Math anterior | TRAME Math 0.8.0-5 e Octave 8.4.0 |
|---|---|---|
| `sum(A)` | 10 | [4 6] |
| `mean(A)` | 2,5 | [2 3] |

A versão anterior agregava todos os elementos. Como a exportação para .m mantém as chamadas originais, o resultado podia mudar ao executar o arquivo no Octave. Agora cada coluna pode representar um caso de carga distinto sem misturar as reações de casos diferentes.

**Migração de planilhas.** Para somar ou tirar a média de todos os elementos, use `sum(A(:))` e `mean(A(:))`. Para operar por linha, use `sum(A,2)` e `mean(A,2)`. As funções `any` e `all` também seguem a primeira dimensão não unitária. Para uma condição global, use `any(mask(:))` ou `all(mask(:))`.

**Verificação.** O alvo `make test-octave-reductions` compara 80 resultados diretamente com o Octave instalado, incluindo valores e formatos de saída. As dimensões 1, 2 e 3 e a escolha automática foram testadas em cinco entradas para cada função. A suíte Pascal cobre também unidades e complexos. A média de um vetor vazio ainda gera erro no TRAME Math, que rejeita resultados não finitos. O Octave retorna NaN. Para condições envolvendo grandezas físicas, use uma comparação explícita com uma grandeza compatível antes de aplicar `any` ou `all`.

## Prioridades do núcleo Octave

| Ordem | Recurso | Aplicação e critério de aceitação |
|---|---|---|
| 1 | Divisão à esquerda, `rcond`, `rank`, `chol`, `lu`, `qr` | Resolver deslocamentos sem formar a inversa. Para uma matriz simétrica definida positiva, usar Cholesky. Para o caso geral, LU com pivoteamento. Para mínimos quadrados, QR. Informar singularidade, condicionamento e resíduo relativo. Reutilizar a fatoração para vários carregamentos. |
| 2 | `reshape`, `find`, concatenação de blocos e expansão de dimensões unitárias | Montar graus de liberdade, selecionar barras críticas, combinar vetores de ações. Preservar indexação por coluna. Comparar formas, valores e unidades com o Octave. |
| 3 | `interp1`, `diff`, `cumsum`, `trapz`, `cumtrapz` | Usar curvas tensão × deformação, perfis de sondagem e histórico de ações. Começar por interpolação linear, com tratamento explícito de pontos repetidos e extrapolação. Integrar uma carga em kN/m sobre uma malha irregular em m e verificar o resultado em kN. |
| 4 | `fzero`, `quadgk`, tolerâncias e diagnóstico de convergência | Determinar linha neutra e integrar tensões. A biblioteca já oferece bisseção e Simpson. Acrescentar intervalos, limites de avaliações e retorno de convergência. Não exibir a última aproximação como solução convergida. |
| 5 | `sparse`, `spdiags`, `speye`, `eigs` | Montar matrizes de rigidez e massa por índices, somando contribuições repetidas. Validar primeiro contra modelos densos pequenos. Comparar os primeiros modos por resíduos e ortogonalidade em relação à massa. |
| 6 | `std`, `var`, `median`, `prctile`, `switch/case`, `assert` e `try/catch` | Tratar séries experimentais, selecionar materiais e escrever funções com validação explícita. Documentar normalização amostral, valores ausentes e propagação de erros. |

### Limites encontrados no código

- `src/calcarrays.inc` implementa a divisão matricial por inversão explícita e multiplicação. A inversão exige matriz quadrada de ordem até 100 e verifica pivô exatamente nulo. Uma matriz quase singular pode produzir deslocamentos muito sensíveis sem aviso. Para cada solução, apresentar o resíduo normalizado e uma estimativa de condicionamento. Um resíduo pequeno isoladamente não garante precisão.
- `src/calccore.pas` limita os arrays a 262.144 elementos e as expressões a 4.096 caracteres. Aumentar esses limites sem alterar o armazenamento pode tornar a prévia lenta. Medir tempo e memória da montagem e da solução separadamente.
- `src/symmetriceigen.pas` e `src/calcarrayfunctions.inc` já oferecem problemas simétricos, inclusive generalizados, até ordem 256. Antes de implementar novos métodos, documentar as hipóteses sobre a matriz de massa e informar graus de liberdade sem massa.
- `src/calcunits.pas` representa massa, comprimento e tempo. Incluir temperatura como dimensão independente e distinguir temperatura absoluta de variação térmica. Para elementos de pórtico com deslocamentos e rotações, estudar unidades por grau de liberdade ou normalização explícita antes da montagem. Uma única unidade para toda a matriz de rigidez pode ser inadequada.
- `src/calcprogram.pas` já implementa funções, condicionais, laços e limites de execução. Preservar o cancelamento durante a prévia ao integrar métodos iterativos.

## Recursos do programa

| Prioridade | Entrega | Exemplo verificável |
|---|---|---|
| Alta | Importação e exportação CSV/TSV com prévia, separador decimal, cabeçalhos, unidades e indicação da linha inválida | Ler reações de apoio de uma planilha brasileira, com ponto e vírgula e vírgula decimal, sem alterar os valores. |
| Alta | Verificações de projeto com expressão, demanda, resistência, índice de utilização, unidade e referência informada pelo autor | Mostrar a combinação governante, localizar a linha e distinguir aprovado, reprovado e cálculo inválido. Comparar com precisão integral, mesmo se o arredondamento exibir 1,00. |
| Alta | Painel de variáveis e diagnóstico por arquivo | Localizar a definição, mostrar dimensão, unidade e tamanho da matriz. Em erros de inclusão, abrir o arquivo e a linha corretos. |
| Alta | Recuperação de trabalho e rastreabilidade | Guardar uma cópia de recuperação separada. Registrar versão do programa e identificação dos arquivos incluídos, tabelas e funções usados no relatório. |
| Média | Tabelas ligadas a matrizes, envoltórias e gráficos com extremos anotados | Gerar tabela de esforços por barra com caso governante e destacar máximos no diagrama. Preservar sinais e empates. |
| Média | Recálculo seletivo | Medir a prévia em um documento com vários gráficos. Invalidar dependências de variáveis e inclusões. Recalcular integralmente quando houver efeitos que impeçam reutilização segura. |

## Comparação reproduzível

As 28 expressões abaixo foram escolhidas para sondar limites conhecidos e possíveis lacunas. Todas executaram no GNU Octave 8.4.0. No TRAME Math, cada expressão foi atribuída a `res` em um bloco isolado e processada por `calccli`. Aceitação significa que o programa gerou Typst sem erro. Não mede equivalência numérica nem percentual de cobertura da linguagem. Os testes de `fzero` e `quadgk` incluem a função anônima diretamente no argumento, portanto o erro pode ocorrer antes da resolução do nome da função.

| Expressão | TRAME Math |
|---|---|
| `[3 1;1 2]\[5;5]` | Aceita |
| `[1 0;1 1;1 2]\[1;2;4]` | Rejeitada |
| `eye(101)\ones(101,1)` | Rejeitada |
| `eig([3 1;1 2],eye(2))` | Aceita |
| `det([3 1;1 2])` | Rejeitada |
| `rank([1 2;2 4])` | Rejeitada |
| `rcond([1 1;1 1.00000000001])` | Rejeitada |
| `chol([3 1;1 2])` | Rejeitada |
| `sparse([1 2],[1 2],[2 4])` | Rejeitada |
| `reshape(1:6,2,3)` | Rejeitada |
| `find([0 1 1])` | Rejeitada |
| `[1 2;3 4]+[1 2]` | Rejeitada |
| `[eye(2) eye(2)]` | Rejeitada |
| `sum([1 2;3 4],2)` | Aceita |
| `max(abs([-3 2;1 -5]),[],2)` | Aceita |
| `interp1([0 1 3],[2 4 5],2)` | Rejeitada |
| `trapz([0 1 3],[2 4 5])` | Rejeitada |
| `diff([1 5 7])` | Rejeitada |
| `cumsum([1 3 4])` | Rejeitada |
| `fzero(@(x) x^2-2,[1 2])` | Rejeitada |
| `quadgk(@(x) x.^2,0,1)` | Rejeitada |
| `std([1 2 3])` | Rejeitada |
| `sin(pi/2)` | Aceita |
| `polyfit([1 2 3],[1 4 9],2)` | Aceita |
| `norm([3 4])` | Aceita |
| `norm([1 0;0 1])` | Aceita |
| `norm([1 0;0 1],'fro')` | Rejeitada |
| `ones(2,1).*[1 2]` | Rejeitada |
