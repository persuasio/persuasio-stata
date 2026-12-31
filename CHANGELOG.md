# Changes

## Version 0.2.3 (December 31, 2026)

- `persuasio apr` and `persuasio lpr`: the output now says "when outcome, treatment and instrument are observed". It
  previously said "instrument" twice.
- Spelling and wording corrected in the help files and manual, with one date format throughout.

No calculation has changed: all results are the same as in version 0.2.2.

## Version 0.2.2 (December 29, 2026)

- `calc4persuasio`: corrects the upper bound on the local persuasion rate when exposure rates are supplied. It was always
  reported as 1; it can be smaller.
- `calc4persuasio`: with a zero effect, the local persuasion rate is reported as zero whenever it is well-defined.
- `calc4persuasio`: with two inputs, the local bounds are now stored in `r(lpr_lb)` and `r(lpr_ub)`. New stored results
  `r(lpr_status)` and `r(apr_ub_attained)` describe the boundary cases.
- `calc4persuasio`: inputs that contradict the model now return an error. This can happen with sample estimates because of
  sampling error.
- `aprub`: without covariates, the standard error is computed directly from the two group means. If the estimated variance is
  zero, the standard error is reported as missing; `persuasio apr` could previously stop with an error.
- Help files and manual updated; output and help now cite the published article.

Estimates from `persuasio apr`, `persuasio lpr` and `persuasio yz` use the same formulas as before. The release
incorporates the corrections to Jun and Lee (2023):
https://github.com/persuasio/corrections-JunLee-JPE
