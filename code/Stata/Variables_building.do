*===========================================================================
* data_construc.do
* Construction des variables + sauvegarde base finale

*===========================================================================



use "${dataout}\WBES_2011_2025_Totale.dta", clear

*--- Fusionner les poids PSM (kernel, pays) -
merge m:1 country_name using "${dataout}\psm_weights_pays.dta"
keep if _merge == 3
drop _merge



*--- Variables dependantes
winsor2 ln_lprod,      cuts(1 99) suffix(_w)
winsor2 ln_sales,      cuts(1 99) suffix(_w)

*---------------------------------------------------------------------------
* Extrapolation des series pour 2025 
*---------------------------------------------------------------------------
encode country_name, gen(country_id)

keep if !missing(ln_lprod_w) | year == 2025

foreach v in d_gdp_growth d_inflation d_ln_gdp_pc {
    gen `v'_pred = .
    quietly levelsof country_id, local(countries)
    foreach c of local countries {
        quietly capture regress `v' year if country_id == `c'
        if _rc == 0 & e(N) >= 3 {
            quietly replace `v'_pred = _b[_cons] + _b[year]*2025 ///
                if country_id == `c' & year == 2025 & missing(`v')
        }
    }
    replace `v' = `v'_pred if missing(`v') & year == 2025
    drop `v'_pred
}

* Fixe l'echantillon d'estimation : ln_lprod_w (l'outcome principal) doit
* etre non manquant.
drop if missing(ln_lprod_w)

*--- Efficacite energetique
gen energy_intensity = electricity_cost / exp(ln_sales) ///
    if electricity_cost > 0 & !missing(ln_sales)
gen ln_energy_intensity = log(energy_intensity) if energy_intensity > 0


*--- Choc climatique
egen temp_anom_std = std(temp_anomaly)
gen choc_severe = (temp_anomaly >= 1) if !missing(temp_anomaly)

*--- Financement
gen cb_reform = did_treatment
* did_treatment et post_treatment conserves (non utilises comme regresseurs
* dans Estimation.do, mais gardes sur demande pour reference/verification)
* loan / obst_fin : deja construits dans wbes_traitement.do

*--- Interactions centrales
gen cb_x_choc_sev   = cb_reform * choc_severe
gen cb_x_clim_std   = cb_reform * temp_anom_std
gen cb_x_choc_loan  = cb_reform * choc_severe

*--- Controles firme
gen ln_age  = log(firm_age) if firm_age > 0
gen manuf   = (sector_ms == "Manufacturing")
gen foreign = (foreign_own_pct >= 50) if !missing(foreign_own_pct)
gen gov_own = (gov_own_pct >= 50)     if !missing(gov_own_pct)
gen small   = (size == 1)
gen middle  = (size == 2)
gen large   = (size == 3)

*--- Interactions taille
gen middle_x_choc    = middle * choc_severe
gen middle_x_cb_choc = middle * cb_x_choc_sev
gen large_x_choc     = large  * choc_severe
gen large_x_cb_choc  = large  * cb_x_choc_sev

*--- Innovation : new_product_bin, new_process_bin, formal_training_bin,
*    quality_cert_bin deja construits dans wbes_traitement.do

*--- Identifiants
* country_id deja cree plus haut (bloc extrapolation WDI 2025)

*--- Polynomes temperature (forme fonctionnelle)
gen temp_sq = temp_anomaly^2
gen temp_cu = temp_anomaly^3
gen temp_4  = temp_anomaly^4

*--- Anciens bins temperature (5 intervalles)
gen bin_neg       = (temp_anomaly < 0)                         if !missing(temp_anomaly)
gen bin_low       = (temp_anomaly >= 0   & temp_anomaly < 0.5) if !missing(temp_anomaly)
gen bin_mid       = (temp_anomaly >= 0.5 & temp_anomaly < 1.0) if !missing(temp_anomaly)
gen bin_high      = (temp_anomaly >= 1.0 & temp_anomaly < 1.5) if !missing(temp_anomaly)
gen bin_very_high = (temp_anomaly >= 1.5)                      if !missing(temp_anomaly)
gen cb_x_bin_neg  = cb_reform * bin_neg
gen cb_x_bin_mid  = cb_reform * bin_mid
gen cb_x_bin_high = cb_reform * bin_high
gen cb_x_bin_vh   = cb_reform * bin_very_high


*===========================================================================
* EFD RAJAN & ZINGALES (1998)
* Source     : RAjan et al (1998) — variable RZ, ISIC Rev.2 à 4 chiffres
*             
* Etape 1    : Table ONU ISIC Rev.2 (4 chiffres) -> ISIC Rev.3.1 (4 chiffres) sur les classes
* Etape 2    : Table ONU ISIC Rev.3.1 -> ISIC Rev.4 (2 chiffres)
* Agrégation : Moyenne simple des valeurs RZ par code ISIC Rev.4

*===========================================================================

cap drop efd_rz
gen efd_rz = .
label var efd_rz "EFD"

replace efd_rz =  0.140 if isic_v4 == 10  // Food products    <- RZ 311
replace efd_rz =  0.080 if isic_v4 == 11  // Beverages        <- RZ 313
replace efd_rz = -0.450 if isic_v4 == 12  // Tobacco          <- RZ 314
replace efd_rz =  0.155 if isic_v4 == 13  // Textiles         <- RZ 321 + 3211
replace efd_rz =  0.030 if isic_v4 == 14  // Wearing apparel  <- RZ 322
replace efd_rz = -0.110 if isic_v4 == 15  // Leather          <- RZ 323 + 324
replace efd_rz =  0.280 if isic_v4 == 16  // Wood             <- RZ 331
replace efd_rz =  0.165 if isic_v4 == 17  // Paper            <- RZ 341 + 3411
replace efd_rz =  0.200 if isic_v4 == 18  // Printing         <- RZ 342
replace efd_rz =  0.185 if isic_v4 == 19  // Petroleum        <- RZ 353 + 354
replace efd_rz =  0.210 if isic_v4 == 20  // Chemicals        <- RZ 3511+3513+352
replace efd_rz =  1.490 if isic_v4 == 21  // Pharma           <- RZ 3522
replace efd_rz =  0.685 if isic_v4 == 22  // Rubber/plastics  <- RZ 355 + 356
replace efd_rz =  0.147 if isic_v4 == 23  // Non-metallic     <- RZ 361+362+369
replace efd_rz =  0.050 if isic_v4 == 24  // Basic metals     <- RZ 371 + 372
replace efd_rz =  0.240 if isic_v4 == 25  // Fabricated metal <- RZ 381
replace efd_rz =  1.050 if isic_v4 == 26  // Electronics      <- RZ 3825 + 3832
replace efd_rz =  0.770 if isic_v4 == 27  // Electrical       <- RZ 383
replace efd_rz =  0.450 if isic_v4 == 28  // Machinery        <- RZ 382
replace efd_rz =  0.390 if isic_v4 == 29  // Motor vehicles   <- RZ 3843
replace efd_rz =  0.385 if isic_v4 == 30  // Other transport  <- RZ 384 + 3841
replace efd_rz =  0.240 if isic_v4 == 31  // Furniture        <- RZ 332
replace efd_rz =  0.715 if isic_v4 == 32  // Other manuf.     <- RZ 390 + 385
replace efd_rz =  0.323 if isic_v4 == 58 & sector_ms == "Manufacturing"
* isic_v4 == 33 : non couvert par RZ (1998)
replace efd_rz = 0.450 if isic_v4 == 33  // Repair of machinery <- RZ 382 (Machinery)


*--- EFD Rajan-Zingales : interaction triple et ses termes d'ordre inferieur
gen choc_x_efd  = choc_severe * efd_rz
gen cb_x_efd    = cb_reform * efd_rz
gen ddd_efd     = cb_reform * choc_severe * efd_rz

*--- Manufacturing strict (ISIC 10-33)
gen manuf_strict = (isic_v4 >= 10 & isic_v4 <= 33) if !missing(isic_v4)

*--- time_to_treat_wave (par rang de vague unique pays)
preserve
keep country_name year treatment_year treated_country
duplicates drop country_name year, force
sort country_name year

bysort country_name (year): gen wave_num = _n
gen treat_wave = wave_num if year >= treatment_year & treated_country == 1
bysort country_name: egen first_treat_wave = min(treat_wave)
gen time_to_treat_wave = wave_num - first_treat_wave if treated_country == 1

keep country_name year time_to_treat_wave
tempfile wave_tt
save `wave_tt'
restore

