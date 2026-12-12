library(readxl)
library(dplyr)

modele <- readRDS("modele_IDH_final.rds")
data_ref <- read.csv("BASE_IDH_2023_avec_predictions.csv")

# Proxy pour lnVAparAgri : moyenne des pays "Low" de la base (donnee non trouvee
# pour ces 3 Etats fragiles / peu couverts par les bases internationales)
proxy_lnva <- mean(data_ref$lnVAparAgri[data_ref$hdicode == "Low"], na.rm = TRUE)
cat("Proxy lnVAparAgri (moyenne categorie Low):", round(proxy_lnva, 3), "\n\n")

nouveaux_pays <- data.frame(
  country     = c("Somalia", "Venezuela", "Coree du Nord"),
  Acces_elec  = c(50.3, 100, 57.5),
  TN1000      = c(38.0, 15.3, 14.5),
  TMI1000     = c(67.8, 21.5, 10.1),
  lnVAparAgri = rep(proxy_lnva, 3),
  lnPibH      = log(c(597.46, 4217, 1700))
)

predictions <- predict(modele, newdata = nouveaux_pays, interval = "prediction", level = 0.95)
resultats <- cbind(nouveaux_pays, round(predictions, 3))
resultats$fit <- pmax(0, pmin(1, resultats$fit))

classer_idh <- function(idh) {
  if (idh >= 0.800) return("Tres eleve")
  if (idh >= 0.700) return("Eleve")
  if (idh >= 0.550) return("Moyen")
  return("Faible")
}
resultats$categorie <- sapply(resultats$fit, classer_idh)

cat("=== PREDICTIONS HORS ECHANTILLON ===\n")
print(resultats[, c("country","fit","lwr","upr","categorie")])

write.csv(resultats, "predictions_hors_echantillon.csv", row.names = FALSE)
