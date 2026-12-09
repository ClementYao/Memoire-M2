*===========================================================================
* wbes_traitement.do
* Nettoyage du WBES brut : filtre les 37 pays de l'etude, renomme les
* variables, construit les variables derivees et recode les codes de
* non-reponse. Script de "traitement" unique du pipeline.
*===========================================================================

* Utilise $raw/$dataout definis dans master.do

use "${raw}\WBES_raw.dta", clear

* -----------------------------------------------------------------------
* ETAPE 1 : Extraire le pays et l annee depuis la variable country
* (format : "Indonesia2023", "Kenya2018", "BosniaandHerzegovina2019"...)
* -----------------------------------------------------------------------

* Extraire l annee = les 4 derniers caracteres
gen wave = real(substr(country, -4, 4))
label variable wave "Annee de la vague WBES"

* Extraire le pays = tout sauf les 4 derniers caracteres
gen country_name = substr(country, 1, length(country) - 4)
label variable country_name "Pays"

* -----------------------------------------------------------------------
* ETAPE 2 : Filtrer sur les pays de l etude
* -----------------------------------------------------------------------

gen in_sample = 0

* Pays traites
replace in_sample = 1 if country_name == "Kenya"
replace in_sample = 1 if country_name == "Moldova"
replace in_sample = 1 if country_name == "Tajikistan"
replace in_sample = 1 if country_name == "Bosnia and Herzegovina"
replace in_sample = 1 if country_name == "Indonesia"
replace in_sample = 1 if country_name == "Jordan"
replace in_sample = 1 if country_name == "Malawi"
replace in_sample = 1 if country_name == "Philippines"
replace in_sample = 1 if country_name == "Lesotho"
replace in_sample = 1 if country_name == "Nigeria"
replace in_sample = 1 if strpos(country_name, "voire") > 0
replace in_sample = 1 if country_name == "Guatemala"
replace in_sample = 1 if country_name == "Togo"

* Pays temoins
replace in_sample = 1 if country_name == "Albania"
replace in_sample = 1 if country_name == "Belarus"
replace in_sample = 1 if country_name == "Cameroon"
replace in_sample = 1 if country_name == "Chad"
replace in_sample = 1 if country_name == "Lao PDR"
replace in_sample = 1 if country_name == "Lebanon"
replace in_sample = 1 if country_name == "Mongolia"
replace in_sample = 1 if country_name == "Montenegro"
replace in_sample = 1 if country_name == "Mozambique"
replace in_sample = 1 if country_name == "Sierra Leone"
replace in_sample = 1 if country_name == "West Bank And Gaza"
replace in_sample = 1 if country_name == "Afghanistan"
replace in_sample = 1 if country_name == "Bangladesh"
replace in_sample = 1 if country_name == "Burundi"
replace in_sample = 1 if country_name == "DRC"
replace in_sample = 1 if country_name == "Ethiopia"
replace in_sample = 1 if country_name == "Gambia"
replace in_sample = 1 if country_name == "Guinea"
replace in_sample = 1 if country_name == "Liberia"
replace in_sample = 1 if country_name == "Madagascar"
replace in_sample = 1 if country_name == "Mauritania"
replace in_sample = 1 if country_name == "Timor-Leste"
replace in_sample = 1 if country_name == "Tunisia"
replace in_sample = 1 if country_name == "Yemen"

keep if in_sample == 1
drop in_sample

* -----------------------------------------------------------------------
* ETAPE 3 : Garder les variables utiles
* -----------------------------------------------------------------------

keep ///
    idstd country_name wave strata size size_num stra_sector sector_MS ///
    isic_v4 wt wt_BR a3ax region ///
    b1 b2b b2c b4a b5 b6 b7 b7a b8 ///
    d2 d2_BR d2a1 d2a1_BR d3a d3b d3c n3 ///
    l1 l1_BR l2 l5 l6 ///
    n2a n2a_BR n2a1 n2b n2f ///
    n5a n5b n5c n5d ///
    k3a k3bc k3e k3f k3hd ///
    k4 k5a k5bc k5e k5f k5hdj ///
    k6 k7 k8 k8_BR k16 k16_BR k17 k20a1 ///
    k11 k15a k15b ///
    c6 c7 c9a c10 c11 c43 c44 c32 c32b c31 ///
    ge3 ge3a ge3_BR ge3a_BR ge7 ge7_BR ge8 ge8d ge8d_BR ///
    c30a c30b ///
    j30a j30b j30c j30e j30f k30 ///
    e11 e30 g30a h30 i30 l30a l30b d30a ///
    h1 h2 h5 ///
    l10 l9b f1 f2 j3 j6a n11

