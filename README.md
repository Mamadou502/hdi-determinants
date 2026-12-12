# Déterminants de l'Indice de Développement Humain : une analyse économétrique sur 177 pays

Projet d'économétrie du modèle linéaire (R), 2e année Analyste Statisticien, ENSAE Pierre Ndiaye de Dakar, juillet 2026.
Auteur : **Ahamed MAMADOU ABDOUL-KARIM**. Encadrement : M. Bouye BA.

## Question

Quels facteurs socio-économiques et démographiques expliquent les écarts d'IDH entre pays, et avec quelle force ?

L'espérance de vie, la scolarisation et le revenu servent à **calculer** l'IDH : les utiliser comme variables explicatives serait tautologique. Ils sont donc volontairement exclus du modèle.

## Données

`code/BASE_IDH_2023.xlsx` : 177 pays, année 2023, sources World Development Indicators (Banque mondiale) et PNUD.
Variables candidates : accès à l'électricité, fécondité, natalité, mortalité infantile, population rurale, valeur ajoutée agricole par travailleur (log), PIB par habitant (log).

## Démarche

1. Statistiques descriptives et matrice de corrélation.
2. Modèle complet par MCO, diagnostic de multicolinéarité (VIF), sélection **stepwise (AIC)**.
3. Validation du modèle retenu :
   - spécification : RESET de Ramsey, linktest, Harvey-Collier ;
   - hétéroscédasticité : Breusch-Pagan, White, Glejser, puis **erreurs-types robustes HC1** ;
   - normalité : Shapiro-Wilk, Jarque-Bera, Kolmogorov-Smirnov, Anderson-Darling ;
   - stabilité : CUSUM et **tests de Chow** selon le niveau de développement (4 groupes, puis 2 groupes avec interactions sur variables centrées) ;
   - observations influentes : levier, distance de Cook, résidus studentisés.
4. **Prédiction hors échantillon** sur trois pays absents de la base (Venezuela, Somalie, Corée du Nord).

## Principaux résultats

- Modèle final à 5 variables, toutes significatives avec le signe attendu : **R² ajusté = 0,957**.
- Le PIB par habitant est le déterminant le plus fort ; la mortalité infantile est le principal facteur négatif.
- Le test de Chow rejette la stabilité des coefficients (F = 8,27) ; le modèle avec interactions montre que l'écart vient surtout d'une **différence de niveau** entre groupes de pays (+0,056 point d'IDH), pas de pentes différentes.
- Venezuela : IDH prédit 0,719 contre 0,709 publié par le PNUD (écart de 0,010) sans que le pays ait servi à l'estimation.

## Contenu du dépôt

```
code/traitement_IDH.R               analyse complète, sauvegarde du modèle final (.rds)
code/rapport_IDH.Rmd                rapport R Markdown reproductible (Word / HTML / PDF)
code/prediction_IDH.R               fonctions de prédiction (un pays ou un fichier) et métriques RMSE, MAE, MAPE
code/prediction_hors_echantillon.R  prédictions pour les 3 pays hors échantillon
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
