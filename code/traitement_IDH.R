##########################################################################################
#          ANALYSE ECONOMETRIQUE D'UN MODELE LINEAIRE MULTIPLE SOUS R
#          Projet   : Determinants de l'IDH
#          Cours    : Econometrie du Modele Lineaire - AS2 - ENSAE Dakar
##########################################################################################

rm(list = ls())

# Packages necessaires
library(readxl)      # import Excel
library(dplyr)       # manipulation de donnees
library(car)         # VIF
library(lmtest)      # Breusch-Pagan, White, RESET
library(nortest)      # tests de normalite
library(tseries)      # Jarque-Bera
library(strucchange)  # CUSUM, Chow
library(sandwich)     # erreurs-types robustes
library(broom)        # mise en forme des resultats
library(ggplot2)      # graphiques

##########################################################################################
# 1. IMPORTATION DES DONNEES
##########################################################################################

data <- read_excel("BASE_IDH_2023.xlsx")
data <- as.data.frame(data)

# Description de la base
str(data)
summary(data)

# Verification des valeurs manquantes
cat("\n=== VALEURS MANQUANTES ===\n")
print(colSums(is.na(data)))

# Detection des doublons (sur le nom de pays)
cat("\n=== DOUBLONS ===\n")
cat("Nombre de doublons :", sum(duplicated(data$country)), "\n")

##########################################################################################
# 2. ANALYSE DESCRIPTIVE
##########################################################################################

# VARIABLES QUANTITATIVES DU MODELE
vars_quanti <- c("HDI","Acces_elec","TF1000","TN1000","TMI1000",
                  "Poprur100_popT","lnVAparAgri","lnPibH")

cat("\n=== STATISTIQUES DESCRIPTIVES ===\n")
summary(data[, vars_quanti])

# Statistiques detaillees (ecart-type, asymetrie, kurtosis)
detail_stats <- data.frame(
  Variable = vars_quanti,
  Moyenne  = sapply(data[vars_quanti], mean, na.rm = TRUE),
  Ecart_type = sapply(data[vars_quanti], sd, na.rm = TRUE),
  Min = sapply(data[vars_quanti], min, na.rm = TRUE),
  Max = sapply(data[vars_quanti], max, na.rm = TRUE)
)
print(detail_stats, row.names = FALSE)

# Matrice de correlation (avec p-values)
cor_matrix <- cor(data[, vars_quanti], use = "complete.obs")
cat("\n=== MATRICE DE CORRELATION ===\n")
print(round(cor_matrix, 3))

# Histogrammes
hist(data$HDI, breaks = 20, col = "steelblue", main = "Distribution de l'IDH", xlab = "IDH")
hist(data$lnPibH, breaks = 20, col = "steelblue", main = "Distribution de lnPibH", xlab = "lnPibH")

# Boites a moustaches (equivalent "graph divorce marriage..." de Stata)
boxplot(data[, vars_quanti[-1]], las = 2, main = "Boites a moustaches des variables explicatives")

# Nuage de points croises (equivalent graph matrix Stata)
pairs(data[, c("HDI","Acces_elec","TMI1000","lnPibH")],
      main = "Matrice de nuages de points")

# VARIABLE QUALITATIVE NOMINALE (categorie IDH du PNUD, non utilisee dans le modele)
cat("\n=== VARIABLE QUALITATIVE : hdicode (non utilisee comme regresseur) ===\n")
print(table(data$hdicode))
# NB : hdicode est une simple retranscription categorielle de HDI (Low/Medium/High/Very High) ;
# on ne l'inclut jamais comme variable EXPLICATIVE : ce serait tautologique (cf. remarque projet).

##########################################################################################
# 3. ESTIMATION DU MODELE
##########################################################################################

# Modele etudie :
# HDI = a0 + a1.Acces_elec + a2.TF1000 + a3.TN1000 + a4.TMI1000
#          + a5.Poprur100_popT + a6.lnVAparAgri + a7.lnPibH + e
#
# NB : Life_esp, schooling et lnRevH sont exclues car ce sont des composantes
# directes du calcul de l'IDH (cf. remarque methodologique du projet) -> tautologie.