* -----------------------------------------------------------------------
* ETAPE 4 : Renommer les variables
* -----------------------------------------------------------------------

rename idstd            firm_id
rename size_num         employment
rename stra_sector      sector_str
rename sector_MS        sector_ms
rename wt               weight
rename wt_BR            weight_br

rename a3ax  city
rename region geo_region
label variable city       "Ville / localite de l entreprise"
label variable geo_region "Region geographique"

* Caracteristiques firme
rename b1   legal_status
rename b2b  foreign_own_pct
rename b2c  gov_own_pct
rename b4a  female_own_pct
rename b5   year_started
rename b6   employment_start
rename b7   manager_exp
rename b7a  female_manager
rename b8   quality_cert

* Ventes
rename d2       sales
rename d2_BR    sales_br
rename d2a1     sales_2yago
rename d2a1_BR  sales_2yago_br
rename d3a      domestic_sales_pct
rename d3b      indirect_export_pct
rename d3c      direct_export_pct
rename n3       sales_3yago

* Emploi
rename l1       perm_workers
rename l1_BR    perm_workers_br
rename l2       perm_workers_3yago
rename l5       female_workers
rename l6       temp_workers

* Salaires et couts
rename n2a      labor_cost
rename n2a_BR   labor_cost_br
rename n2a1     labor_cost_2yago
rename n2b      electricity_cost
rename n2f      fuel_cost

* Investissement
rename n5a  invest_equip
rename n5b  invest_land
rename n5c  invest_equip_prev
rename n5d  invest_land_prev
rename k4   fixed_asset_purchase

* Financement fonds de roulement
rename k3a    wk_internal_pct
rename k3bc   wk_bank_pct
rename k3e    wk_nonbank_pct
rename k3f    wk_supplier_pct
rename k3hd   wk_other_pct

* Financement actifs fixes
rename k5a    fa_internal_pct
rename k5bc   fa_bank_pct
rename k5e    fa_nonbank_pct
rename k5f    fa_supplier_pct
rename k5hdj  fa_other_pct

* Acces au credit
rename k6    has_bank_account
rename k7    has_overdraft
rename k8    has_loan_creditline
rename k8_BR has_loan_creditline_br
rename k16   applied_loan
rename k16_BR applied_loan_br
rename k17   reason_no_loan
rename k20a1 loan_outcome
rename k11   loan_value
rename k15a  collateral_value
rename k15b  nb_loans
rename k30   obst_finance

* Electricite et energie
rename c6    power_outage
rename c7    outage_freq
rename c9a   outage_loss_pct
rename c10   has_generator
rename c11   generator_share_pct
rename c43   has_solar
rename c44   solar_share_pct
rename c32   electricity_kwh
rename c32b  electricity_cost_monthly
rename c31   elec_connection_cost
rename c30a  obst_electricity
rename c30b  obst_telecom

* Chocs climatiques
rename ge3      weather_damage
rename ge3a     weather_damage_value
rename ge3_BR   weather_damage_br
rename ge3a_BR  weather_damage_value_br
rename ge7      co2_monitor
rename ge7_BR   co2_monitor_br
rename ge8      energy_mgmt
rename ge8d     energy_mgmt_d
rename ge8d_BR  energy_mgmt_br

* Obstacles
rename j30a  obst_taxrate
rename j30b  obst_taxadmin
rename j30c  obst_licenses
rename j30e  obst_political
rename j30f  obst_corruption
rename e11   informal_competition
rename e30   obst_informal
rename g30a  obst_land
rename h30   obst_courts
rename i30   obst_crime
rename l30a  obst_labor_reg
rename l30b  obst_educ_workforce
rename d30a  obst_transport

