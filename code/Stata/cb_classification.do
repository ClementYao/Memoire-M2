*===========================================================================
* cb_classification.do
* construit en Stata la classification "Credit Bureau" (traites/controles)

* Source brute : $raw\DoingBusiness_raw.dta (World Bank Doing Business)

*===========================================================================

use "$raw\DoingBusiness_raw.dta", clear

keep cod economy region incomegroup dbyear creditinformationCoverPrivate
rename creditinformationCoverPrivate CB
keep if dbyear >= 2009
destring dbyear CB, replace force

*---------------------------------------------------------------------------
* Ne garder que les pays au panel CB complet 
*---------------------------------------------------------------------------
quietly levelsof dbyear, local(all_years)
local nyears : word count `all_years'

bysort cod: gen byte n_years  = _N
bysort cod: egen    n_missing = total(missing(CB))

keep if n_years == `nyears' & n_missing == 0
drop n_years n_missing

*---------------------------------------------------------------------------
* Annee de bascule durable au-dessus de 10% 
*---------------------------------------------------------------------------
gsort cod -dbyear
by cod: gen double min_future_CB = CB                    if _n == 1
by cod: replace     min_future_CB = min(CB, min_future_CB[_n-1]) if _n > 1

gsort cod dbyear
by cod: egen treatment_year = min(cond(min_future_CB > 10, dbyear, .))

gen byte treated_country = !missing(treatment_year)
gen byte post_treatment  = (dbyear >= treatment_year) if treated_country == 1
replace  post_treatment  = 0 if treated_country == 0
gen byte did_treatment   = treated_country * post_treatment

gen group_CB = "Control"
replace group_CB = "Treated" if treated_country == 1

drop min_future_CB
rename dbyear wave

save "$dataout\CB_classification_raw.dta", replace

*---------------------------------------------------------------------------
* Restreindre aux 37 pays de l'etude + harmoniser les noms avec le WBES
*---------------------------------------------------------------------------
gen byte keep_country = 0
foreach c in KEN MDA TJK BIH IDN JOR MWI PHL LSO NGA ///
             CIV GTM TGO ALB BLR CMR TCD SLE WBG LBN ///
             MNG MNE LAO MOZ TMP MRT TUN LBR BGD ETH ///
             MDG BDI AFG ZAR GIN YEM GMB {
    replace keep_country = 1 if cod == "`c'"
}
keep if keep_country == 1
drop keep_country

rename economy country_name

replace country_name = "Bangladesh"         if country_name == "Bangladesh Dhaka"
replace country_name = "DRC"                if country_name == "Congo, Dem. Rep."
replace country_name = "Gambia"             if country_name == "Gambia, The"
replace country_name = "Indonesia"          if country_name == "Indonesia Jakarta"
replace country_name = "Nigeria"            if country_name == "Nigeria Lagos"
replace country_name = "West Bank And Gaza" if country_name == "West Bank and Gaza"
replace country_name = "Yemen"              if country_name == "Yemen, Rep."
replace country_name = "Côte d'Ivoire"      if strpos(country_name, "te d'Ivoire") > 0

order cod country_name region incomegroup wave CB group_CB ///
      treatment_year treated_country post_treatment did_treatment

save "$dataout\CB_classification.dta", replace