vars_exclues <- c("country","Life_esp","schooling","lnRevH","hdicode")
model_data <- data[, !(names(data) %in% vars_exclues)]

full_model <- lm(HDI ~ ., data = model_data)
cat("\n=== MODELE COMPLET ===\n")
summary(full_model)

##########################################################################################
# 4. INTERPRETATION DES RESULTATS (modele complet)
##########################################################################################

cat("\nNombre d'observations =", nobs(full_model), "\n")
cat("R2 =", summary(full_model)$r.squared, "\n")
cat("R2 ajuste =", summary(full_model)$adj.r.squared, "\n")
cat("Statistique F =", summary(full_model)$fstatistic[1], "\n")

# NB : toutes les variables du modele sont continues (pas de variable qualitative /
# dummy en regresseur ici) : le coefficient s'interprete directement (unite de Y par
# unite de X). On n'a donc PAS besoin de la correction de Halvorsen-Palmquist/Kennedy
# (celle-ci ne concerne que les variables QUALITATIVES dans un modele semi-log —
# voir le TP Stata sur "region"). A garder en tete si on ajoute un jour une variable
# categorielle (ex : continent, groupe de revenu) au modele.

##########################################################################################
# 5. MULTICOLINEARITE
##########################################################################################

cat("\n=== VIF - MODELE COMPLET ===\n")
print(vif(full_model))

# Selection pas a pas (stepwise, AIC) pour corriger la multicolinearite / non-significativite
step_model <- step(full_model, direction = "both", trace = FALSE)
cat("\n=== MODELE RETENU (STEPWISE) ===\n")
summary(step_model)

cat("\n=== VIF - MODELE RETENU ===\n")
print(vif(step_model))

# Interpretation :
# VIF < 5      : pas de probleme
# 5 <= VIF <10 : multicolinearite moderee
# VIF >= 10    : multicolinearite importante

##########################################################################################
# 6. HETEROSCEDASTICITE
##########################################################################################

cat("\n=== TEST DE BREUSCH-PAGAN ===\n")
print(bptest(step_model))

cat("\n=== TEST DE WHITE ===\n")
print(bptest(step_model, ~ fitted(step_model) + I(fitted(step_model)^2)))

# Si p-value < 0.05 => presence d'heteroscedasticite

# Estimation robuste (par precaution, cf. legere heteroscedasticite detectee)
cat("\n=== MODELE FINAL - ERREURS-TYPES ROBUSTES (HC1) ===\n")
print(coeftest(step_model, vcov = vcovHC(step_model, type = "HC1")))

##########################################################################################
# 7. NORMALITE DES RESIDUS
##########################################################################################

resid_step <- residuals(step_model)

hist(resid_step, breaks = 20, freq = FALSE, col = "lightblue",
     main = "Histogramme des residus", xlab = "Residus")
curve(dnorm(x, mean(resid_step), sd(resid_step)), add = TRUE, col = "red", lwd = 2)

qqnorm(resid_step, main = "QQ-plot des residus"); qqline(resid_step, col = "red", lwd = 2)

cat("\n=== TEST DE SHAPIRO-WILK ===\n")
print(shapiro.test(resid_step))

cat("\n=== TEST DE JARQUE-BERA ===\n")
print(jarque.bera.test(resid_step))

# Si p-value > 0.05 => normalite acceptee

##########################################################################################
# 8. AUTOCORRELATION
##########################################################################################

# NB : comme pour le TP Stata (donnees "census"), notre base est une COUPE
# TRANSVERSALE (177 pays observes a une seule date, 2023) et non une serie
# temporelle. Le test de Durbin-Watson suppose un ordre naturel (temporel) des
# observations : il n'a donc pas d'interpretation valide ici. On le calcule
# uniquement a titre indicatif (l'ordre des pays dans la base est arbitraire),
# mais on ne conclut PAS a partir de son resultat.

cat("\n=== DURBIN-WATSON (indicatif seulement, non interpretable en coupe) ===\n")
print(dwtest(step_model))

##########################################################################################
# 9. TEST DE SPECIFICATION (RESET DE RAMSEY)
##########################################################################################

cat("\n=== TEST RESET DE RAMSEY ===\n")
print(resettest(step_model, power = 2:3, type = "fitted"))

