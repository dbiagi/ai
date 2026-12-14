---
name: dbiagi-ai-financial-radar
description: Use whenever the user lists Brazilian B3 tickers grouped by FIIs (fundos imobiliários, tickers ending in 11) and/or Ações (stocks, tickers ending in 3/4/5/6) and asks for current valuation metrics, P/VP, dividend yield, or which indicators matter to decide a monthly contribution (aporte mensal). Trigger on phrasings like "traz o P/VP desses FIIs e ações", "compara esses tickers pra eu decidir o aporte", "quais métricas olhar nesses papéis", or a raw list of tickers split into two groups — even if the user doesn't say "skill" or name this skill explicitly. Produces two research-backed markdown tables (one for FIIs, one for Ações) with metrics derived exclusively from official B3 sources, plus a short trade-off analysis.
---

# Radar financeiro B3 (FIIs + Ações) para decisão de aporte mensal

## O que essa skill faz

O usuário manda uma lista de tickers da B3 separados em dois grupos — FIIs (fundos imobiliários) e Ações — e espera duas tabelas com métricas atuais de valuation/qualidade, seguidas de uma leitura curta sobre trade-offs entre os ativos. O objetivo final do usuário é decidir onde fazer o aporte do mês, então a resposta deve ser prática e comparável, não um relatório genérico.

**Fonte única: B3 (b3.com.br e domínios oficiais da bolsa).** Todo número desta análise é ou publicado diretamente pela B3, ou derivado por você a partir de dados publicados pela B3, com a fórmula explícita. Não use Investidor10, Fundamentus, fiis.com.br, StatusInvest ou qualquer agregador — nem como conferência. Se um dado não existe na B3, ele não entra na tabela (veja "O que a B3 não publica").

## Como interpretar o input

O usuário pode mandar os tickers de formas variadas: duas listas rotuladas ("FIIs: ... / Ações: ..."), texto corrido, ou até sem rótulo nenhum.

Não classifique pelo sufixo do ticker — a terminação **11** tanto pode ser FII quanto Unit (TAEE11, SANB11) quanto ETF (BOVA11). Classifique pelo campo `SctyCtgyNm` do cadastro de instrumentos da B3 (ver Passo 1): `FUNDS` = FII, `SHARES` = ação, `UNIT` = unit (trate como ação), `ETF EQUITIES` / `BDR` = fora do escopo destas tabelas — avise o usuário em vez de forçar numa delas.

### tracking.md

O usuário pode criar um arquivo `tracking.md` no workspace com os tickers a analisar, para não precisar informar os códigos em todo prompt. **No início da análise verifique se `tracking.md` existe**; se existir, leia e siga com o que estiver nele. Se não existir, pergunte ao usuário quais tickers usar.

A tabela de FIIs tem uma coluna **CNPJ**, que funciona como cache: o FNET (fonte dos informes de FII) só aceita busca por CNPJ, e a B3 não expõe um mapeamento ticker→CNPJ. Na primeira análise de um FII o CNPJ vem em branco — descubra-o (ver Passo 3) e **grave de volta no `tracking.md`**. Nas rodadas seguintes, vá direto ao FNET.

```markdown
## Ações
| TICKER |
| ------ |
| COD1   |
| COD2   |

## FIIs
| TICKER | CNPJ           |
| ------ | -------------- |
| COD3   | 97521225000125 |
| COD4   |                |
```

## Coleta de dados na B3

### Passo 1 — Cadastro de instrumentos (todos os tickers)

Arquivo diário, CSV `;`-separado em latin-1, ~20 MB. Duas chamadas: pedir o token, depois baixar.

```bash
TOKEN=$(curl -s "https://arquivos.b3.com.br/api/download/requestname?fileName=InstrumentsConsolidatedFile&date=<AAAA-MM-DD>" | jq -r .token)
curl -sL "https://arquivos.b3.com.br/api/download/?token=$TOKEN" -o instr.csv
```

Use `<AAAA-MM-DD>` = último pregão. A primeira linha é `Status do Arquivo: Final`; o cabeçalho está na **segunda** linha. Campos que interessam:

| Campo | Uso |
|---|---|
| `TckrSymb` | ticker |
| `SctyCtgyNm` | classificação (FUNDS / SHARES / UNIT / ETF / BDR) |
| `ISIN` | chave de junção com proventos e informes |
| `CrpnNm` | razão social — ponte para achar o `codeCVM` da empresa |
| `MktCptlstn` | quantidade de papéis **daquela classe** (não o total da empresa) |
| `CorpGovnLvlNm` | nível de governança (Novo Mercado, N1, N2) |

