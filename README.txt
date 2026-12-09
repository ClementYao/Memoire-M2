==========================================================================
README -- Replication package
Thesis  : "Acces to finance and Firms Resilience to climate shock:Evidence from Credit Bureau Adoption in Developing Countries"
Author  : Clement Coffi YAO - M2 Economic Analysis, CERDI, UCA
==========================================================================

--------------------------------------------------------------------------
1. OVERVIEW
--------------------------------------------------------------------------

This package replicates all tables and figures in the thesis. It has
two stages:

  (A) GEOSPATIAL/CLIMATE PREPARATION in Python: geocoding of survey
      cities (Geonames) and extraction of ERA5 temperature by
      city-year (code\Python\).
  (B) ANALYSIS in Stata: cleaning, "credit bureau" country
      classification, merging, matching (PSM), variable construction,
      and all estimations/figures (code\Stata\, do-files 1 to 8,
      orchestrated by master.do).

Reconstruction tested on 22/08/2026 under StataNow 19.5: full
replication from the 6 files in data\raw\ only (data\clean\ empty at
the start), no errors, main result consistent with the thesis.

--------------------------------------------------------------------------
2. DATA AVAILABILITY AND PROVENANCE
--------------------------------------------------------------------------

2.1 WBES_raw.dta
    Content : harmonized dataset (Harmonized/Global Enterprise
              Surveys), all waves and all available countries. The
              37-country study sample is obtained by filtering in
              wbes_traitement.do (pipeline step 1), not at download
              time.
    Source  : World Bank Enterprise Surveys, harmonized dataset --
              www.enterprisesurveys.org
    Download date: 23/03/2026.
    Required citation: "World Bank Enterprise Surveys (www.enterprisesurveys.org)"

2.2 DoingBusiness_raw.dta
    Content : country-year panel, credit information depth index
              (creditinformationCoverPrivate).
    Source  : World Bank Doing Business, historical archive --
              archive.doingbusiness.org (program discontinued in 2021)
    Download date: 06/01/2026.
    Required citation: "World Bank, Doing Business"

2.3 Macro_WDI.dta
    Content : GDP growth, inflation, GDP per capita, private credit,
              by country-year.
    Source  : World Development Indicators --
              databank.worldbank.org/source/world-development-indicators
    Download date: 08/03/2026.
    Required citation: "World Bank, World Development Indicators"

2.4 Macro_WGI.dta
    Content : rule of law, control of corruption, regulatory quality,
              by country-year.
    Source  : Worldwide Governance Indicators --
              info.worldbank.org/governance/wgi
    Download date: 04/03/2026.
    Required citation: "Worldwide Governance Indicators"

2.5 WBES_temperature_1990_2025.csv
    Content : annual temperature by city (1990-2025).
    Source  : ERA5 (Copernicus Climate Data Store), Geonames geocoding
              -- see code\Python\geocoding_temperature.ipynb.
    Download date: 25/05/2026.
    Required citation: Hersbach, H. et al. (2020). "The ERA5 global
              reanalysis." Quarterly Journal of the Royal Meteorological
              Society, 146(730). Geocoding: "GeoNames (www.geonames.org)"

2.6 WBES_climate_shock_clean.dta
    Content : thermal shock by city-year, city name encoding
              corrected.
    Source  : derived from the previous file -- see
              code\Python\climate_encoding_fix.ipynb.
    Download date: 27/05/2026.

All data is freely accessible from its respective sources (open
World Bank / Copernicus licenses); none is subject to a
non-disclosure agreement.

IMPORTANT -- do not re-download Macro_WDI.dta / Macro_WGI.dta. The
World Bank revises its series over time; a new download measurably
weakened the main result in one test (shock x CB interaction: 0.572**
-> 0.445, p=0.051, significance threshold lost). Both files must
remain unchanged in data\raw\.

--------------------------------------------------------------------------
3. FOLDER STRUCTURE
--------------------------------------------------------------------------