# H0 : modele correctement specifie

##########################################################################################
# 10. OBSERVATIONS INFLUENTES
##########################################################################################

influence_data <- influence.measures(step_model)
data$levier   <- hatvalues(step_model)
data$cook     <- cooks.distance(step_model)
data$rstudent <- rstudent(step_model)

cat("\n=== RESUME DES MESURES D'INFLUENCE ===\n")
summary(data[, c("levier","cook","rstudent")])

cat("\n=== PAYS POTENTIELLEMENT INFLUENTS (|rstudent| > 2.5) ===\n")
print(data[abs(data$rstudent) > 2.5, c("country","HDI","rstudent","cook")])

# Graphiques de diagnostic
plot(fitted(step_model), resid_step, main = "Residus vs valeurs ajustees",
     xlab = "Valeurs ajustees", ylab = "Residus", pch = 16, col = rgb(0.2,0.4,0.8,0.6))
abline(h = 0, col = "red", lty = 2)

plot(step_model, which = 5)  # equivalent lvr2plot (levier vs residus studentises)

##########################################################################################
# 11. TEST DE CHOW / STABILITE STRUCTURELLE
##########################################################################################

# NB : nous n'avons pas de variable "region" comme dans le TP Stata, mais la
# variable qualitative hdicode (categorie IDH : Low/Medium/High/Very High) permet
# un test de stabilite structurelle equivalent : les coefficients du modele
# sont-ils les memes selon le niveau de developpement du pays ?
# (hdicode sert ICI uniquement a decouper l'echantillon, jamais comme regresseur.)

data$hdicode <- factor(data$hdicode, levels = c("Low","Medium","High","Very High"))

model_data_chow <- data[, c("HDI","Acces_elec","TN1000","TMI1000","lnVAparAgri","lnPibH","hdicode")]

chow_model <- lm(HDI ~ (Acces_elec + TN1000 + TMI1000 + lnVAparAgri + lnPibH) * hdicode,
                  data = model_data_chow)

cat("\n=== TEST DE CHOW A 4 GROUPES (stabilite des coefficients selon hdicode) ===\n")
print(anova(step_model, chow_model))
# Resultat obtenu : F ~ 8.27, p < 0.001 => rejet de la stabilite des coefficients

# -----------------------------------------------------------------------------
# Approfondissement : le decoupage a 4 groupes rejette la stabilite, mais les
# effectifs (Low = 21, Medium = 38) restent trop faibles pour une estimation
# separee fiable (ratio observations/parametres < 10). On construit donc une
# dummy binaire D (0 = Low/Medium, n=59 ; 1 = High/Very High, n=118) interagie
# avec chaque variable (variables centrees pour limiter la colinearite
# mecanique introduite par les termes d'interaction).
# -----------------------------------------------------------------------------

data$D <- ifelse(data$hdicode %in% c("High","Very High"), 1, 0)
cat("\n=== REPARTITION DU GROUPE D ===\n")
print(table(data$D, data$hdicode))

vars_modele <- c("Acces_elec","TN1000","TMI1000","lnVAparAgri","lnPibH")
for (v in vars_modele) {
  data[[paste0(v, "_c")]] <- as.numeric(scale(data[[v]], center = TRUE, scale = FALSE))
}
vars_centrees <- paste0(vars_modele, "_c")

formula_interaction <- as.formula(paste("HDI ~ D * (", paste(vars_centrees, collapse = " + "), ")"))
model_interaction <- lm(formula_interaction, data = data)

cat("\n=== MODELE AVEC INTERACTIONS (D x variables centrees) ===\n")
summary(model_interaction)

cat("\n=== ERREURS-TYPES ROBUSTES (HC1) DU MODELE AVEC INTERACTIONS ===\n")
print(coeftest(model_interaction, vcov = vcovHC(model_interaction, type = "HC1")))

cat("\n=== TEST DE CHOW SIMPLIFIE A 2 GROUPES (via F-test emboite) ===\n")
print(anova(step_model, model_interaction))