O mesmo ticker aparece em várias linhas (sufixos `M`, `Q` de leilão/fracionário) — pegue a linha do ticker exato.

### Passo 2 — Preço e liquidez (todos os tickers)

Cotação atual, sem autenticação:

```
https://cotacao.b3.com.br/mds/api/v1/instrumentQuotation/<TICKER>
```

Retorna `curPrc` (último preço), `opngPric`, `minPric`, `maxPric`, `avrgPric`, `prcFlcn` (variação %) e `ttlQty` (quantidade negociada no dia).

Para **liquidez média**, use o arquivo diário de negociação consolidada, mesmo mecanismo de token do Passo 1, com `fileName=TradeInformationConsolidatedFile`. O campo `NtlFinVol` é o volume financeiro do dia em R$ por ticker. Baixe os pregões dos últimos ~2 meses e tire a média — ou, se o custo de download pesar, use uma janela menor (ex.: 20 pregões) e **diga na nota de rodapé qual janela foi usada**. Não invente a janela padrão de 2 meses se você só baixou 5 dias.

### Passo 3 — FIIs: informes no FNET

O FNET (`fnet.bmfbovespa.com.br`) é o sistema da B3 onde os FIIs entregam seus informes regulatórios. Busca de documentos:

```
https://fnet.bmfbovespa.com.br/fnet/publico/pesquisarGerenciadorDocumentosDados
  ?d=0&s=0&l=40&o[0][dataEntrega]=desc&tipoFundo=1&cnpjFundo=<CNPJ_SEM_PONTUACAO>
```

**Não** acrescente `situacao=A` — com esse parâmetro a chamada trava. O filtro `cnpjFundo` é o único que funciona: `palavraChave` quebra o JSON e o endpoint da página "FIIs listados" da B3 (`fundsProxy/fundsCall/GetListedFundsSIG`) está retornando zero registros para qualquer filtro, então não tente usá-lo.

Cada resultado traz `id`, `descricaoFundo`, `tipoDocumento`, `dataReferencia`, `dataEntrega`. Baixe um documento com:

```
https://fnet.bmfbovespa.com.br/fnet/publico/downloadDocumento?id=<ID>
```

Os documentos "Estruturado" voltam como XML parseável. Os três que importam:

**Informe Mensal Estruturado** (entregue até o dia 15 do mês seguinte) — pegue o mais recente:
- `ValorPatrCotas` → valor patrimonial por cota
- `PatrimonioLiquido`, `NumCotasEmitidas`
- `SegmentoAtuacao`, `Mandato`, `TipoGestao`
- `DividendYieldMes`, `RentPatrimonialMes`
- `Competencia` → a data-base do informe, que você **precisa** mostrar ao usuário

**Aviso aos Cotistas — Rendimentos e Amortizações** (mensal) — traz `CodNegociacao` (o ticker!), `ValorProvento` (R$/cota), `DataBase`, `DataPagamento`, `PeriodoReferencia`. Some os `ValorProvento` dos últimos 12 meses para o provento acumulado.

**Informe Trimestral Estruturado** — composição da carteira: `Imoveis`, `DireitosReaisImoveis`, `Terrenos`, `ImoveisRendaAcabados` vs. `CriCra`, `TitulosPrivados`, `OutrasCotasFI`. É daqui que sai a classificação tijolo/papel (ver abaixo).

**Descobrindo o CNPJ de um FII sem cache:** a busca do FNET exige CNPJ, mas os avisos de rendimento carregam `CodNegociacao`. Se o `tracking.md` não tiver o CNPJ, faça uma busca web pelo CNPJ do fundo (use a razão social do campo `CrpnNm` do Passo 1, que é confiável), confirme comparando o `CodigoISIN` do Informe Mensal com o `ISIN` do cadastro de instrumentos, e **grave o CNPJ no `tracking.md`**. Essa é a única etapa que sai do domínio da B3, e ela existe só para resolver um endereçamento — nenhum número da análise vem dela.

### Passo 4 — Ações: dados da empresa listada

Os endpoints de empresas listadas recebem os parâmetros como **JSON codificado em base64 no path**:

```bash
Q=$(echo -n '{"language":"pt-br","pageNumber":1,"pageSize":5,"company":"<RAZAO_SOCIAL>"}' | base64 -w0)
curl -s "https://sistemaswebb3-listados.b3.com.br/listedCompaniesProxy/CompanyCall/GetInitialCompanies/$Q"
```

Só o filtro `company` (trecho da razão social) funciona — `code` e `issuingCompany` são ignorados e devolvem a lista inteira em ordem alfabética. Por isso a ponte é: **ticker → `CrpnNm` (Passo 1) → `GetInitialCompanies` → `codeCVM`**. Essa cadeia é exata; `CrpnNm` bate com a razão social do cadastro da B3.

