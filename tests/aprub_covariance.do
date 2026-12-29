* Independent synthetic covariance checks; run in a fresh output directory.
version 16.1
clear all
set more off
set linesize 255
args source_root
if "`source_root'" == "" local source_root "."
capture adopath - SITE
capture adopath - PERSONAL
capture adopath - PLUS
capture adopath - OLDPLACE
adopath ++ "`source_root'"
log using "aprub_covariance.log.txt", text
which aprub
which persuasio
global JPE_COVARIANCE_CASES 0

program define check_scalar_variance
    syntax varlist(min=3 max=3) [if] [in], LABEL(string)
    marksample selected
    gettoken y remaining : varlist
    gettoken t z : remaining
    tempvar aa bb influence square expected_sample
    gen double `aa' = `y'*`t'+1-`t'
    gen double `bb' = `y'*(1-`t')
    gen byte `expected_sample' = `selected'
    tempname a1 b0 n1 n0 theta variance saved_b saved_v saved_table
    quietly summarize `aa' if `selected' & `z' == 1, meanonly
    scalar `a1' = r(mean)
    scalar `n1' = r(N)
    quietly summarize `bb' if `selected' & `z' == 0, meanonly
    scalar `b0' = r(mean)
    scalar `n0' = r(N)
    scalar `theta' = (`a1'-`b0')/(1-`b0')
    * Independent observation-level empirical influence calculation:
    * these contributions are IF/n, not group sample variances.
    gen double `influence' = cond(`z' == 1, ///
        (`aa'-`a1')/(`n1'*(1-`b0')), ///
        (`a1'-1)*(`bb'-`b0')/(`n0'*(1-`b0')^2)) if `selected'
    gen double `square' = `influence'^2
    quietly summarize `square' if `selected', meanonly
    scalar `variance' = (`n0'+`n1')/(`n0'+`n1'-1)*r(sum)
    aprub `y' `t' `z' if `selected'
    matrix `saved_b' = e(b)
    matrix `saved_v' = e(V)
    * r(table) is not a documented aprub return; obtain it by explicit replay.
    ereturn display, nopv
    matrix `saved_table' = r(table)
    assert e(N) == `n0'+`n1'
    assert e(sample) == `expected_sample'
    assert abs(e(ub_coef)-`theta') < 1e-12
    assert abs(`saved_v'[1,1]-`variance') < 1e-12*max(1,`variance')
    assert `saved_b'[1,1] == e(ub_coef)
    assert "`: colnames `saved_b''" == "upper_bound"
    if `variance' > 0 {
        assert !missing(e(ub_se))
        assert abs(e(ub_se)^2-`saved_v'[1,1]) < 1e-12*max(1,`variance')
        assert abs(`saved_table'[2,1]-e(ub_se)) < 1e-12*max(1,e(ub_se))
    }
    else {
        assert `saved_v'[1,1] == 0
        assert missing(e(ub_se))
    }
    display "SYNTHETIC=`label' N0=" %12.0f `n0' " N1=" %12.0f `n1' ///
        " POINT=" %21.15g e(ub_coef) " VAR=" %21.15g `saved_v'[1,1]
    global JPE_COVARIANCE_CASES = $JPE_COVARIANCE_CASES + 1
end

* Every Y/T cell has support in each group; no Table 2 one-sided restriction.
forvalues k = 1/64 {
    clear
    set obs 8
    generate byte z = _n > 4
    generate byte y = mod(_n-1,4) > 1
    generate byte t = mod(_n-1,2)
    generate long count = 1 + mod(`k'*(2*_n+1)+_n^2,17) + floor(`k'/17)*(1+mod(_n,3))
    expand count
    drop count
    check_scalar_variance y t z, label(generic_`k')
}

* Sample filtering and missingness preserve the command's marksample semantics.
generate long original_row = _n
generate byte block = mod(_n,2)
replace y = .a in 1
replace t = . in 2
replace z = .z in 3
check_scalar_variance y t z if original_row > 4 in 1/60, label(if_in_missing)
bysort block: aprub y t z
display "BY_CALLS_PASS"

* Singleton group: Q=0, not missing r(Var) multiplied by zero.
clear
set obs 9
generate byte z = _n == 9
generate byte y = mod(_n,2)
generate byte t = mod(floor((_n-1)/2),2)
replace y = 0 in 9
replace t = 1 in 9
check_scalar_variance y t z, label(singleton_group)

* Small positive denominator: no tolerance, clipping or forced failure.
clear
set obs 2004
generate byte z = _n > 2000
generate byte y = 1
replace y = 0 in 1
replace y = 0 in 2001/2002
generate byte t = 0
replace t = 1 in 2001/2004
check_scalar_variance y t z, label(small_denominator)

* Genuine zero estimated variance at theta=1 remains explicitly qualified.
clear
set obs 16
generate byte z = _n > 8
generate byte y = mod(_n,2)
generate byte t = mod(floor((_n-1)/2),2)
replace t = 0 if z == 1
check_scalar_variance y t z, label(genuine_zero_variance)
matrix zero_v = e(V)
assert e(ub_coef) == 1 & zero_v[1,1] == 0 & missing(e(ub_se))
capture noisily aprub y t z if z == 0
local absent_rc = _rc
assert `absent_rc' == 2000
assert missing(e(ub_coef)) & missing(e(ub_se))
capture noisily aprub y t z if 0
local empty_rc = _rc
assert `empty_rc' == 2000
assert missing(e(ub_coef)) & missing(e(ub_se))

* b=1 makes the endpoint formula undefined; no invented boundary value.
replace y = 1 if z == 0
replace t = 0 if z == 0
replace t = 1 in 9
capture noisily aprub y t z
local denominator_rc = _rc
assert `denominator_rc' == 498
assert missing(e(ub_coef)) & missing(e(ub_se))
display "DOMAIN_GUARDS_PASS ABSENT_RC=`absent_rc' EMPTY_RC=`empty_rc' DENOMINATOR_RC=`denominator_rc'"
display "SYNTHETIC_CASES=" $JPE_COVARIANCE_CASES
display "APRUB_COVARIANCE_TESTS_COMPLETE"
log close