merge m:1 country_name year using `wave_tt', nogen

*--- Bins event study (construits apres time_to_treat_wave)

gen bin_pre_w   = (time_to_treat_wave == -1) if treated_country == 1
replace bin_pre_w   = 0 if treated_country == 0
gen bin_post1_w = (time_to_treat_wave ==  0) if treated_country == 1
replace bin_post1_w = 0 if treated_country == 0
gen bin_post2_w = (time_to_treat_wave ==  1) if treated_country == 1
replace bin_post2_w = 0 if treated_country == 0

gen bin_pre_wx   = bin_pre_w   * choc_severe
gen bin_post1_wx = bin_post1_w * choc_severe
gen bin_post2_wx = bin_post2_w * choc_severe

*-----------------------------------------------------------------------
* Labels variables
*-----------------------------------------------------------------------

* Outcomes
label var ln_lprod_w          "Log labor productivity"
label var ln_sales_w          "Log sales"

* Choc climatique
label var temp_anomaly        "Thermal Shock"
label var temp_anom_std       "Thermal shock"
label var choc_severe         "Severe thermal shock"

* CB Adoption
label var cb_reform           "CB Adoption"
label var cb_x_choc_sev       "Severe thermal shock x CB Adoption"
label var cb_x_clim_std       "Thermal shock x CB Adoption"

* Controles firme
label var ln_employ           "Firm size (log)"
label var ln_age              "Firm age "
label var exporter            "Exporter"
label var foreign             "Foreign owned"
label var gov_own             "Government owned"
label var formal_training     "Formal training"
label var small               "Small"
label var middle              "Medium"
label var large               "Large"

* Controles macro
label var d_gdp_growth        "GDP growth (FD)"
label var d_inflation         "Inflation (FD)"
label var d_ln_gdp_pc         "Log GDP per capita (FD)"
label var rule_of_law         "Rule of law"
label var control_corruption  "Control of corruption"
label var regulatory_quality  "Regulatory quality"

* Mecanismes
label var loan                "Access to credit"
label var obst_fin            "Financial obstacle"
label var obst_elec           "Electricity obstacle"
label var generator           "Generator ownership"
label var ln_energy_intensity "Log energy intensity"
label var new_product_bin     "New product"
label var new_process_bin     "New process"

label var cb_x_choc_loan      "Severe thermal shock x CB Adoption"

label var time_to_treat_wave  "Survey wave relative to treatment"

label var temp_sq "Thermal shock\$^{2}\$"
label var temp_cu "Thermal shock\$^{3}\$"
label var temp_4  "Thermal shock\$^{4}\$"

* Anciens bins (5 intervalles)
label var bin_neg             "Shock < 0C"
label var bin_low             "Shock [0; 0.5C["
label var bin_mid             "Shock [0.5; 1.0C["
label var bin_high            "Shock [1.0; 1.5C["
label var bin_very_high       "Shock >= 1.5C"
label var cb_x_bin_neg        "CB Adoption x Shock < 0C"
label var cb_x_bin_mid        "CB Adoption x Shock [0.5; 1.0C["
label var cb_x_bin_high       "CB Adoption x Shock [1.0; 1.5C["
label var cb_x_bin_vh         "CB Adoption x Shock >= 1.5C"

* EFD
label var efd_rz              "EFD (Rajan-Zingales 1998)"
label var choc_x_efd          "Severe thermal shock x EFD"
label var cb_x_efd            "CB Adoption x EFD"
label var ddd_efd             "Severe thermal shock x CB Adoption x EFD"
label var manuf_strict        "Manufacturing (ISIC 10-33)"

* Bins event study
label var bin_pre_wx          "CB Adoption x Shock (pre-adoption wave)"
label var bin_post1_wx        "CB Adoption x Shock (first post-adoption wave)"
label var bin_post2_wx        "CB Adoption x Shock (second post-adoption wave)"

save "${dataout}\Final_dataset.dta", replace