Com o `codeCVM` e o código da empresa em mãos:

```bash
# Ações em circulação por classe, capital social e histórico de proventos
Q=$(echo -n '{"issuingCompany":"<COD>","language":"pt-br"}' | base64 -w0)
curl -s ".../listedCompaniesProxy/CompanyCall/GetListedSupplementCompany/$Q"

# Balanço, DRE e fluxo de caixa resumidos
Q=$(echo -n '{"issuingCompany":"<COD>","language":"pt-br","codeCVM":"<CVM>"}' | base64 -w0)
curl -s ".../listedCompaniesProxy/CompanyCall/GetListedFinancial/$Q"
```

`GetListedSupplementCompany` devolve `numberCommonShares`, `numberPreferredShares`, `totalNumberShares`, `stockCapital` e a lista `cashDividends` com `rate` (R$ por ação), `isinCode`, `paymentDate`, `lastDatePrior`, `label` (DIVIDENDO / JRS CAP PROPRIO).

`GetListedFinancial` devolve `consolidated` e `unconsolidated`, cada um com Balanço Patrimonial (`Ativo Total`, `Patrimônio Líquido`, `Patrimônio Líquido Atribuído à Controladora`), DRE (`Lucro (Prejuízo) do Período Atribuído à Controladora`, `Receita...`) e DFC. Use sempre o **consolidado**. Dois cuidados:

- **Os valores estão em R$ mil** (o campo `titleInitial` diz isso). Multiplique por 1.000.
- O período é **acumulado do ano até a data** (`dateInicial`, ex.: `01/01/2026 a 30/06/2026`), comparado com o mesmo período do ano anterior. Não é LTM.

## Cálculos

Em todas as fórmulas, `preço` = `curPrc` do Passo 2.

**Ações**

| Métrica | Fórmula | Cuidados |
|---|---|---|
| P/VP | `preço × totalNumberShares ÷ PL Atribuído à Controladora` | Use `totalNumberShares` (todas as classes), **não** o `MktCptlstn` do cadastro, que é só a classe do ticker. Assume ON e PN valendo o mesmo — aproximação razoável, mencione se o spread ON/PN for grande. |
| ROE | `Lucro Atribuído à Controladora anualizado ÷ PL Atribuído à Controladora` | Anualize pelo período do DRE (semestre → ×2). É ROE anualizado, não LTM — rotule assim. |
| P/L | `preço × totalNumberShares ÷ Lucro anualizado` | Mesma ressalva: aproximação por anualização. Se o lucro do período for negativo ou distorcido por evento não recorrente, marque "n.m." (não significativo) em vez de publicar um múltiplo sem sentido. |
| Proventos 12m | soma dos `rate` em `cashDividends` com `paymentDate` nos últimos 365 dias | **Filtre por `isinCode`** igual ao ISIN do ticker analisado — empresas com ON e PN listam as duas classes na mesma lista, e somar tudo dobra o valor. |
| DY 12m | `Proventos 12m ÷ preço` | Some dividendos e JCP; diga que é JCP bruto, antes do IR de 15%, quando houver. |
| Liquidez média | média de `NtlFinVol` na janela escolhida | Informe a janela. |

**FIIs**

| Métrica | Fórmula | Cuidados |
|---|---|---|
| P/VP | `preço ÷ ValorPatrCotas` | `ValorPatrCotas` é do último Informe Mensal, com até ~45 dias de defasagem. **Sempre mostre a competência do informe.** |
| Proventos 12m | soma dos `ValorProvento` dos 12 últimos avisos de rendimento | |
| DY 12m | `Proventos 12m ÷ preço` | Prefira este ao `DividendYieldMes` do informe, que é calculado sobre o patrimônio, não sobre a cotação — os dois não são comparáveis. Se citar o `DividendYieldMes`, diga que a base é patrimonial. |
| Liquidez média | média de `NtlFinVol` na janela escolhida | |

## Tabela de FIIs

Colunas: **Ticker, Tipo, Segmento, Cotação, VP/cota, P/VP, Proventos 12m (R$/cota), DY 12m, Liquidez média (R$/dia), Competência do informe**.

Sobre "Tipo": classifique como **papel (CRI/recebíveis)** quando o Informe Trimestral mostrar carteira concentrada em `CriCra` / `TitulosPrivados` e nenhum imóvel, e como **tijolo** quando houver `Imoveis` / `DireitosReaisImoveis` com área e unidades. Fundos com as duas pontas relevantes são **híbridos** — diga isso em vez de escolher um lado.

