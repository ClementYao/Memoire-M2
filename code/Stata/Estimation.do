*===========================================================================
* Estimation.do
* Estimation complete : statistiques descriptives, modele principal (TWFE
* et DDD), mecanismes, heterogeneite, stacked DiD, robustesses, event
* study, jackknife, forme fonctionnelle. 
*===========================================================================

cap log close

* Utilise $dataout/$results/$table/$figure definis dans master.do

log using "${results}\these_estimation.log", replace text

use "${dataout}\Final_dataset.dta", clear

global X  "ln_employ exporter foreign gov_own ln_age formal_training"
global Z  "d_gdp_growth d_inflation d_ln_gdp_pc rule_of_law control_corruption regulatory_quality"
global XZ "$X $Z"

*===========================================================================
* TABLEAU 1 : STATISTIQUES DESCRIPTIVES
*===========================================================================

estpost summarize ///
    ln_lprod_w ln_sales_w  ///
    temp_anom_std choc_severe ///
    loan obst_fin generator obst_elec ln_energy_intensity ///
    new_product_bin new_process_bin ///
    ln_employ ln_age exporter foreign gov_own formal_training ///
    d_gdp_growth d_inflation d_ln_gdp_pc ///
    rule_of_law control_corruption regulatory_quality efd_rz, detail

esttab . using "${table}\table1_stats_desc.tex", replace ///
    cells("count(fmt(%8.0f)) mean(fmt(%7.2f)) sd(fmt(%7.2f)) min(fmt(%7.2f)) max(fmt(%7.2f))") ///
    noobs nostar nonumbers ///
    label compress nogaps ///
    booktabs ///
    title("Descriptive Statistics") ///
    note("")

*===========================================================================
* PARTIE 2 : MODELE PRINCIPAL
*===========================================================================

eststo main_1: reghdfe ln_lprod_w temp_anom_std cb_reform cb_x_clim_std ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local measure    "Continuous"


eststo main_2: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local measure    "Binary"



