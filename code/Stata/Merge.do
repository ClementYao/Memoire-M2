*===========================================================================
* Merge.do  je merge ici la plupart des bases données


* Entree  : $dataout\CB_classification.dta  (cb_classification.do)
*           $dataout\WBES_clean.dta               (wbes_traitement.do)
*           $raw\WBES_climate_shock_clean.dta  (donnee brute, correction encodagedes villes faite en Python)
*           $raw\Macro_WDI.dta, $raw\Macro_WGI.dta (donnees brutes macro)
   * Sortie  : $dataout\CB_panel_2011_2025.dta
*           $dataout\WBES_2011_2025_Totale.dta
*===========================================================================


*---------------------------------------------------------------------------
* ETAPE 1 : Extrapolation lineaire de CB (couverture bureau credit) 2021-2025
*---------------------------------------------------------------------------
use "$dataout\CB_classification.dta", clear

encode country_name, gen(id_pays)

* Creer 5 nouvelles lignes par pays en dupliquant 2020
expand 6 if wave == 2020
bysort id_pays wave: gen n = _n
replace wave = 2019 + n if wave == 2020 & n > 1

* Copier les variables fixes depuis 2020
foreach var in cod region incomegroup group_CB treatment_year treated_country {
    bysort id_pays (wave): replace `var' = `var'[_n-1] if missing(`var')
}

* Extrapolation lineaire de CB pour 2021-2025
replace CB = . if wave > 2020
xtset id_pays wave
bysort id_pays: ipolate CB wave, gen(CB_new) epolate
drop CB
rename CB_new CB
replace CB = 100 if CB > 100

* Reconstruire post_treatment et did_treatment sur les annees etendues
replace post_treatment = (wave >= treatment_year) if !missing(treatment_year)
replace did_treatment  = treated_country * post_treatment

save "$dataout\CB_panel_2011_2025.dta", replace

*---------------------------------------------------------------------------
* ETAPE 2 : Merge WBES_clean & classification CB extrapolées
*---------------------------------------------------------------------------
use "$dataout\WBES_clean.dta", clear

*--- Exclure Guatemala et Yemen : aucune vague WBES post-traitement
drop if country_name == "Guatemala"
drop if country_name == "Yemen"

keep if wave >= 2011

merge m:1 country_name wave using "$dataout\CB_panel_2011_2025.dta"
keep if _merge == 3
drop _merge

rename wave year

*---------------------------------------------------------------------------
* ETAPE 3 : Merge avec le choc climatique
*---------------------------------------------------------------------------
merge m:1 country_name city year using "$raw\WBES_climate_shock_clean.dta"
keep if _merge == 3
drop _merge

*---------------------------------------------------------------------------
* ETAPE 4 : Merge avec les controles macro (WDI + WGI)
* Ce merge s'applique au panel FIRME (country_name year)
*---------------------------------------------------------------------------
merge m:1 country_name year using "$raw\Macro_WDI.dta", ///
    keepusing(d_gdp_growth d_inflation d_ln_gdp_pc)
drop if _merge == 2
drop _merge

merge m:1 country_name year using "$raw\Macro_WGI.dta", ///
    keepusing(rule_of_law control_corruption regulatory_quality government_effectiveness voice_accountability)
drop if _merge == 2
drop _merge

*---------------------------------------------------------------------------
* ETAPE 5 : Ne garder que les variables utilise
*---------------------------------------------------------------------------
keep firm_id country_name city year ///
     isic_v4 sector_ms size firm_age exporter foreign_own_pct gov_own_pct formal_training ///
     ln_lprod ln_sales ln_employ sales electricity_cost ///
     loan obst_fin obst_elec obst_corruption generator weather_damage_bin ///
     new_product_bin new_process_bin formal_training_bin quality_cert_bin ///
     temp_anomaly ///
     did_treatment post_treatment treatment_year treated_country ///
     d_gdp_growth d_inflation d_ln_gdp_pc rule_of_law control_corruption regulatory_quality

save "$dataout\WBES_2011_2025_Totale.dta", replace