Essa classificação vale mais do que o campo `SegmentoAtuacao` do Informe Mensal, que é autodeclarado pela gestora e frequentemente não bate com a carteira real (fundos de papel que se declaram "Logística", por exemplo). Mostre o `SegmentoAtuacao` na coluna "Segmento", mas derive o "Tipo" da carteira do trimestral e, quando os dois divergirem, comente na análise.

A liquidez média importa diretamente para a decisão de aporte: um FII com yield ótimo mas liquidez baixa é mais arriscado de entrar/sair de posição.

## Tabela de Ações

Colunas: **Ticker, Setor, Governança, Cotação, P/VP, ROE (anualizado), P/L (aprox.), Proventos 12m (R$/ação), DY 12m, Liquidez média (R$/dia), Data-base do balanço**.

"Setor" vem de `industryClassification` (endpoint `GetDetail`, mesmo padrão base64, com `{"codeCVM":"<CVM>","language":"pt-br"}`). "Governança" vem de `CorpGovnLvlNm` do cadastro de instrumentos.

Para bancos e seguradoras, o ROE alto costuma ser estrutural (alavancagem é matéria-prima do negócio, não risco operacional acrescido) — não leia como sinal de crescimento. Comente isso na análise quando houver banco na lista.

## O que a B3 não publica

A B3 divulga demonstrações financeiras **resumidas**: Ativo Total, Patrimônio Líquido, Lucro, Receita e fluxo de caixa por atividade. Ela não divulga dívida bruta, caixa, EBITDA nem depreciação. Por isso as seguintes métricas **não entram nas tabelas**:

- **EV/EBITDA** e **Dív. Líquida/Patrimônio** — não há linha de dívida, caixa nem EBITDA em `GetListedFinancial`.
- **Vacância de FIIs** — não existe campo de vacância nos informes estruturados. O número só aparece em texto livre no Relatório Gerencial (PDF), em formato que varia por gestora.
- **FFO Yield** — sem equivalente nos informes.
- **P/L e ROE "LTM" verdadeiros** — só dá para anualizar o acumulado do ano.

Se o usuário pedir alguma dessas, **diga que a B3 não publica o dado** e ofereça a alternativa: ou ele autoriza uma fonte secundária (Investidor10, Fundamentus) só para aquela métrica, ou você lê o Relatório Gerencial em PDF de um FII específico no FNET para extrair a vacância manualmente. Não estime, não deixe a coluna em branco sem explicação, e não volte a usar agregador por conta própria.

Se nenhum documento existir para algum ticker (fundo recém-listado que ainda não entregou informe, ticker errado, ativo deslistado), diga isso claramente em vez de inventar ou omitir a linha.

## Análise depois das tabelas

Depois das duas tabelas, escreva alguns parágrafos curtos (evite excesso de bullets — prosa direta funciona melhor aqui) comentando:

- Quais ativos se destacam (pra cima ou pra baixo) em cada métrica e por quê — ex.: ROE muito alto pode ser estrutural do setor e não sinal de crescimento.
- Trade-offs entre desconto/prêmio sobre valor patrimonial e o risco que isso pode estar precificando (ex.: FII com desconto grande pode não ser pechincha — o mercado pode estar precificando um problema que o VP contábil ainda não reconheceu).
- Liquidez como fator prático para quem faz aportes mensais recorrentes.
- Qualquer métrica que pareça "esticada" e mereça atenção antes do aporte (múltiplo caro, yield inflado por rendimento extraordinário pontual — dá para checar isso olhando se algum `ValorProvento` dos 12 meses destoa dos demais).
- **A defasagem dos dados**, explicitamente: o P/VP dos FIIs usa preço de hoje contra patrimônio de até 45 dias atrás, e o das ações usa preço de hoje contra balanço do último trimestre fechado. Isso não invalida a comparação, mas o usuário precisa saber.

Feche sempre com um lembrete curto de que isso é leitura de indicadores públicos, não recomendação de investimento — a decisão de alocação é do usuário.

## Formato de resposta

Arquivo markdown no workspace atual no formato `Análise-<DD-MM-AAAA>.md`. Exemplo: `Análise-01-10-2026.md`.

Além de salvar no arquivo, apresente o conteúdo na sessão para o usuário avaliar.

No final do arquivo, liste as fontes — para cada métrica, o endpoint ou documento B3 de origem, e para os documentos do FNET, o `id` e a `dataReferência`, de modo que qualquer número da tabela possa ser reconferido. Se você gravou algum CNPJ novo no `tracking.md`, mencione isso.
