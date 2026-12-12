##########################################################################################
#          PREDICTION DE L'IDH A PARTIR DU MODELE ECONOMETRIQUE RETENU
#          Projet   : Determinants de l'IDH
#          Cours    : Econometrie du Modele Lineaire - AS2 - ENSAE Dakar
#
#          Ce script utilise le modele final sauvegarde (modele_IDH_final.rds,
#          genere par traitement_IDH.R) pour predire l'IDH de nouveaux pays.
##########################################################################################

library(readxl)
library(dplyr)

# Charger le modele final (5 variables : Acces_elec, TN1000, TMI1000, lnVAparAgri, lnPibH)
modele <- readRDS("modele_IDH_final.rds")

cat("=== MODELE CHARGE ===\n")
print(formula(modele))

##########################################################################################
# 1. CLASSIFICATION SELON LES SEUILS DU PNUD
##########################################################################################

classer_idh <- function(idh) {
  if (is.na(idh)) return(NA_character_)
  if (idh >= 0.800) return("Tres eleve")
  if (idh >= 0.700) return("Eleve")
  if (idh >= 0.550) return("Moyen")
  return("Faible")
}

##########################################################################################
# 2. PREDICTION PONCTUELLE (un seul pays, saisie manuelle)
##########################################################################################

predire_idh <- function(acces_elec, tn1000, tmi1000, lnvaagri, lnpibh, pays = "Pays") {

  nouvelles_donnees <- data.frame(
    Acces_elec  = acces_elec,
    TN1000      = tn1000,
    TMI1000     = tmi1000,
    lnVAparAgri = lnvaagri,
    lnPibH      = lnpibh
  )

  prediction <- predict(modele, newdata = nouvelles_donnees, interval = "prediction", level = 0.95)
  idh_predit <- as.numeric(prediction[1, "fit"])
  idh_predit <- max(0, min(1, idh_predit))   # l'IDH est borne entre 0 et 1

  cat("\n=== PREDICTION POUR :", pays, "===\n")
  cat("IDH predit          :", round(idh_predit, 3), "\n")
  cat("Intervalle 95%      : [", round(prediction[1,"lwr"],3), ";", round(prediction[1,"upr"],3), "]\n")
  cat("Categorie PNUD      :", classer_idh(idh_predit), "\n")

  invisible(list(pays = pays, idh_predit = idh_predit,
                 borne_inf = prediction[1,"lwr"], borne_sup = prediction[1,"upr"],
                 categorie = classer_idh(idh_predit)))
}

# --- Exemple d'utilisation ---
# Valeurs fictives inspirees d'un pays a IDH moyen
predire_idh(acces_elec = 75, tn1000 = 25, tmi1000 = 35, lnvaagri = 8.5, lnpibh = 7.9, pays = "Exemple")

##########################################################################################
# 3. PREDICTION EN LOT (fichier CSV/Excel de nouveaux pays)
##########################################################################################

predire_idh_fichier <- function(chemin_fichier) {

  extension <- tools::file_ext(chemin_fichier)
  if (extension %in% c("xlsx","xls")) {
    nouveaux_pays <- as.data.frame(read_excel(chemin_fichier))
  } else {
    nouveaux_pays <- read.csv(chemin_fichier)
  }

  colonnes_requises <- c("Acces_elec","TN1000","TMI1000","lnVAparAgri","lnPibH")
  manquantes <- setdiff(colonnes_requises, names(nouveaux_pays))
  if (length(manquantes) > 0) {
    stop("Colonnes manquantes dans le fichier : ", paste(manquantes, collapse = ", "))
  }

  if (!"country" %in% names(nouveaux_pays)) {
    nouveaux_pays$country <- paste("Pays", seq_len(nrow(nouveaux_pays)))
  }

  predictions <- predict(modele, newdata = nouveaux_pays)
  predictions <- pmax(0, pmin(1, predictions))

  resultats <- data.frame(
    country    = nouveaux_pays$country,
    HDI_predit = round(predictions, 3),
    categorie  = sapply(predictions, classer_idh)
  )

  # Si l'IDH observe est disponible dans le fichier, on l'ajoute pour comparaison
  if ("HDI" %in% names(nouveaux_pays)) {
    resultats$HDI_observe <- nouveaux_pays$HDI
    resultats$erreur_absolue <- round(abs(resultats$HDI_observe - resultats$HDI_predit), 3)
  }

  return(resultats)
}

##########################################################################################
# 4. EVALUATION DE LA QUALITE PREDICTIVE (si IDH observe connu)
##########################################################################################

evaluer_predictions <- function(observes, predits) {
  rmse <- sqrt(mean((observes - predits)^2))
  mae  <- mean(abs(observes - predits))
  mape <- mean(abs((observes - predits) / observes)) * 100
  r2   <- cor(observes, predits)^2

  metriques <- data.frame(
    Metrique = c("RMSE","MAE","MAPE (%)","R2 (correlation observe/predit)"),
    Valeur   = round(c(rmse, mae, mape, r2), 4)
  )

  cat("\n=== QUALITE DES PREDICTIONS ===\n")
  print(metriques, row.names = FALSE)

  if (mape < 5)      cat("-> Excellente qualite de prediction (MAPE < 5%)\n")
  else if (mape < 10) cat("-> Bonne qualite de prediction (MAPE < 10%)\n")
  else               cat("-> Qualite de prediction a ameliorer (MAPE >= 10%)\n")

  invisible(metriques)
}

##########################################################################################
# 5. EXEMPLE : PREDICTION + EVALUATION SUR LA BASE ELLE-MEME (verification interne)
##########################################################################################

base <- as.data.frame(read_excel("BASE_IDH_2023.xlsx"))
resultats_base <- predire_idh_fichier("BASE_IDH_2023.xlsx")

if ("HDI_observe" %in% names(resultats_base)) {
  evaluer_predictions(resultats_base$HDI_observe, resultats_base$HDI_predit)
}

cat("\nApercu des 10 premieres predictions :\n")
print(head(resultats_base, 10), row.names = FALSE)

# Pour exporter les resultats :
# write.csv(resultats_base, "predictions_IDH.csv", row.names = FALSE)

##########################################################################################
# NOTE IMPORTANTE
# Pour predire l'IDH d'un NOUVEAU pays (annee 2024 par exemple, hors de notre base
# 2023), preparez un fichier CSV/Excel avec au minimum les colonnes :
# country, Acces_elec, TN1000, TMI1000, lnVAparAgri, lnPibH
# (ajoutez une colonne HDI si vous connaissez la vraie valeur, pour pouvoir
# comparer et calculer les metriques d'erreur), puis appelez :
# predire_idh_fichier("mon_fichier.xlsx")
##########################################################################################