Replication_Package_Clement_Coffi_YAO/
├── code/
│   ├── Python/
│   │   ├── geocoding_temperature.ipynb   city geocoding (Geonames)
│   │   │                                 + ERA5 temperature extraction
│   │   └── climate_encoding_fix.ipynb    fixes city name encoding
│   └── Stata/
│       ├── master.do                     orchestrator: paths,
│       │                                 packages, runs the 8 steps
│       ├── wbes_traitement.do            step 1 -- raw WBES cleaning
│       ├── Shock.do                      step 2 -- thermal shock
│       ├── cb_classification.do          step 3 -- treated/control classification
│       ├── Merge.do                      step 4 -- general merge + extrapolation
│       ├── build_macro_psm.do            step 5a -- rebuilds PSM dataset
│       ├── PSM.do                        step 5b -- kernel matching + balance test
│       ├── Variables_building.do         step 6 -- estimation variables
│       ├── Estimation.do                 step 7 -- regressions and figures
│       └── logs/                         Stata estimation log
│                                         (these_estimation.log)
├── data/
│   ├── raw/                              raw data, never modified by
│   │                                     the pipeline
│   └── clean/                            intermediate and final
│                                         .dta/.csv generated by the
│                                         pipeline (regenerated on
│                                         every run)
├── output/
│   ├── tables/                           .tex tables
│   └── figures/                          .png figures
└── README.txt

--------------------------------------------------------------------------
4. SOFTWARE AND REQUIREMENTS
--------------------------------------------------------------------------

Stata (tested under StataNow 19.5; compatible with Stata 16+).
  Required packages: wbopendata, psmatch2, reghdfe, ftools, estout,
  winsor2, boottest, twowayfeweights, binscatter.
  Automatically installed by master.do via "capture which" /
  "ssc install", no error if already present.

Python 3 with pandas, pyreadstat, requests, cdsapi, xarray -- only
  needed for the two notebooks in code\Python\ (an upstream step to
  the Stata pipeline, not re-run automatically).
  cdsapi requires a Copernicus CDS account configured locally
  (~/.cdsapirc); geocoding requires a free account on geonames.org.

--------------------------------------------------------------------------
5. REPRODUCING ALL RESULTS
--------------------------------------------------------------------------

The Stata pipeline reproduces all tables and figures in the thesis in
an automated ("push-button") way, with a single manual step:

  1. Copy the entire Replication_Package_Clement_Coffi_YAO\ folder
     (with data\raw\ populated).
  2. Open code\Stata\master.do and change ONE SINGLE LINE, near the
     top: global project "..." -> path to this
     Replication_Package_Clement_Coffi_YAO\ folder.
  3. In Stata:
       do "<path>\Replication_Package_Clement_Coffi_YAO\code\Stata\master.do"

All paths ($code, $raw, $dataout, $results, $table, $figure) are
derived from this single line, directly inside master.do -- no other
configuration file to edit. data\clean\ and output\ are fully
regenerated on every full run; only data\raw\ needs to exist
beforehand.

The two Python notebooks (code\Python\geocoding_temperature.ipynb,
code\Python\climate_encoding_fix.ipynb) are NOT called automatically
by master.do: they produce the last two files in data\raw\
(temperature / climate shock) upstream, and only need to be re-run if
one wants to rebuild these raw files from the geocoded coordinates
(a long operation: rate-limited API calls).