* Innovation et formation
rename h1   new_product
rename h2   new_product_market
rename h5   new_process
rename l10  formal_training
rename l9b  pct_highschool
rename f1   capacity_utilization
rename f2   hours_per_week
rename j3   tax_inspection
rename j6a  govt_contract
rename n11  effective_tax_rate


* -----------------------------------------------------------------------
* ETAPE 5 : Variables derivees
* -----------------------------------------------------------------------

* Combiner variables et versions _br
replace sales            = sales_br            if missing(sales)
replace sales_2yago      = sales_2yago_br       if missing(sales_2yago)
replace perm_workers     = perm_workers_br      if missing(perm_workers)
replace has_loan_creditline = has_loan_creditline_br if missing(has_loan_creditline)
replace applied_loan     = applied_loan_br      if missing(applied_loan)
replace labor_cost       = labor_cost_br        if missing(labor_cost)
replace weather_damage   = weather_damage_br    if missing(weather_damage)
replace weather_damage_value = weather_damage_value_br if missing(weather_damage_value)
replace co2_monitor      = co2_monitor_br       if missing(co2_monitor)
replace energy_mgmt      = energy_mgmt_br       if missing(energy_mgmt)

* Emploi total
gen employment_total = perm_workers + temp_workers if !missing(perm_workers)
replace employment_total = perm_workers if missing(temp_workers) & !missing(perm_workers)
label variable employment_total "Emploi total"

* Productivite du travail
gen labor_prod = sales / employment_total ///
    if employment_total > 0 & !missing(sales)
label variable labor_prod "Productivite du travail"

* Logs
gen ln_sales     = ln(sales)            if sales > 0            & !missing(sales)
gen ln_employ    = ln(employment_total) if employment_total > 0 & !missing(employment_total)
gen ln_lprod     = ln(labor_prod)       if labor_prod > 0       & !missing(labor_prod)
gen ln_lcost     = ln(labor_cost)       if labor_cost > 0       & !missing(labor_cost)
gen ln_elec_cost = ln(electricity_cost) if electricity_cost > 0 & !missing(electricity_cost)

gen invest_total = invest_equip + invest_land if !missing(invest_equip) & !missing(invest_land)
gen ln_invest    = ln(invest_total) if invest_total > 0 & !missing(invest_total)

label variable ln_sales     "Log ventes"
label variable ln_employ    "Log emploi total"
label variable ln_lprod     "Log productivite"
label variable ln_lcost     "Log cout du travail"
label variable ln_elec_cost "Log cout electricite"
label variable ln_invest    "Log investissement total"

* Croissances
gen employ_growth = (perm_workers - perm_workers_3yago) / perm_workers_3yago ///
    if perm_workers_3yago > 0 & !missing(perm_workers)
gen sales_growth  = (sales - sales_3yago) / sales_3yago ///
    if sales_3yago > 0 & !missing(sales)
label variable employ_growth "Croissance emploi 3 ans"
label variable sales_growth  "Croissance ventes 3 ans"

* Taille
gen small_firm  = (size == 1) if !missing(size)
gen medium_firm = (size == 2) if !missing(size)
gen large_firm  = (size == 3) if !missing(size)
label variable small_firm  "Petite firme (<20)"
label variable medium_firm "Moyenne firme (20-99)"
label variable large_firm  "Grande firme (100+)"

* Exportateur
gen exporter = (direct_export_pct > 0 | indirect_export_pct > 0) ///
    if !missing(direct_export_pct) | !missing(indirect_export_pct)
label variable exporter "Exportateur"

* Firme agee (>= 10 ans)
gen firm_age = wave - year_started if !missing(year_started) & year_started > 0
label variable firm_age "Age de la firme (annees)"

* -----------------------------------------------------------------------
* ETAPE 6 : Supprimer les variables _br devenues inutiles
* -----------------------------------------------------------------------

drop sales_br sales_2yago_br perm_workers_br has_loan_creditline_br ///
     applied_loan_br labor_cost_br weather_damage_br ///
     weather_damage_value_br co2_monitor_br energy_mgmt_br energy_mgmt_d

