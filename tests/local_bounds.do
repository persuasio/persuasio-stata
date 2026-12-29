* Deterministic synthetic tests: no empirical data, regressions or bootstrap.
version 16.1
clear all
set more off
set linesize 255
args source_root
if "`source_root'" == "" local source_root "."
confirm file "`source_root'/calc4persuasio.ado"
capture adopath - SITE
capture adopath - PERSONAL
capture adopath - PLUS
capture adopath - OLDPLACE
adopath ++ "`source_root'"
log using "local_bounds.log.txt", text
display "STATA_VERSION=" c(stata_version)
display "STATA_BUILD=" c(born_date)
which calc4persuasio
which persuasio
global JPE_SUMMARY_VALID_CASES 0
global JPE_SUMMARY_INVALID_CASES 0

program define check_summary
    syntax anything, APRLB(real) APRUB(real) LPRLB(real) LPRUB(real) ///
        STATUS(string) ATTAINED(integer)
    gettoken label invocation : anything
    display "VALID_CASE_BEGIN=`label'"
    calc4persuasio `invocation'
    assert abs(r(apr_lb) - `aprlb') < 1e-12
    assert abs(r(apr_ub) - `aprub') < 1e-12
    assert abs(r(lpr_lb) - `lprlb') < 1e-12
    assert abs(r(lpr_ub) - `lprub') < 1e-12
    assert r(apr_ub_attained) == `attained'
    assert "`r(lpr_status)'" == "`status'"
    assert r(lpr_lb) <= r(lpr_ub)
    assert r(apr_lb) <= r(apr_ub)
    tempname saved
    matrix `saved' = (r(apr_lb), r(apr_ub), r(lpr_lb), r(lpr_ub), r(apr_ub_attained))
    persuasio calc `invocation'
    assert r(apr_lb) == `saved'[1,1]
    assert r(apr_ub) == `saved'[1,2]
    assert r(lpr_lb) == `saved'[1,3]
    assert r(lpr_ub) == `saved'[1,4]
    assert r(apr_ub_attained) == `saved'[1,5]
    assert "`r(lpr_status)'" == "`status'"
    display "RETURNED_ENDPOINTS=" %21.17g r(apr_lb) " " ///
        %21.17g r(apr_ub) " " %21.17g r(lpr_lb) " " %21.17g r(lpr_ub)
    display "LPR_STATUS=`r(lpr_status)'"
    display "APR_UB_ATTAINED=" r(apr_ub_attained)
    display "VALID_CASE_END=`label'"
    global JPE_SUMMARY_VALID_CASES = $JPE_SUMMARY_VALID_CASES + 1
end

program define check_invalid
    syntax anything
    gettoken label invocation : anything
    display "INVALID_CASE_BEGIN=`label'"
    quietly calc4persuasio .711 .660 .737 0
    capture noisily calc4persuasio `invocation'
    local direct_rc = _rc
    assert `direct_rc' == 198
    assert missing(r(lpr_ub)) & missing(r(apr_ub))
    assert "`r(lpr_status)'" == ""
    quietly persuasio calc .711 .660 .737 0
    capture noisily persuasio calc `invocation'
    local wrapper_rc = _rc
    assert `wrapper_rc' == 198
    assert missing(r(lpr_ub)) & missing(r(apr_ub))
    assert "`r(lpr_status)'" == ""
    display "DIRECT_RC=`direct_rc' WRAPPER_RC=`wrapper_rc'"
    display "INVALID_CASE_END=`label'"
    global JPE_SUMMARY_INVALID_CASES = $JPE_SUMMARY_INVALID_CASES + 1
end

* Both APIs must work with no observations and no empirical dataset loaded.
assert _N == 0
capture noisily persuasio calc .711 .660 .737 0
local empty_wrapper_rc = _rc
display "EMPTY_WRAPPER_RC=`empty_wrapper_rc'"
assert `empty_wrapper_rc' == 0
assert _N == 0

check_summary green_gerber .711 .660 .737 0, aprlb(.15) aprub(.923529411764706) ///
    lprlb(.150) lprub(.6623376623376623) status(defined) attained(1)
check_summary gentzkow .455 .435 .800 0, aprlb(.0353982300884956) ///
    aprub(.3893805309734513) lprlb(.0353982300884956) ///
    lprub(.0547945205479452) status(defined) attained(1)
check_summary washington_post .490 .410 .940 0, aprlb(.1355932203389831) ///
    aprub(.2372881355932203) lprlb(.1355932203389831) ///
    lprub(.1509433962264151) status(defined) attained(1)
check_summary upper_one .600 .300 .700 .200, aprlb(.4285714285714286) ///
    aprub(.8888888888888889) lprlb(.6) lprub(1) status(defined) attained(1)
check_summary negative_c_minus_p0 .7 .6 .6 .2, aprlb(.25) aprub(1) ///
    lprlb(.25) lprub(1) status(defined) attained(1)
check_summary equality_c_minus_p0 .5 .4 .6 .2, aprlb(.1666666666666667) ///
    aprub(.875) lprlb(.25) lprub(1) status(defined) attained(1)
check_summary zero_defined .2 .2 .8 .1, aprlb(0) aprub(.3333333333333333) ///
    lprlb(0) lprub(0) status(defined) attained(1)
check_summary zero_conditional .6 .6 .6 .2, aprlb(0) aprub(1) ///
    lprlb(0) lprub(0) status(conditional) attained(1)
check_summary zero_equality .5 .5 .75 .25, aprlb(0) aprub(.6666666666666667) ///
    lprlb(0) lprub(0) status(conditional) attained(1)
check_summary zero_known_outcomes 0 0 .7 .2, aprlb(0) aprub(.3) ///
    lprlb(0) lprub(0) status(defined) attained(1)
check_summary full_compliance_zero 0 0 1 0, aprlb(0) aprub(0) ///
    lprlb(0) lprub(0) status(defined) attained(1)
check_summary outcome_positive .6 .3, aprlb(.4285714285714286) aprub(1) ///
    lprlb(.4285714285714286) lprub(1) status(defined) attained(1)
check_summary outcome_zero .2 .2, aprlb(0) aprub(1) ///
    lprlb(0) lprub(0) status(conditional) attained(1)
check_summary outcome_zero_corner 0 0, aprlb(0) aprub(1) ///
    lprlb(0) lprub(0) status(defined) attained(0)
check_summary p1_one 1 .3 1 0, aprlb(1) aprub(1) ///
    lprlb(1) lprub(1) status(defined) attained(1)
check_summary p1_one_outcome_only 1 .3, aprlb(1) aprub(1) ///
    lprlb(1) lprub(1) status(defined) attained(1)
* Equal differences that floating-point arithmetic stores as unequal.
check_summary rounding_equal_differences .8 .7 .3 .2, aprlb(.3333333333333333) ///
    aprub(1) lprlb(1) lprub(1) status(defined) attained(1)
check_summary exact_delta_c .75 .25 .875 .375, aprlb(.6666666666666667) ///
    aprub(.875) lprlb(1) lprub(1) status(defined) attained(1)

scalar named_y1 = .711
scalar named_y0 = .660
scalar named_e1 = .737
scalar named_e0 = 0
check_summary named_scalars named_y1 named_y0 named_e1 named_e0, aprlb(.15) ///
    aprub(.923529411764706) lprlb(.150) lprub(.6623376623376623) ///
    status(defined) attained(1)
check_summary named_outcomes named_y1 named_y0, aprlb(.15) aprub(1) ///
    lprlb(.15) lprub(1) status(defined) attained(1)

* A variable with the same name must not override a named scalar.
set obs 1
generate named_y1 = .99
check_summary scalar_variable_collision named_y1 named_y0 named_e1 named_e0, ///
    aprlb(.15) aprub(.923529411764706) lprlb(.150) ///
    lprub(.6623376623376623) status(defined) attained(1)
drop named_y1

* Exact zero classification: even a tiny positive effect stays positive.
scalar tiny_y0 = .5
scalar tiny_y1 = .5 + 1e-12
quietly calc4persuasio tiny_y1 tiny_y0 .9 0
assert r(lpr_ub) > 0
assert r(lpr_lb) > 0
assert "`r(lpr_status)'" == "defined"
quietly persuasio calc tiny_y1 tiny_y0 .9 0
assert r(lpr_ub) > 0
assert "`r(lpr_status)'" == "defined"
display "TINY_POSITIVE_PASS"

check_invalid no_arguments
check_invalid lone_exposure .6 .3 .7
check_invalid explicit_missing .6 .3 . .
check_invalid extended_missing .6 .3 .a .b
check_invalid missing_outcome . .3 .7 0
check_invalid missing_y0 .6 . .7 0
check_invalid extended_missing_outcome .a .3
check_invalid fifth_argument .6 .3 .7 0 .2
check_invalid sixth_argument .6 .3 .7 0 .2 .1
check_invalid missing_required .6
check_invalid negative_effect .3 .6 .7 0
check_invalid negative_outcome -.1 0
check_invalid negative_y0 .6 -.1
check_invalid outcome_above_one 1.1 .3 .9 0
check_invalid all_successes 1 1 .7 .2
check_invalid negative_exposure .6 .3 .7 -.1
check_invalid exposure_above_one .6 .3 1.1 0
check_invalid zero_first_stage .6 .3 .5 .5
check_invalid reversed_exposure .6 .3 .2 .7
check_invalid effect_exceeds_first_stage .9 .1 .6 .2
check_invalid just_above_rounding .8 .7 .299999 .2
check_invalid nonnumeric_token hello .3
check_invalid nonfinite_literal 1e999 .3
check_invalid expression_token .6-.1 .3
scalar bad_missing = .z
scalar bad_range = 1.1
scalar bad_string = "hello"
scalar numeric_string = ".6"
check_invalid missing_scalar bad_missing .3
check_invalid range_scalar bad_range .3
check_invalid string_scalar bad_string .3
check_invalid numeric_string_scalar numeric_string .3

* Named-scalar validation and changing branches must not leave stale metadata.
quietly calc4persuasio 0 0
assert r(apr_ub_attained) == 0
quietly persuasio calc .711 .660 .737 0
assert r(apr_ub_attained) == 1
assert "`r(lpr_status)'" == "defined"
quietly calc4persuasio .2 .2
assert "`r(lpr_status)'" == "conditional"
quietly persuasio calc .6 .3
assert "`r(lpr_status)'" == "defined"
assert r(lpr_ub) == 1
display "SEQUENTIAL_RETURNS_PASS"
display "VALID_CASES=" $JPE_SUMMARY_VALID_CASES
display "INVALID_CASES=" $JPE_SUMMARY_INVALID_CASES
display "LOCAL_BOUNDS_TESTS_COMPLETE"
log close