esttab main_1 main_2 ///
    using "${table}\table3_main.tex", replace ///
    label compress nonumbers nogaps ///
    keep(temp_anom_std cb_reform cb_x_clim_std choc_severe cb_x_choc_sev) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    order(temp_anom_std cb_x_clim_std cb_reform choc_severe cb_x_choc_sev) ///
    mtitles("TWFE" "DDD") ///
    mgroups("Log labor productivity", ///
            pattern(1 0) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe measure, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE" "Shock type")) ///
    booktabs ///
    title("CB Adoption as a buffer against severe thermal shocks") ///
    note("SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

*===========================================================================
* MECANISMES
*===========================================================================

eststo mec_2: reghdfe loan choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo mec_3: reghdfe obst_fin cb_reform choc_severe cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo mec_4: reghdfe obst_elec choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo mec_5: reghdfe generator choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

cap confirm variable ln_energy_intensity
if _rc == 0 {
    eststo mec_6: reghdfe ln_energy_intensity choc_severe cb_reform cb_x_choc_sev ///
        $XZ [aw=_weight], ///
        absorb(country_name year) vce(cluster country_name)
    estadd local country_fe "Yes"
    estadd local year_fe    "Yes"

    * Test de selection : les valeurs manquantes de ln_energy_intensity sont-elles aleatoires ?
    gen byte miss_energy = missing(ln_energy_intensity)
    foreach v in ln_lprod_w ln_employ ln_age exporter {
        ttest `v', by(miss_energy)
    }
    drop miss_energy
}

eststo mec_7: reghdfe new_product_bin choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo mec_8: reghdfe new_process_bin choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

esttab mec_2 mec_3 mec_4 mec_5 mec_6 mec_7 mec_8 ///
    using "${table}\table4_mechanisms.tex", replace ///
    label compress nonumbers nogaps ///
    keep(choc_severe cb_reform cb_x_choc_sev) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    order(choc_severe cb_reform cb_x_choc_sev) ///
    stats(N r2 country_fe year_fe, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE")) ///
    booktabs ///
    title("Suggestive Evidence on Potential Transmission Channels") ///
    note("Dep. var. col.(1): Credit. Col.(2): Financial obstacle." ///
         "Col.(3): Electricity obstacle. Col.(4): Generator. Col.(5): Energy intensity." ///
         "Cols.(6)-(7): new product, new process." ///
         "SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

*===========================================================================
* ROBUSTESSE : interaction DDD avec/sans controle pour chaque variable de
* mecanisme (meme echantillon dans les deux regressions de chaque ligne)
*===========================================================================

eststo base_loan: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if !missing(loan), ///
    absorb(country_name year) vce(cluster country_name)

eststo ctrl_loan: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev loan ///
    $XZ [aw=_weight] if !missing(loan), ///
    absorb(country_name year) vce(cluster country_name)

eststo base_obstfin: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if !missing(obst_fin), ///
    absorb(country_name year) vce(cluster country_name)

eststo ctrl_obstfin: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev obst_fin ///
    $XZ [aw=_weight] if !missing(obst_fin), ///
    absorb(country_name year) vce(cluster country_name)

eststo base_obstelec: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if !missing(obst_elec), ///
    absorb(country_name year) vce(cluster country_name)

eststo ctrl_obstelec: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev obst_elec ///
    $XZ [aw=_weight] if !missing(obst_elec), ///
    absorb(country_name year) vce(cluster country_name)

eststo base_generator: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if !missing(generator), ///
    absorb(country_name year) vce(cluster country_name)

eststo ctrl_generator: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev generator ///
    $XZ [aw=_weight] if !missing(generator), ///
    absorb(country_name year) vce(cluster country_name)

eststo base_energy: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if !missing(ln_energy_intensity), ///
    absorb(country_name year) vce(cluster country_name)

eststo ctrl_energy: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ln_energy_intensity ///
    $XZ [aw=_weight] if !missing(ln_energy_intensity), ///
    absorb(country_name year) vce(cluster country_name)

eststo base_newprod: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if !missing(new_product_bin), ///
    absorb(country_name year) vce(cluster country_name)

eststo ctrl_newprod: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev new_product_bin ///
    $XZ [aw=_weight] if !missing(new_product_bin), ///
    absorb(country_name year) vce(cluster country_name)

eststo base_newproc: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if !missing(new_process_bin), ///
    absorb(country_name year) vce(cluster country_name)

eststo ctrl_newproc: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev new_process_bin ///
    $XZ [aw=_weight] if !missing(new_process_bin), ///
    absorb(country_name year) vce(cluster country_name)

esttab base_loan ctrl_loan base_obstfin ctrl_obstfin base_obstelec ctrl_obstelec ///
       base_generator ctrl_generator base_energy ctrl_energy base_newprod ctrl_newprod ///
       base_newproc ctrl_newproc ///
    using "${table}\table_mechanism_control.tex", replace ///
    label compress nonumbers nogaps ///
    keep(cb_x_choc_sev) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    mtitles("Base" "+Loan" "Base" "+ObstFin" "Base" "+ObstElec" ///
            "Base" "+Generator" "Base" "+Energy" "Base" "+NewProd" "Base" "+NewProc") ///
    stats(N, fmt(%9.0f) labels("Observations")) ///
    booktabs ///
    title("DDD interaction with and without controlling for each mechanism variable") ///
    note("Outcome: log labor productivity. Coefficient shown: Severe thermal shock x CB Adoption." ///
         "Base and control columns of each pair estimated on the same sample." ///
         "SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

*===========================================================================
* PARTIE 3 : HETEROGENEITE
*===========================================================================

eststo het_man: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if manuf == 1, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo het_srv: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if manuf == 0, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo het_small: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if small == 1, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo het_middle: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if middle == 1, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo het_large: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight] if large == 1, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

eststo het_efd: reghdfe ln_lprod_w ///
    choc_severe cb_reform cb_x_choc_sev efd_rz choc_x_efd cb_x_efd ddd_efd ///
    $XZ [aw=_weight] if manuf_strict == 1, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local sample     "Manufacturing (ISIC 10-33)"

esttab het_man het_srv het_small het_middle het_large ///
    using "${table}\table6a_heterogeneite.tex", replace ///
    label compress nonumbers ///
    keep(choc_severe cb_reform cb_x_choc_sev) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    order(choc_severe cb_reform cb_x_choc_sev) ///
    mtitles("Manuf." "Services" "Small" "Medium" "Large") ///
    mgroups("Sector" "Firm size", ///
            pattern(1 0 1 0 0) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE")) ///
    booktabs ///
    title("Heterogeneity by sector and firm size") ///
    note("Outcome: log labor productivity." ///
         "SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

* Test A : niveau et dispersion de la productivite de base, par taille
tabstat ln_lprod_w, by(size) statistics(n mean sd) columns(statistics)

* Test B : effet direct des dommages physiques auto-declares (meteo) sur la productivite
reghdfe ln_lprod_w choc_severe weather_damage_bin cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)

esttab het_efd ///
    using "${table}\table6b_efd.tex", replace ///
    label compress nonumbers ///
    keep(choc_severe cb_reform cb_x_choc_sev ddd_efd) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    order(choc_severe cb_reform cb_x_choc_sev ddd_efd) ///
    mtitles("(1)") ///
    mgroups("Log labor productivity", ///
            pattern(1) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe sample, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE" "Sample")) ///
    booktabs ///
    title("Heterogeneity by external finance dependence") ///
    note("Sample: manufacturing strict ISIC 10-33." ///
         "SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

*===========================================================================
* PARTIE 4 : STACKED DiD
*===========================================================================

tempfile analytical
save `analytical', replace

tempfile stacked
use `analytical', clear
keep in 1
save `stacked', replace

foreach g of numlist 2016 2017 2018 2019 2020 {
    use `analytical', clear
    keep if treatment_year == `g' | treated_country == 0
    gen cohort       = `g'
    gen post_g       = (year >= `g')
    gen treat_g      = (treatment_year == `g')
    gen did_g        = treat_g * post_g
    gen choc_x_treat = treat_g * choc_severe
    gen choc_x_post  = post_g  * choc_severe
    gen ddd_g        = treat_g * post_g * choc_severe
    append using `stacked'
    save `stacked', replace
}

use `stacked', clear
drop if cohort == .
egen country_cohort = group(country_name cohort)
egen year_cohort    = group(year cohort)

label var ddd_g "Severe thermal shock x CB Adoption (Stacked)"

eststo stacked_did: reghdfe ln_lprod_w choc_severe treat_g post_g did_g ///
    choc_x_treat choc_x_post ddd_g ///
    $XZ [aw=_weight], ///
    absorb(country_cohort year_cohort) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local spec       "Stacked DiD"

di "DDD coefficient : " _b[ddd_g]
di "p-value : " 2*ttail(e(df_r), abs(_b[ddd_g]/_se[ddd_g]))

esttab stacked_did ///
    using "${table}\table_stacked.tex", replace ///
    label compress nonumbers ///
    keep(choc_severe ddd_g) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    order(choc_severe ddd_g) ///
    mtitles("Stacked DiD") ///
    mgroups("Log labor productivity", ///
            pattern(1) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe spec, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE" "Specification")) ///
    booktabs ///
    title("Stacked DiD -- CB Adoption and thermal shocks") ///
    note("SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

use `analytical', clear

*===========================================================================
* PARTIE 5 : ROBUSTESSES (IDENTIFICATION & MESURES ALTERNATIVES)
*===========================================================================

*--- Panel A : Identification ---

* 1. Baseline
eststo rob_main: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_id year) vce(cluster country_id)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local isic_year_fe "No"

* 2. Placebo (Outcome : corruption)
eststo rob_placebo: reghdfe obst_corruption choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_id year) vce(cluster country_id)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local isic_year_fe "No"

* 3. Additional FE (Industry x Year)
eststo FE_ISIC_Year: reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_id year isic_v4#year) vce(cluster country_id)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local isic_year_fe "Yes"

* 4. NOUVEAU : Wild Cluster Bootstrap (areg + boottest)
* a) Générer les dummies années (si pas déjà fait dans ton do-file)


* b) Estimation avec areg (absorbe le pays) + les dummies années
* Genere annee_2, annee_3, ... (une dummy par annee, la 1ere categorie
* omise sert de reference) -- nombre de dummies = nb d'annees - 1.
cap drop annee_*
tabulate year, generate(annee_)
local yeardums annee_2-annee_`=r(r)'

areg ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ `yeardums' [aw=_weight], ///
    absorb(country_name) vce(cluster country_name)

* c) Wild Cluster Bootstrap
boottest cb_x_choc_sev, ///
    boottype(wild) ///
    cluster(country_id) ///
    reps(999) ///
    seed(12345)

* d) Stocker l'estimation et capturer la p-value du bootstrap pour le tableau
eststo rob_wildboot
estadd scalar boot_pval = r(p) // Capture la p-value exacte (ex: 0.043)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local isic_year_fe "No"



*--- Panel B : Mesures alternatives ---

* 5. Outcome alternatif : Log Sales
eststo rob_sales: reghdfe ln_sales_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_id year) vce(cluster country_id)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local isic_year_fe "No"



*===========================================================================
* GÉNÉRATION DU TABLEAU LaTeX
*===========================================================================

esttab rob_main rob_placebo FE_ISIC_Year rob_wildboot rob_sales  ///
    using "${table}\tableR_main.tex", replace ///
    label compress nonumbers nogaps ///
    keep(choc_severe cb_reform cb_x_choc_sev) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    order(choc_severe cb_reform cb_x_choc_sev ///
   ) ///
    varlabels(choc_severe "Severe thermal shock" ///
              cb_x_choc_sev "Shock $\times$ CB Adoption") ///
    mtitles("Baseline" "Placebo" "Add. FE" "Wild Boot" "Sales") ///
    mgroups("Panel A: Identification" "Panel B: Alternative Outcome", ///
            pattern(1 0 0 0 1 ) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe isic_year_fe boot_pval, ///
          fmt(%9.0f %9.3f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE" "Industry $\times$ Year FE" "Bootstrap p-val")) ///
    booktabs ///
    title("Robustness checks") ///
    addnotes("Panel A: Col.(1) baseline. Col.(2) placebo (corruption). Col.(3) adds industry-by-year FE. " ///
             "Col.(4) Wild Cluster Bootstrap (999 reps) using areg to avoid small-cluster bias. " ///
             "Panel B: Col.(5) sales outcome. Col.(6) P75 threshold. " ///
             "All specifications include firm and country controls. SE clustered at country level unless noted. " ///
             "* p<0.1, ** p<0.05, *** p<0.01.")		 
*--- AET + Ponderations negatives
quietly reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
local beta_r = _b[cb_x_choc_sev]
eststo aet_r
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

quietly reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
local beta_c = _b[cb_x_choc_sev]
eststo aet_c
estadd local country_fe "Yes"
estadd local year_fe    "Yes"

local ratio = `beta_c' / (`beta_c' - `beta_r')
di "AET ratio : " %6.3f `ratio'

twowayfeweights ln_lprod_w country_id year cb_reform, type(feTR)

esttab aet_r aet_c ///
    using "${table}\tableR_aet.tex", replace ///
    label compress nonumbers nogaps ///
    keep(choc_severe cb_reform cb_x_choc_sev) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    order(choc_severe cb_reform cb_x_choc_sev) ///
    mtitles("Restricted" "Full controls") ///
    mgroups("Selection on unobservables", ///
            pattern(1 0) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE")) ///
    booktabs ///
    title("Altonji and negative weights") ///
    note("AET ratio = " %6.2f `ratio' ". Ratio > 1 implies robust to unobservables." ///
         "Negative weights test via twowayfeweights." ///
         "SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")



*===========================================================================
* VALIDATION : BIAIS DE SELECTION SUR LA LOCALISATION (Section 3.2.1)
* Recupere depuis "Forme_ fonctionelle [Recovered] [Recovered].do" -- ces
* chiffres sont cites textuellement dans la these (part de firmes creees
* avant 2008, correlation residuelle apres FE) mais n'existaient dans
* aucun script du pipeline final avant ce deplacement.
*===========================================================================

preserve

*--- Part des firmes creees avant 2008 (cite : "64.8%")
gen year_created = year - firm_age if !missing(firm_age)
count if year_created < 2008 & !missing(year_created)
local n_before = r(N)
count if !missing(year_created)
local n_total  = r(N)
di as result _n "Firmes creees avant 2008 : " `n_before' " / " `n_total' ///
   " = " %5.1f (`n_before'/`n_total'*100) "%"

*--- Stabilite de la composition geographique des villes entre vagues
bysort city year: gen n_firms_city = _N
bysort city: egen mean_firms_city = mean(n_firms_city)
bysort city: egen sd_firms_city   = sd(n_firms_city)
gen cv_firms_city = sd_firms_city / mean_firms_city
quietly summarize cv_firms_city
di as result "CV moyen de la composition des villes entre vagues : " %5.3f r(mean)

*--- Correlation brute choc thermique / taille de ville
correlate temp_anomaly n_firms_city
di as result "Correlation brute temp_anomaly~taille ville : " %6.3f r(rho)

*--- Correlation residuelle apres FE pays + annee (cite : "presque nulle")
reghdfe temp_anomaly n_firms_city [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
di as result "Correlation residuelle apres FE pays+annee : " %6.3f _b[n_firms_city] ///
   "  p=" %5.3f 2*ttail(e(df_r), abs(_b[n_firms_city]/_se[n_firms_city]))

*--- Correlations partielles choc thermique / caracteristiques firmes
*    (cite : "weak and not significant")
di as result _n "=== Correlations partielles temp_anomaly ~ caracteristiques firme ==="
foreach v of varlist ln_age ln_employ foreign exporter {
    quietly reg temp_anomaly `v' i.year i.country_id
    di as result "  `v' : b=" %7.4f _b[`v'] "  p=" %5.3f ///
       2*ttail(e(df_r), abs(_b[`v']/_se[`v']))
}

restore

*===========================================================================
* FIGURE A : BINNED EVENT STUDY
*===========================================================================

eststo bin_es: reghdfe ln_lprod_w choc_severe cb_reform ///
    bin_pre_wx bin_post1_wx bin_post2_wx ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)

di "Pre  [-1] : b=" %6.3f _b[bin_pre_wx]   " p=" %5.3f 2*ttail(e(df_r), abs(_b[bin_pre_wx]/_se[bin_pre_wx]))
di "Post [ 0] : b=" %6.3f _b[bin_post1_wx] " p=" %5.3f 2*ttail(e(df_r), abs(_b[bin_post1_wx]/_se[bin_post1_wx]))
di "Post [+1] : b=" %6.3f _b[bin_post2_wx] " p=" %5.3f 2*ttail(e(df_r), abs(_b[bin_post2_wx]/_se[bin_post2_wx]))

preserve
clear
set obs 3
gen period = .
gen beta   = .
gen ci_lo  = .
gen ci_hi  = .

replace period = 1 in 1
replace beta   = _b[bin_pre_wx]                              in 1
replace ci_lo  = _b[bin_pre_wx] - 1.96*_se[bin_pre_wx]     in 1
replace ci_hi  = _b[bin_pre_wx] + 1.96*_se[bin_pre_wx]     in 1

replace period = 2 in 2
replace beta   = _b[bin_post1_wx]                            in 2
replace ci_lo  = _b[bin_post1_wx] - 1.96*_se[bin_post1_wx] in 2
replace ci_hi  = _b[bin_post1_wx] + 1.96*_se[bin_post1_wx] in 2

replace period = 3 in 3
replace beta   = _b[bin_post2_wx]                            in 3
replace ci_lo  = _b[bin_post2_wx] - 1.96*_se[bin_post2_wx] in 3
replace ci_hi  = _b[bin_post2_wx] + 1.96*_se[bin_post2_wx] in 3

twoway ///
    (rcap ci_lo ci_hi period, ///
        lcolor(navy%60) lwidth(medthick)) ///
    (scatter beta period, ///
        mcolor(navy) msymbol(circle) msize(medlarge)) ///
    , yline(0, lcolor(black) lwidth(thin) lpattern(dash)) ///
    xline(1.5, lcolor(black) lpattern(dash) lwidth(medthick)) ///
    xlabel(1 "t-1" 2 "t0" 3 "t+1", ///
           nogrid labsize(small) noticks angle(0)) ///
    ylabel(, nogrid labsize(small) angle(0)) ///
    xtitle("Time relative to CB reform", size(small)) ///
    ytitle("Estimated coefficients", size(small)) ///
    xscale(line) yscale(line) ///
    graphregion(color(white)) bgcolor(white) ///
    legend(order(2 "Point estimate" 1 "95% CI") ///
           position(6) rows(1) size(small) region(lcolor(white))) ///
    note("{it:Notes:} This figure plots estimated coefficients from an event-study regression of log labor " ///
         "productivity on severe thermal shocks interacted with credit bureau (CB) adoption, using available " ///
         "survey waves relative to the reform. Following Schmidheiny and Siegloch (2023), we explicitly " ///
         "include the pre-adoption wave (t-1) in the estimation, while the reference category is the control " ///
         "group's baseline response. The coefficients measure the differential effect for treated countries " ///
         "at each specific wave: t-1 (pre-adoption), t0 (first post-adoption wave), and t+1 (subsequent wave). " ///
         "The vertical dashed line separates the pre-adoption wave from the post-adoption waves. " ///
         "Vertical caps represent 95% confidence intervals. All weighted specifications control for " ///
         "firm-level and country-level covariates, include country and year fixed effects, and " ///
         "cluster standard errors at the country level.", ///
         size(vsmall) span)

graph export "${figure}\figureA_event_study.png", replace width(3500) height(2500)
restore

*===========================================================================
* FIGURE C : JACKKNIFE
*===========================================================================

preserve

quietly reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
local beta_main = _b[cb_x_choc_sev]

levelsof country_name if treated_country == 1, local(treated_list)
local i = 0
foreach c of local treated_list {
    local i = `i' + 1
    quietly reghdfe ln_lprod_w choc_severe cb_reform cb_x_choc_sev ///
        $XZ [aw=_weight] if country_name != "`c'", ///
        absorb(country_name year) vce(cluster country_name)
    local b`i'   = _b[cb_x_choc_sev]
    local se`i'  = _se[cb_x_choc_sev]
    local lab`i' = "`c'"
}
local n_treated = `i'

clear
set obs `n_treated'
gen country = ""
gen beta    = .
gen ci_lo   = .
gen ci_hi   = .

forvalues i = 1/`n_treated' {
    replace country = "`lab`i''" in `i'
    replace beta    = `b`i''    in `i'
    replace ci_lo   = `b`i'' - 1.645*`se`i'' in `i'
    replace ci_hi   = `b`i'' + 1.645*`se`i'' in `i'
}

gsort -beta
gen rank = _n

di as result _n "=== Jackknife leave-one-country-out (baseline beta = " %6.3f `beta_main' ") ==="
list country beta ci_lo ci_hi, sep(0) noobs

label define country_lab 1 ""
forvalues i = 1/`n_treated' {
    local cname = country[`i']
    label define country_lab `i' "`cname'", modify
}
label values rank country_lab

twoway ///
    (rcap ci_lo ci_hi rank, ///
        horizontal lcolor(gs12) lwidth(thin)) ///
    (scatter rank beta, ///
        mcolor(navy) msymbol(D) msize(small) mlwidth(none)) ///
    , xline(`beta_main', ///
        lcolor(cranberry) lpattern(dash) lwidth(medium)) ///
    xline(0, lcolor(gs6) lwidth(thin) lpattern(solid)) ///
    ylabel(1/`n_treated', ///
        valuelabel angle(0) labsize(vsmall) nogrid noticks) ///
    xlabel(, nogrid labsize(vsmall) format(%3.1f)) ///
    ytitle("") ///
    xtitle("Estimated coefficient (Severe Thermal Shock X CB Adoption)", ///
           size(vsmall)) ///
    graphregion(color(white) margin(l+5 r+3 t+2 b+2)) ///
    bgcolor(white) ///
    plotregion(lcolor(gs14) lwidth(thin)) ///
    legend(order(2 "Leave-one-out" 1 "90% CI") ///
           position(6) rows(1) size(vsmall) ///
           region(lcolor(white)) symxsize(4)) ///
    note("{it:Notes:} This figure displays leave-one-treated country-out estimates of the triple-difference coefficient " ///
         "on the interaction between severe thermal shocks and credit bureau adoption. Each point represents the " ///
         "estimated coefficient when excluding one treated country from the sample. The vertical dashed line indicates " ///
         "the baseline estimate from the full sample (0.572). Horizontal bars represent 90% confidence intervals. " ///
         "Countries are sorted by coefficient magnitude. Standard errors are clustered at the country level.", ///
         size(vsmall) span justification(left))

graph export "${figure}\figureC_jackknife.png", ///
    replace width(3000) height(2500)

restore



*===========================================================================
* FORME FONCTIONNELLE + BINS
*===========================================================================

binscatter ln_lprod_w temp_anomaly, line(qfit) ///
    xtitle("Thermal shocks") ///
    ytitle("Log labor productivity") ///
    xline(1, lcolor(red) lpattern(dash)) ///
    graphregion(color(white)) bgcolor(white) ///
    note("", size(vsmall))
graph export "${figure}\figureA_binscatter.png", replace width(3000) height(2000)

eststo m_lin:  reghdfe ln_lprod_w temp_anomaly $XZ, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local forme      "Linear"

eststo m_quad: reghdfe ln_lprod_w temp_anomaly temp_sq $XZ, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local forme      "Quadratic"

eststo m_cub:  reghdfe ln_lprod_w temp_anomaly temp_sq temp_cu $XZ, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local forme      "Cubic"

eststo m_4:    reghdfe ln_lprod_w temp_anomaly temp_sq temp_cu temp_4 $XZ, ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local forme      "Degree 4"

quietly reghdfe ln_lprod_w temp_anomaly temp_sq $XZ, ///
    absorb(country_name year) vce(cluster country_name)

nlcom -_b[temp_anomaly] / (2 * _b[temp_sq])
local turning_point = r(estimate)
local turning_se    = r(se)

esttab m_lin m_quad m_cub m_4 ///
    using "${table}\table_functional_form.tex", replace ///
    label compress nonumbers ///
    keep(temp_anomaly temp_sq temp_cu temp_4) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    mtitles("Linear" "Quadratic" "Cubic" "Degree 4") ///
    mgroups("Log labor productivity", ///
            pattern(1 0 0 0) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE")) ///
    booktabs ///
    title("Functional form test") ///
    note("Turning point (quadratic): " %5.3f `turning_point' "C" ///
         "(SE = " %5.3f `turning_se' ", p = 0.056)." ///
         "Estimated via delta method (nlcom)." ///
         "SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

**--- Bins temperature (5 intervalles — reference = bin_low [0; 0.5C[)
eststo bins_1: reghdfe ln_lprod_w ///
    bin_neg bin_mid bin_high bin_very_high cb_reform ///
    cb_x_bin_neg cb_x_bin_mid cb_x_bin_high cb_x_bin_vh ///
    $XZ [aw=_weight], ///
    absorb(country_name year) vce(cluster country_name)
estadd local country_fe "Yes"
estadd local year_fe    "Yes"
estadd local ref        "Shock [0; 0.5C["


esttab bins_1 ///
    using "${table}\table_bins.tex", replace ///
    label compress nonumbers nogaps ///
    keep(bin_neg bin_mid bin_high bin_very_high ///
         cb_reform cb_x_bin_neg cb_x_bin_mid cb_x_bin_high cb_x_bin_vh) ///
    order(bin_neg bin_mid bin_high bin_very_high ///
          cb_reform cb_x_bin_neg cb_x_bin_mid cb_x_bin_high cb_x_bin_vh) ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    mtitles("(1)") ///
    mgroups("Log labor productivity", ///
            pattern(1) ///
            prefix(\multicolumn{@span}{c}{) suffix(}) ///
            span erepeat(\cmidrule(lr){@span})) ///
    stats(N r2 country_fe year_fe ref, fmt(%9.0f %9.3f) ///
          labels("Observations" "R-squared" "Country FE" "Year FE" "Reference")) ///
    booktabs ///
    title("Temperature bins analysis") ///
    note("Reference bin = Shock [0; 0.5C[." ///
         "CB Adoption x Shock [1.0; 1.5C[ tests the buffer effect" ///
         "at the main specification threshold (1C)." ///
         "SE clustered at country level. * p<0.1, ** p<0.05, *** p<0.01.")

twowayfeweights ln_lprod_w country_id year cb_reform, type(feTR)


*==============================================================
 * GRILLE DE SEUILS
*==============================================================*/

* 1. Construction des chocs
foreach p in 70 75 80 85 90 {
    capture drop choc_p`p'
    capture drop cb_x_p`p'
    centile temp_anomaly, centile(`p')
    gen choc_p`p' = (temp_anomaly > r(c_1)) if !missing(temp_anomaly)
    gen cb_x_p`p' = cb_reform * choc_p`p'
    label var choc_p`p' "Thermal shock (P`p')"
    label var cb_x_p`p' "Shock (P`p') x CB Adoption"
}

* 2. Estimations
eststo clear

foreach p in 70 75 80 85 90 {
    eststo s`p': reghdfe ln_lprod_w choc_p`p' cb_reform cb_x_p`p' $XZ [aw=_weight], absorb(country_name year) vce(cluster country_name)
    quietly sum choc_p`p'
    estadd scalar pct_treated = r(mean)*100
    estadd local country_fe "Yes"
    estadd local year_fe "Yes"
}

* 3. Export
esttab s70 s75 s80 s85 s90 using "${table}\grille_seuils.tex", replace ///
    keep(choc_p* cb_reform cb_x_p*) label booktabs compress nogaps ///
    b(3) se(3) star(* 0.1 ** 0.05 *** 0.01) ///
    mtitles("P70" "P75" "P80" "P85" "P90") ///
    stats(N pct_treated r2 country_fe year_fe, ///
          fmt(%9.0f %9.1f %9.3f %s %s) ///
          labels("Observations" "\%of Severe Heat " "R-squared" "Country FE" "Year FE")) ///
    title("Sensitivity to the threshold used to define the Severe thermal shock")

*===========================================================================
* FIN
*===========================================================================

log close