# Interpretation (a partir des vrais resultats, cf. discussion avec l'etudiant) :
# - Le test de Chow a 2 groupes confirme aussi l'heterogeneite (F ~ 5.45, p < 0.001)
# - MAIS seule la constante D est significative (~ +0.056 point d'IDH, p < 0.001)
# - Aucune interaction variable x D n'est significative a 5% (seul lnPibH_c
#   s'approche du seuil a 10%)
# - Conclusion : l'heterogeneite vient surtout d'un ECART DE NIVEAU entre les
#   deux groupes de pays, pas de PENTES significativement differentes. Elle est
#   probablement due a des facteurs omis (institutions, capital humain non
#   capture) plutot qu'a un effet reellement different des variables retenues.

# Test CUSUM (stabilite generale, sans groupe predefini)
oc <- efp(HDI ~ Acces_elec + TN1000 + TMI1000 + lnVAparAgri + lnPibH,
          data = model_data, type = "Rec-CUSUM")
plot(oc, main = "Test CUSUM")
print(sctest(oc))

# Si Prob < 5% => rupture structurelle / instabilite des coefficients

##########################################################################################
# 12. COMPARAISON DE MODELES
##########################################################################################

model_simple <- lm(HDI ~ lnPibH, data = model_data)
model_complet <- step_model

comparaison <- data.frame(
  Modele = c("Simple (lnPibH seul)", "Retenu (5 variables)"),
  Variables = c(length(coef(model_simple)) - 1, length(coef(model_complet)) - 1),
  R2_ajuste = c(summary(model_simple)$adj.r.squared, summary(model_complet)$adj.r.squared),
  AIC = c(AIC(model_simple), AIC(model_complet)),
  BIC = c(BIC(model_simple), BIC(model_complet))
)
cat("\n=== COMPARAISON DE MODELES ===\n")
print(comparaison, row.names = FALSE)

##########################################################################################
# 13. PREDICTIONS
##########################################################################################

data$HDI_predit <- predict(step_model, newdata = model_data)
data$residu_pred <- data$HDI - data$HDI_predit

cat("\n=== RESUME DES PREDICTIONS ===\n")
summary(data[, c("HDI_predit","residu_pred")])

plot(data$HDI, data$HDI_predit,
     main = "IDH observe vs IDH predit", xlab = "IDH observe", ylab = "IDH predit",
     pch = 16, col = rgb(0.2,0.4,0.8,0.6))
abline(a = 0, b = 1, col = "red", lwd = 2)

##########################################################################################
# 14. SAUVEGARDE DE LA BASE (avec predictions et mesures d'influence)
##########################################################################################

saveRDS(step_model, "modele_IDH_final.rds")
write.csv(data, "BASE_IDH_2023_avec_predictions.csv", row.names = FALSE)

##########################################################################################
# 15. EXPORTATION DES RESULTATS
##########################################################################################

sink("resultats_regression.txt")
cat("=== MODELE FINAL RETENU ===\n")
print(summary(step_model))
cat("\n=== ERREURS-TYPES ROBUSTES (HC1) ===\n")
print(coeftest(step_model, vcov = vcovHC(step_model, type = "HC1")))
sink()

cat("\nFichiers exportes : modele_IDH_final.rds, BASE_IDH_2023_avec_predictions.csv, resultats_regression.txt\n")

##########################################################################################
# CHECK-LIST DE L'ANALYSE ECONOMETRIQUE
#
# [x] Analyse descriptive
# [x] Correlations
# [x] Estimation MCO (modele complet puis stepwise)
# [x] Test global de Fisher
# [x] Test de Student
# [x] R2 / R2 ajuste
# [x] Multicolinearite (VIF)
# [x] Heteroscedasticite (Breusch-Pagan et White) + erreurs robustes
# [x] Normalite des residus (Shapiro-Wilk, Jarque-Bera)
# [~] Autocorrelation (Durbin-Watson calcule a titre indicatif seulement,
#     non interpretable : donnees en coupe transversale, pas de serie temporelle)
# [x] Test RESET
# [x] Valeurs influentes (levier, Cook, residus studentises)
# [x] Test de Chow (stabilite selon hdicode) + CUSUM
# [x] Comparaison de modeles
# [x] Predictions
# [x] Exportation des resultats
##########################################################################################