* -----------------------------------------------------------------------
* ETAPE 7 : Ordre final
* -----------------------------------------------------------------------

order firm_id country_name wave strata sector_str sector_ms isic_v4 ///
      weight weight_br city geo_region size small_firm medium_firm large_firm firm_age ///
      employment employment_total perm_workers perm_workers_3yago ///
      temp_workers female_workers employ_growth ///
      sales sales_3yago sales_2yago sales_growth ///
      labor_prod ln_sales ln_employ ln_lprod ///
      labor_cost ln_lcost electricity_cost ln_elec_cost fuel_cost ///
      invest_equip invest_land invest_total ln_invest fixed_asset_purchase ///
      wk_internal_pct wk_bank_pct wk_nonbank_pct wk_supplier_pct wk_other_pct ///
      fa_internal_pct fa_bank_pct fa_nonbank_pct fa_supplier_pct fa_other_pct ///
      has_bank_account has_overdraft has_loan_creditline applied_loan ///
      loan_outcome loan_value collateral_value nb_loans reason_no_loan obst_finance ///
      power_outage outage_freq outage_loss_pct ///
      has_generator generator_share_pct has_solar solar_share_pct ///
      electricity_kwh electricity_cost_monthly elec_connection_cost obst_electricity ///
      energy_mgmt co2_monitor weather_damage weather_damage_value ///
      legal_status year_started employment_start manager_exp female_manager ///
      quality_cert female_own_pct foreign_own_pct gov_own_pct ///
      domestic_sales_pct direct_export_pct indirect_export_pct exporter ///
      new_product new_product_market new_process ///
      formal_training pct_highschool capacity_utilization ///
      obst_taxrate obst_taxadmin obst_licenses obst_political obst_corruption ///
      obst_informal obst_land obst_courts obst_crime ///
      obst_labor_reg obst_educ_workforce obst_transport obst_telecom ///
      tax_inspection govt_contract effective_tax_rate

* -----------------------------------------------------------------------
* ETAPE 7bis : Nettoyage des codes de non-reponse WBES (-9/-8/-7)
* Deplace depuis Variables_building.do pour que tout le nettoyage/recodage
* des variables brutes WBES soit centralise dans ce seul script de
* traitement. Variables_building.do ne fait plus que construire des
* variables econometriques a partir de ces variables deja propres.
* -----------------------------------------------------------------------

* Obstacle electricite (0=aucun ... 4=severe)
replace obst_electricity = . if obst_electricity < 0
recode obst_electricity (-9=.) (-8=.) (-7=.), gen(obst_elec)
label variable obst_elec "Obstacle electricite (0=aucun, 4=severe)"

* Panne d'electricite (dummy)
recode power_outage (1=1) (2=0) (-9=.) (-8=.), gen(has_outage)
label variable has_outage "Firme affectee par pannes electricite (1=oui)"

* Generateur (dummy)
recode has_generator (1=1) (2=0) (-9=.) (-8=.), gen(generator)
label variable generator "Firme possede un generateur (1=oui)"

* Acces credit (dummy)
recode has_loan_creditline (1=1) (2=0) (-9=.) (-8=.), gen(loan)
label variable loan "Acces pret ou ligne de credit (1=oui)"

* Obstacle finance (0=aucun ... 4=severe)
recode obst_finance (-9=.) (-8=.) (-7=.), gen(obst_fin)
label variable obst_fin "Obstacle finance (0=aucun, 4=severe)"

* Dommage physique declare du a la meteo (dummy)
recode weather_damage (1=1) (2=0) (-9=.) (-8=.) (-7=.), gen(weather_damage_bin)
label variable weather_damage_bin "Dommage physique declare du a la meteo (1=oui)"

* Innovation / formation : nettoyage des codes -9 a -1 puis binarisation
foreach var of varlist new_product new_process formal_training quality_cert {
    replace `var' = . if inrange(`var', -9, -1)
    recode `var' (1=1) (2=0), gen(`var'_bin)
    label variable `var'_bin "`var' (1=oui, recode)"
}

* -----------------------------------------------------------------------
* ETAPE 8 : Sauvegarde
* -----------------------------------------------------------------------

compress
save "${dataout}\WBES_clean.dta", replace
