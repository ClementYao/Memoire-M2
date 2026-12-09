*===========================================================================
* build_macro_psm.do
* Reconstitue "Macro_psm.dta" : la base country-year juste avant l'etape 4
* (calcul des covariables pre-traitement) de
* "psm_fosu_replication(1) [Recovered].do", c-a-d apres ses etapes 1-3 :
*   1. Merge WDI + WGI
*   2. Restriction aux 35 pays de l'etude (37 - Guatemala - Yemen)
*   3. Traitement / annee de reforme CB
*
* Difference avec le fichier original : l'etape 3 (treat/reform_year)
* n'est plus recopiee en dur une 3e fois -- elle est recuperee depuis
* CB_classification.dta (cb_classification.do), qui est la source
* unique et automatisee de cette information.
*
* Entree  : $raw\Macro_WDI.dta
*           $raw\Macro_WGI.dta
*           $dataout\CB_classification.dta
* Sortie  : $dataout\Macro_psm.dta
*===========================================================================

*---------------------------------------------------------------------------
* ETAPE 1 : Merger WDI + WGI
*---------------------------------------------------------------------------
use "$raw\Macro_WDI.dta", clear
rename countrycode iso3
merge 1:1 iso3 year using "$raw\Macro_WGI.dta", ///
    keepusing(regulatory_quality) nogen
rename iso3 countrycode

*---------------------------------------------------------------------------
* ETAPE 2 : Restreindre aux 35 pays de l'etude 
*---------------------------------------------------------------------------
keep if inlist(country_name, ///
    "Kenya", "Moldova", "Tajikistan", "Bosnia and Herzegovina", ///
    "Indonesia", "Jordan", "Malawi", "Philippines") ///
    | ///
    inlist(country_name, ///
    "Lesotho", "Nigeria", "Togo", ///
    "Albania", "Belarus", "Cameroon", "Chad", "Sierra Leone") ///
    | ///
    inlist(country_name, ///
    "West Bank And Gaza", "Lebanon", "Mongolia", "Montenegro", ///
    "Lao PDR", "Mozambique", "Timor-Leste", "Mauritania") ///
    | ///
    inlist(country_name, ///
    "Tunisia", "Liberia", "Bangladesh", "Ethiopia", ///
    "Madagascar", "Burundi", "Afghanistan", "Guinea", "Gambia") ///
    | ///
    inlist(country_name, ///
    "DRC", "Côte d'Ivoire", "Yemen", "Guatemala")

drop if inlist(country_name, "Yemen", "Guatemala")

*---------------------------------------------------------------------------
* ETAPE 3 : Traitement / annee de reforme CB
* Recuperee depuis cb_classification.do
*---------------------------------------------------------------------------
preserve
use "$dataout\CB_classification.dta", clear
duplicates drop country_name, force
keep country_name treated_country treatment_year
rename treated_country treat
rename treatment_year  reform_year
tempfile cb_treat
save `cb_treat'
restore

merge m:1 country_name using `cb_treat'
drop if _merge == 2
drop _merge

replace treat = 0 if missing(treat)

save "$dataout\Macro_psm.dta", replace
