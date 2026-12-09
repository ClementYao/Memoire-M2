*===========================================================================
* PSM — Kernel
*===========================================================================

use "$dataout\Macro_psm.dta", replace

*-----------------------------------------------------------------------
* Covariables pré-traitement (moyenne 3 ans)
*-----------------------------------------------------------------------
gen byte pre_window = 0
replace  pre_window = 1 if treat == 1 ///
    & year >= reform_year - 3 & year <= reform_year - 1
replace  pre_window = 1 if treat == 0 ///
    & year >= 2013 & year <= 2015

foreach v of varlist gdp_growth ln_gdp_pc regulatory_quality {
    bysort countrycode: egen pre_`v' = mean(cond(pre_window == 1, `v', .))
}

bysort countrycode: keep if _n == 1

*-----------------------------------------------------------------------
* Probit + PSM Kernel Epanechnikov 
*-----------------------------------------------------------------------
probit treat pre_gdp_growth pre_ln_gdp_pc pre_regulatory_quality
predict pscore, pr

psmatch2 treat pre_gdp_growth pre_ln_gdp_pc pre_regulatory_quality, ///
    kernel kerneltype(epan) bwidth(0.5)

*-----------------------------------------------------------------------
* Tableau de balance — Export LaTeX
*-----------------------------------------------------------------------

foreach v in pre_gdp_growth pre_ln_gdp_pc pre_regulatory_quality {

    * Unmatched
    quietly sum `v' if treat == 1
    local m1u     = r(mean)
    local m1u_`v' = string(`m1u', "%9.3f")
    quietly sum `v' if treat == 0
    local m0u     = r(mean)
    local m0u_`v' = string(`m0u', "%9.3f")
    quietly ttest `v', by(treat)
    local pu      = r(p)
    local su      = cond(`pu' < 0.01, "***", cond(`pu' < 0.05, "**", cond(`pu' < 0.10, "*", "")))
    local diffu_`v' = string(`m1u' - `m0u', "%9.3f") + "`su'"

    * Matched — moyennes
    quietly sum `v' if treat == 1
    local m1m     = r(mean)
    local m1m_`v' = string(`m1m', "%9.3f")
    local s1m     = r(sd)
    local n1m     = r(N)
    quietly sum `v' [aw=_weight] if treat == 0 & !missing(_weight)
    local m0m     = r(mean)
    local m0m_`v' = string(`m0m', "%9.3f")
    quietly sum `v' if treat == 0 & !missing(_weight)
    local s0m     = r(sd)
    local n0m     = r(N)

    * Diff matched (Reform - Control) — t-stat manuel car moyenne controle ponderee
    local tstat   = (`m1m' - `m0m') / sqrt(`s1m'^2/`n1m' + `s0m'^2/`n0m')
    local df      = `n1m' + `n0m' - 2
    local pm      = 2 * ttail(`df', abs(`tstat'))
    local sm      = cond(`pm' < 0.01, "***", cond(`pm' < 0.05, "**", cond(`pm' < 0.10, "*", "")))
    local diffm_`v' = string(`m1m' - `m0m', "%9.3f") + "`sm'"
}


* Tables LaTeX
file open tex using "${table}\balance_test.tex", write replace
#delimit ;
file write tex
"\begin{table}[htbp]\centering
\caption{Balancing tests of matched samples}\label{tab:balance}
\begin{tabular}{lcccccc}\toprule
 & \multicolumn{3}{c}{(1) Unmatched} & \multicolumn{3}{c}{(2) Matched} \\
\cmidrule(lr){2-4}\cmidrule(lr){5-7}
Variables & Reform & Control & Diff & Reform & Control & Diff \\\midrule
GDP growth & `m1u_pre_gdp_growth' & `m0u_pre_gdp_growth' & `diffu_pre_gdp_growth' & `m1m_pre_gdp_growth' & `m0m_pre_gdp_growth' & `diffm_pre_gdp_growth' \\
Log GDP per capita & `m1u_pre_ln_gdp_pc' & `m0u_pre_ln_gdp_pc' & `diffu_pre_ln_gdp_pc' & `m1m_pre_ln_gdp_pc' & `m0m_pre_ln_gdp_pc' & `diffm_pre_ln_gdp_pc' \\
Regulatory quality & `m1u_pre_regulatory_quality' & `m0u_pre_regulatory_quality' & `diffu_pre_regulatory_quality' & `m1m_pre_regulatory_quality' & `m0m_pre_regulatory_quality' & `diffm_pre_regulatory_quality' \\\midrule
\multicolumn{7}{l}{\footnotesize * \$p<0.10\$, ** \$p<0.05\$, *** \$p<0.01\$. Matched means weighted by Kernel.}\\
\bottomrule\end{tabular}\end{table}" _n ;
#delimit cr
file close tex

*-----------------------------------------------------------------------
* Sauvegarde des poids
*-----------------------------------------------------------------------
keep countrycode country_name treat pscore _weight reform_year
save "$dataout\psm_weights_pays.dta", replace

*-----------------------------------------------------------------------
* Graphique Common Support
*-----------------------------------------------------------------------
kdensity pscore if treat == 1, generate(x1 d1) nograph
kdensity pscore if treat == 0, generate(x0 d0) nograph
kdensity pscore if treat == 1, generate(x1m d1m) nograph
kdensity pscore [aw=_weight] if treat == 0 & !missing(_weight), ///
    generate(x0m d0m) nograph

twoway ///
    (line d1 x1, lcolor(orange) lwidth(medium)) ///
    (line d0 x0, lcolor(navy) lwidth(medium) lpattern(dash)), ///
    legend(label(1 "Reform Countries") label(2 "Control Countries") ///
           pos(1) ring(0) size(small)) ///
    title("Unmatched sample", size(medium)) ///
    xtitle("Propensity scores") ytitle("Kernel density") ///
    xlabel(0(0.2)1) name(g_avant, replace)

twoway ///
    (line d1m x1m, lcolor(orange) lwidth(medium)) ///
    (line d0m x0m, lcolor(navy) lwidth(medium) lpattern(dash)), ///
    legend(label(1 "Reform Countries") label(2 "Control Countries") ///
           pos(1) ring(0) size(small)) ///
    title("Matched sample", size(medium)) ///
    xtitle("Propensity scores") ytitle("Kernel density") ///
    xlabel(0(0.2)1) name(g_apres, replace)

graph combine g_avant g_apres, ///
    title("", size(medium)) ///
    cols(2) xsize(10) ysize(4)


graph export "${figure}\common_support.png", replace width(1600)
drop x1 d1 x0 d0 x1m d1m x0m d0m