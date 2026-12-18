# TRAME Math 0.9.0 — Resumo das implementações
**Período: 17–18 de dezembro de 2026**

## Interface e produtividade
- Migração de GTK2 para Qt5, tema claro/escuro completo e ícones adaptados.
- Controles reorganizados, painel lateral opcional, modo F11, numeração de linhas e prévia com tema independente.
- Autocomplete, localização de erros, pastas recentes e favoritas, atalhos configuráveis e ampliação dos idiomas.

## Linguagem e documentos
- Novas diretivas: `@decimals`, `@symbology`, `@sub`, `@nosub` e `@check`.
- `@include` fora dos blocos de cálculo, incluindo Markdown e cálculos; `>> code` executa o código e o apresenta em fonte monoespaçada.
- Controle de numeração e início do índice, edição de imagens (nome, descrição, largura e alinhamento), correção da duplicação de matrizes.
- Importação/exportação Octave (.m), com conversões de unidades na exportação; CSV/TSV, separadores configuráveis e prévia de dados. Exportação PDF, DOCX e ODT.

## Compatibilidade com GNU Octave e engenharia
- LAPACK para solução de sistemas lineares, sem inversa explícita, com múltiplos vetores de carga e mínimos quadrados; `det`, `rank`, `rcond`, `chol`, `lu`, `qr`.
- `reshape`, `find`, concatenação, expansão de dimensões aritmética, `min`, `max`, redução por dimensão.
- `fzero`, `quadgk`, `interp1`, `diff`, `cumsum`, `trapz`, `cumtrapz`, `std`, `var`, `median`, `prctile`.
- `sparse`, `speye`, `spdiags`, `full`, `eigs` simétrico, para modelos pequenos em armazenamento denso.
- `switch/case` numérico, `assert`, `try/catch`; funções anônimas; verificação de demanda/resistência com `@check`.

## Validação reproduzível
- 47/47 comparações numéricas e dimensionais com GNU Octave 8.4.0 e 47 PDFs compilados.
- 80/80 comparações de reduções matriciais.
- 265 verificações de FEM, arrays e operações associadas.
- 73 documentos, 146 testes de renderização (com e sem substituição), sem falhas.
- Regressões Qt5, CSV/TSV, exportação Office e alinhamento de imagens aprovadas.

Consulte `native/docs/revisao-engenharia.md` e execute `make test-engineering test-octave-reductions test-engineering-doc`.

## Instalação Linux x86_64
Debian/Ubuntu/Linux Mint compatíveis:
```sh
sudo apt install ./tramemath_0.9.0-1_amd64.deb
```
Fedora e distribuições RPM compatíveis (Qt 5.15, glibc ≥ 2.34):
```sh
sudo dnf install ./tramemath-0.9.0-1.x86_64.rpm
```
O RPM contém o mesmo payload binário do DEB; integridade e conteúdo verificados, sem teste de instalação nativa em Fedora/openSUSE. O pacote não possui assinatura GPG. Verifique os hashes com `sha256sum -c SHA256SUMS-0.9.0`.

## Limites conhecidos
TRAME Math implementa um subconjunto do Octave. O armazenamento esparso real, diagnóstico automático de condicionamento/resíduo, unidades por grau de liberdade, temperatura independente, painel de variáveis, recuperação, rastreabilidade e recálculo seletivo são pendências. Testes não equivalem a certificação de cálculos de engenharia.

Código da aplicação: MIT. Componentes de terceiros mantêm suas próprias licenças.
