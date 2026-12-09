* ================================================
* Choc climatique — Z-score par ville
* ================================================



* Charger les données
import delimited "${raw}\WBES_temperature_1990_2025.csv", clear

* ================================================
* Calcul du Z-score par ville
* Z = (temp_t - mean_ville) / sd_ville
* ================================================

* Moyenne et écart-type historique par ville
bysort city country_name: egen mean_temp = mean(temp_mean_annual)
bysort city country_name: egen sd_temp   = sd(temp_mean_annual)

* Z-score
gen temp_zscore = (temp_mean_annual - mean_temp) / sd_temp

* ================================================
* Moyenne historique 1990-2008 par paire ville/pays
* ================================================

bysort city country_name: egen mean_temp_ref  = mean(temp_mean_annual) if year <= 2008
bysort city country_name: egen mean_temp_hist = max(mean_temp_ref)

* Anomalie (shock de temperature)
gen temp_anomaly = temp_mean_annual - mean_temp_hist



* ================================================
* Correction d'encodage (9 villes + 1 pays, avant le merge)
* ================================================

replace city = "Lomé"       if city == "LomÃ©"
replace city = "Zambézia"   if city == "ZambÃ©zia"
replace city = "Kasaï Central"  if city == "KasaÃ¯ Central"
replace city = "Kasaï Oriental" if city == "KasaÃ¯ Oriental"
replace city = "Savannakhét"    if city == "SavannakhÃ©t"
replace city = "Brčko District" if city == "BrÄko District"
replace city = "Maluku Islands (Maluku and North Maluku)" if city == "Maluku Islands (MalukuÂ andÂ North Maluku)"
replace city = "South Sumatra, Bengkulu, Jambi" if city == "South Sumatra, Bengkulu,Â Jambi"
replace city = "The Bangka Belitung Islands, the Riau Islands" if city == "TheÂ Bangka Belitung Islands,Â theÂ Riau Islands"

* Correction encodage pays
replace country_name = "Côte d'Ivoire" if country_name == "CÃ´te d'Ivoire"

* ================================================
* Sauvegarde
* ================================================

save "${dataout}\WBES_climate_shock.dta", replace
export delimited "${dataout}\WBES_climate_shock.csv", replace