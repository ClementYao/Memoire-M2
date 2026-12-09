*===========================================================================
* master.do
* Orchestration complete du pipeline : WBES_raw.dta + DoingBusiness_raw.dta
* -> tables et figures (output\tables\*.tex, output\figures\*.png).
*
* POUR EXECUTER CE PIPELINE AILLEURS : ne changer QUE la ligne
* "global project" ci-dessous, pour qu'elle pointe vers le dossier
* Replication_Package_Clement_Coffi_YAO\ (celui qui contient code\,
* data\ et output\). Rien d'autre n'a besoin d'etre modifie. Puis, dans
* Stata :
*   do "<chemin>\Replication_Package_Clement_Coffi_YAO\code\Stata\master.do"
*===========================================================================

clear all
set more off
cap log close

global project "CHEMIN\\VERS\\Replication_Package_Clement_Coffi_YAO"

global code    "$project\code\Stata"
global raw     "$project\data\raw"
global dataout "$project\data\clean"
global results "$project\code\Stata\logs"
global table   "$project\output\tables"
global figure  "$project\output\figures"

cap mkdir "$project\data"
cap mkdir "$raw"
cap mkdir "$dataout"
cap mkdir "$results"
cap mkdir "$project\output"
cap mkdir "$table"
cap mkdir "$figure"

* Packages requis (installes une seule fois) --------------------------------
foreach pkg in wbopendata psmatch2 reghdfe ftools estout winsor2 boottest ///
               twowayfeweights binscatter {
    cap which `pkg'
    if _rc ssc install `pkg', replace
}

*---------------------------------------------------------------------------
* ETAPE 1 - Nettoyage WBES brut
* WBES_raw.dta -> WBES_clean.dta
*---------------------------------------------------------------------------
do "$code\wbes_traitement.do"

*---------------------------------------------------------------------------
* ETAPE 2 - Geocodage villes WBES + extraction temperature ERA5 (PYTHON)
* WBES_clean.dta -> WBES_temperature_1990_2025.csv
* A executer manuellement (Jupyter) avant l'etape 3 -- voir code\Python\
* geocoding_temperature.ipynb. Non appele automatiquement ici.
*---------------------------------------------------------------------------

*---------------------------------------------------------------------------
* ETAPE 3 - Choc climatique (z-score, anomalie, seuils)
* WBES_temperature_1990_2025.csv -> WBES_climate_shock.dta
*---------------------------------------------------------------------------
do "$code\Shock.do"

* Correction encodage (PYTHON) -> WBES_climate_shock_clean.dta
* A executer manuellement (Jupyter) -- voir code\Python\climate_encoding_fix.ipynb.

*---------------------------------------------------------------------------
* ETAPE 4 - Classification des pays "Credit Bureau" (traites / controles)
* Reconstruit depuis $raw\DoingBusiness_raw.dta (World Bank Doing Business,
* variable creditinformationCoverPrivate). Reproduit exactement le
* Tableau A8 de la these.
* -> CB_classification.dta
*---------------------------------------------------------------------------
do "$code\cb_classification.do"

*---------------------------------------------------------------------------
* ETAPE 5 - Extrapolation CB 2021-2025 + fusion generale (WBES + CB +
* climat + macro WDI/WGI)
* -> WBES_2011_2025_Totale.dta
*---------------------------------------------------------------------------
do "$code\Merge.do"

*---------------------------------------------------------------------------
* ETAPE 6 - PSM pays (Kernel, replication Fosu et al. 2023)
* build_macro_psm.do reconstitue Macro_psm.dta (treat/reform_year
* recupere depuis CB_classification.dta).
* -> psm_weights_pays.dta (utilise comme poids IPW dans l'estimation)
*---------------------------------------------------------------------------
do "$code\build_macro_psm.do"
do "$code\PSM.do"

*---------------------------------------------------------------------------
* ETAPE 7 - Construction des variables (outcomes, chocs, interactions, EFD)
* WBES_2011_2025_Totale.dta + psm_weights_pays.dta -> Final_dataset.dta
*---------------------------------------------------------------------------
do "$code\Variables_building.do"

*---------------------------------------------------------------------------
* ETAPE 8 - Estimation complete (stats desc., DDD, mecanismes, heterogeneite,
* stacked DiD, robustesses, AET, event study, jackknife, forme fonctionnelle)
* Final_dataset.dta -> Table\*.tex, Figure\*.png
*---------------------------------------------------------------------------
do "$code\Estimation.do"

