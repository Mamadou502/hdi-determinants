# Déterminants de l'Indice de Développement Humain : une analyse économétrique sur 177 pays

**Français** | [English](README.md)

Projet d'économétrie du modèle linéaire (R), 2e année Analyste Statisticien, ENSAE Pierre Ndiaye de Dakar, juillet 2026.
Auteur : **Ahamed MAMADOU ABDOUL-KARIM**. Encadrement : M. Bouye BA.

## Question

Quels facteurs socio-économiques et démographiques expliquent les écarts d'IDH entre pays, et avec quelle force ?

L'espérance de vie, la scolarisation et le revenu servent à **calculer** l'IDH : les utiliser comme variables explicatives serait tautologique. Ils sont donc volontairement exclus du modèle.

## Données

`code/BASE_IDH_2023.xlsx` : 177 pays, année 2023, sources World Development Indicators (Banque mondiale) et PNUD.

## Modèle retenu

Après sélection stepwise (AIC) à partir de 7 variables candidates :

$$\text{IDH}_i = \beta_0 + \beta_1\,\text{Elec}_i + \beta_2\,\text{TN}_i + \beta_3\,\text{TMI}_i + \beta_4 \ln(\text{VA}^{\text{agri}}_i) + \beta_5 \ln(\text{PIB}_i) + \varepsilon_i$$

avec $\text{Elec}$ l'accès à l'électricité (%), $\text{TN}$ le taux de natalité (‰), $\text{TMI}$ la mortalité infantile (‰), $\text{VA}^{\text{agri}}$ la valeur ajoutée agricole par travailleur et $\text{PIB}$ le PIB par habitant.

| Variable | Coefficient | Erreur-type robuste (HC1) | Signif. |
|---|---|---|---|
| Constante | 0,1358 | 0,0448 | ** |
| Accès à l'électricité | 0,0005 | 0,0002 | ** |
| Taux de natalité | −0,0016 | 0,0006 | * |
| Mortalité infantile | −0,0023 | 0,0004 | *** |
| ln(VA agricole / travailleur) | 0,0038 | 0,0011 | ** |
| ln(PIB / habitant) | 0,0623 | 0,0030 | *** |

$n = 177$, $R^2_{\text{ajusté}} = 0{,}957$.

## Validation du modèle

- **Multicolinéarité** : VIF, tous inférieurs à 6 dans le modèle final.
- **Spécification** : RESET de Ramsey, linktest, Harvey-Collier (aucun rejet).
- **Hétéroscédasticité** : Breusch-Pagan, White, Glejser (rejet), d'où les erreurs-types robustes HC1 :

$$\widehat{V}_{\text{HC1}}(\hat\beta) = \frac{n}{n-k}\,(X^\top X)^{-1}\Big(\sum_{i=1}^{n} \hat\varepsilon_i^{\,2}\, x_i x_i^\top\Big)(X^\top X)^{-1}$$

- **Normalité** : Shapiro-Wilk, Jarque-Bera, Kolmogorov-Smirnov, Anderson-Darling.
- **Stabilité** : CUSUM, puis **tests de Chow** selon le niveau de développement. Pour 2 groupes ($D_i = 1$ si IDH élevé ou très élevé), avec variables centrées $\tilde{x}_{ik}$ :

$$\text{IDH}_i = \alpha + \delta\, D_i + \sum_{k=1}^{5} \beta_k\, \tilde{x}_{ik} + \sum_{k=1}^{5} \gamma_k\, D_i\, \tilde{x}_{ik} + \varepsilon_i$$

- **Observations influentes** : levier, distance de Cook, résidus studentisés.

## Principaux résultats

- Le PIB par habitant est le déterminant le plus fort ; la mortalité infantile est le principal facteur négatif.
- Le test de Chow rejette la stabilité des coefficients ($F = 8{,}27$). Dans le modèle à interactions, seul $\delta$ est significatif ($+0{,}056$ point d'IDH) : l'écart entre groupes de pays est un **écart de niveau**, pas de pentes différentes.
- **Prédiction hors échantillon** : pour le Venezuela, absent de la base, l'IDH prédit est 0,719 contre 0,709 publié par le PNUD (écart de 0,010).

## Contenu du dépôt

```
code/traitement_IDH.R               analyse complète, sauvegarde du modèle final (.rds)
code/rapport_IDH.Rmd                rapport R Markdown reproductible (Word / HTML / PDF)
code/prediction_IDH.R               fonctions de prédiction et métriques RMSE, MAE, MAPE
code/prediction_hors_echantillon.R  prédictions pour 3 pays hors échantillon
code/BASE_IDH_2023.xlsx             données
rapport/                            rapport final (PDF)
```

## Reproduire

Ouvrir R dans le dossier `code/`, puis :

```r
install.packages(c("readxl","dplyr","tidyr","purrr","ggplot2","car","lmtest","nortest",
                   "tseries","strucchange","sandwich","broom","knitr","corrplot","flextable","officer"))
source("traitement_IDH.R")          # crée modele_IDH_final.rds
rmarkdown::render("rapport_IDH.Rmd")
```