--------------------------------------------------------------------------
6. CODE FILES, IN EXECUTION ORDER
--------------------------------------------------------------------------

  --  code\Python\geocoding_temperature.ipynb
      Input : data\clean\WBES_clean.dta
      Output: data\raw\WBES_temperature_1990_2025.csv
      Role  : city geocoding (Geonames) + ERA5 temperature extraction

  --  code\Python\climate_encoding_fix.ipynb
      Input : output of the previous notebook
      Output: data\raw\WBES_climate_shock_clean.dta
      Role  : fixes city name encoding

  1.  code\Stata\wbes_traitement.do
      Input : data\raw\WBES_raw.dta
      Output: data\clean\WBES_clean.dta
      Role  : raw WBES cleaning, recoding of non-responses

  2.  code\Stata\Shock.do
      Input : data\raw\WBES_temperature_1990_2025.csv
      Output: data\clean\WBES_climate_shock.dta
      Role  : z-score, anomaly, and thermal shock indicators

  3.  code\Stata\cb_classification.do
      Input : data\raw\DoingBusiness_raw.dta
      Output: data\clean\CB_classification.dta
      Role  : treated/control classification (credit bureau),
              replicates Table A8

  4.  code\Stata\Merge.do
      Input : outputs 1-3 + data\raw\Macro_WDI.dta, Macro_WGI.dta
      Output: data\clean\WBES_2011_2025_Totale.dta
      Role  : general merge + 2021-2025 CB extrapolation

  5.  code\Stata\build_macro_psm.do + PSM.do
      Input : CB_classification.dta + macro data
      Output: data\clean\psm_weights_pays.dta
      Role  : propensity score matching (kernel, country level)

  6.  code\Stata\Variables_building.do
      Input : outputs 4-5
      Output: data\clean\Final_dataset.dta
      Role  : construction of estimation variables (outcomes,
              interactions, EFD)

  7.  code\Stata\Estimation.do
      Input : Final_dataset.dta
      Output: output\tables\*.tex, output\figures\*.png
      Role  : all regressions and figures

Each .do file has an Input/Output header block specifying its source
and target files.

--------------------------------------------------------------------------
7. TABLES / FIGURES <-> CODE CORRESPONDENCE
--------------------------------------------------------------------------

All lines below are found in code\Stata\Estimation.do; the line
number lets you locate the corresponding code directly.

  table1_stats_desc.tex          Descriptive statistics                L.21
  table3_main.tex                Main model (TWFE and DDD) --
                                  central result of the thesis          L.42
  table4_mechanisms.tex          Mechanisms                            L.80
  table_mechanism_control.tex    Robustness: DDD interaction with/
                                  without controlling for each
                                  mechanism variable                    L.157
  table6a_heterogeneite.tex      Heterogeneity (sector, firm size)     L.234
  table6b_efd.tex                Heterogeneity by external finance
                                  dependence (EFD)                      L.234
  table_stacked.tex              Stacked DiD                           L.320
  tableR_main.tex                Robustness (placebo, additional FE,
                                  wild bootstrap, alternative outcome)  L.383
  tableR_aet.tex                 Average Equivalent Temperature        L.383
  (not exported to .tex)         Geographic selection bias
                                  (thesis Section 3.2.1)                L.527
  figureA_event_study.png        Event study                           L.575
  figureC_jackknife.png          Jackknife                             L.642
  table_functional_form.tex /
  figureA_binscatter.png         Functional form                       L.727
  table_bins.tex                 Effects by temperature bin            L.727
  grille_seuils.tex              Sensitivity grid for the severe
                                  shock threshold                       L.828
  balance_test.tex /
  common_support.png             PSM balance test                      PSM.do (whole file)

--------------------------------------------------------------------------
8. EXPLORATORY TESTS (visible in the log, no .tex table)
--------------------------------------------------------------------------

These tests print to code\Stata\logs\these_estimation.log but do not
produce a separate .tex file -- they are robustness/diagnostic checks,
not results meant to be cited as-is in the thesis.

  L.121  Selection test on missing values of ln_energy_intensity:
         ttest comparing ln_lprod_w, ln_employ, ln_age, and exporter
         between firms with and without energy intensity data (22.7%
         missing). Checks whether the missingness is random or
         correlated with firm characteristics.

  L.293  Test A: level and dispersion (mean, standard deviation) of
         ln_lprod_w by firm size group (small/medium/large) --
         checks whether the heterogeneity by size (table6a) comes
         from a floor effect or a difference in noise between groups.

  L.296  Test B: direct effect of weather_damage_bin (self-reported
         physical damage due to weather) on ln_lprod_w, alongside
         choc_severe -- checks whether an alternative shock measure
         (self-reported rather than ERA5-based) points in the same
         direction as the main result.
