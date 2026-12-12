# Determinants of the Human Development Index: an econometric analysis of 177 countries

[Français](README.fr.md) | **English**

Linear econometrics project (R), 2nd year of the Statistical Analyst programme, ENSAE Pierre Ndiaye, Dakar, July 2026.
Author: **Ahamed MAMADOU ABDOUL-KARIM**. Supervisor: Mr Bouye BA.

## Question

Which socio-economic and demographic factors explain differences in HDI between countries, and how strongly?

Life expectancy, schooling and income are used to **compute** the HDI: using them as explanatory variables would be circular. They are therefore deliberately left out of the model.

## Data

`code/BASE_IDH_2023.xlsx`: 177 countries, year 2023, from the World Development Indicators (World Bank) and UNDP.

## Final model

After stepwise selection (AIC) from 7 candidate variables:

$$\text{HDI}_i = \beta_0 + \beta_1\,\text{Elec}_i + \beta_2\,\text{BR}_i + \beta_3\,\text{IMR}_i + \beta_4 \ln(\text{VA}^{\text{agri}}_i) + \beta_5 \ln(\text{GDP}_i) + \varepsilon_i$$

where $\text{Elec}$ is access to electricity (%), $\text{BR}$ the birth rate (‰), $\text{IMR}$ infant mortality (‰), $\text{VA}^{\text{agri}}$ agricultural value added per worker and $\text{GDP}$ GDP per capita.

| Variable | Coefficient | Robust std. error (HC1) | Signif. |
|---|---|---|---|
| Intercept | 0.1358 | 0.0448 | ** |
| Access to electricity | 0.0005 | 0.0002 | ** |
| Birth rate | −0.0016 | 0.0006 | * |
| Infant mortality | −0.0023 | 0.0004 | *** |
| ln(agricultural VA / worker) | 0.0038 | 0.0011 | ** |
| ln(GDP / capita) | 0.0623 | 0.0030 | *** |

$n = 177$, adjusted $R^2 = 0.957$.

## Model validation

- **Multicollinearity**: VIF, all below 6 in the final model.
- **Specification**: Ramsey RESET, linktest, Harvey-Collier (no rejection).
- **Heteroskedasticity**: Breusch-Pagan, White, Glejser (rejected), hence HC1 robust standard errors:

$$\widehat{V}_{\text{HC1}}(\hat\beta) = \frac{n}{n-k}\,(X^\top X)^{-1}\Big(\sum_{i=1}^{n} \hat\varepsilon_i^{\,2}\, x_i x_i^\top\Big)(X^\top X)^{-1}$$

- **Normality**: Shapiro-Wilk, Jarque-Bera, Kolmogorov-Smirnov, Anderson-Darling.
- **Stability**: CUSUM, then **Chow tests** by development level. For 2 groups ($D_i = 1$ for high or very high HDI), with centred variables $\tilde{x}_{ik}$:

$$\text{HDI}_i = \alpha + \delta\, D_i + \sum_{k=1}^{5} \beta_k\, \tilde{x}_{ik} + \sum_{k=1}^{5} \gamma_k\, D_i\, \tilde{x}_{ik} + \varepsilon_i$$

- **Influential observations**: leverage, Cook's distance, studentised residuals.

## Main results

- GDP per capita is the strongest determinant; infant mortality is the main negative factor.
- The Chow test rejects coefficient stability ($F = 8.27$). In the interaction model, only $\delta$ is significant ($+0.056$ HDI points): the gap between country groups is a **difference in level**, not in slopes.
- **Out-of-sample prediction**: for Venezuela, which is not in the data, the predicted HDI is 0.719 against 0.709 published by UNDP (a gap of 0.010).

## Repository contents

```
code/traitement_IDH.R               full analysis, saves the final model (.rds)
code/rapport_IDH.Rmd                reproducible R Markdown report (Word / HTML / PDF)
code/prediction_IDH.R               prediction functions and RMSE, MAE, MAPE metrics
code/prediction_hors_echantillon.R  predictions for 3 out-of-sample countries
code/BASE_IDH_2023.xlsx             data
rapport/                            final report (PDF, in French)
```

## Reproduce

Open R in the `code/` folder, then:

```r
install.packages(c("readxl","dplyr","tidyr","purrr","ggplot2","car","lmtest","nortest",
                   "tseries","strucchange","sandwich","broom","knitr","corrplot","flextable","officer"))
source("traitement_IDH.R")          # creates modele_IDH_final.rds
rmarkdown::render("rapport_IDH.Rmd")
```
