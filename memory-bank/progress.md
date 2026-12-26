# Progress

- Baseline reviewed on `main` at `fd8a74a`. Compared manuscript v7.1, the revision instructions, the current GUI runners, GA defaults, docs, and test dependencies. Located local parity assets. MATLAB R2023b compiler files are installed. The first launch hit a Windows sandbox access error for the existing MATLAB session profile.
- Updated the four guides, GUI panel and metric labels, and v1.1.0 compiler filename. The numerical engine is unchanged. Read-only diff check passed and MATLAB R2023b launched with a valid Compiler license. A GUI smoke check passed for version, M2 tab title, layer panel, and reference tooltip. Public and original parity workbooks have identical SHA-256 hashes.
- Removed developer paths from MATLAB tests. The unconfigured parity tests report SKIPPED. Configured cases A–D matched the cached original outputs with zero observed difference and 13/11 matching CRAS/MRI iterations in D. GA and all three end-to-end GUI modules passed with the public workbook. The old 0.024% README value is a clean-synthetic re-convolution residual, not the final-profile RMSE.
- Regenerated all four reference MAT-files from the external scripts into a temporary directory. Forward and inverse comparisons passed against these newly generated references as well.

## Changed files

| File | Change |
|---|---|
| `README.md` | Correct GDS terminology, describe the three modules, link the v1.1.0 binary and actual screenshots, and remove the old benchmark claims. |
| `General/Quick_Start.md` | Update installation, sample columns, presets, reference-layer guidance, and module names. |
| `General/User_Manual.md` | Explain layer roles, metric targets, GA settings, and physical parameter meanings. Correct the solver and smoothing description from the source. |
| `Design/Development_Guide.md` | Document the actual entry points, GA changes, reference assets, test commands, and R2023b build. |
| `Design/src/GDS_Deconv_Tool.m` | Revise the version, M2 tab and preset, layer panels, reference tooltip, plot and export selection labels, and metric readouts. Curve data, export headers, and numeric formulas are preserved. |
| `Design/compile_GDS_Deconv.m` | Build the v1.1.0 binary, support staging elsewhere, and retain only the current GDS Deconv build in the default output folder. |
| `Design/tests/test_forward_parity.m` | Test repository kernels against external cases A–C and explicitly skip missing assets. |
| `Design/tests/test_deconv_parity.m` | Use repository kernels, external case D and its original workbook. Check the deterministic results and iteration counts. |
| `Design/tests/make_reference.m` | Require external scripts and workbook. Make isolated temporary script copies and generate reference MAT-files into the configured destination. |
| `Design/tests/test_ga.m` | Build the CRAS matrix and preprocess the public workbook without external fixtures. |
| `Design/tests/test_e2e_gui.m` | Use the public sample to verify all three callbacks and the expected labels. |
| `Design/tests/load_sample_profile.m` | Read columns 8 and 9 from the public sample. |
| `Design/tests/test_output_dir.m` | Resolve a configurable shared output location for test artifacts. |
| `Design/tests/test_export.m` | Exercise existing output formats, curve controls, and column names using portable paths. |
| `Design/tests/test_bisect_app.m` | Use repository source and write per-tab diagnostic PNGs to the configured folder. |
| `Design/tests/test_dpi.m` | Write the DPI diagnostic to the configured folder. |
| `Design/tests/test_render.m` | Keep five isolated rendering diagnostics and use portable output paths. |
| `Design/tests/ui_fit_check.m` | Use repository source and portable output. |
| `Design/tests/ui_loose.m` | Read the current diagnostic PNG from the shared output folder and save crops there. |
| `Design/tests/ui_measure.m` | Read the current per-tab layer and RUN controls and export all three tabs. |
| `Design/tests/ui_pixels.m` | Analyze current diagnostic output by row and correct the pixel summary. |
| `Design/tests/ui_snapshot.m` | Run all three public examples and capture the current maximized GUI. |
| `Design/tests/verify_fixes.m` | Use portable paths and check that controls either fit or can be reached by scrolling. |
| `General/GDS_Deconv_v1_1_0.exe` | Ship the new Windows build in place of the tracked v1.0 EXE. |
| `General/screenshots/GDS_Deconv_v1_1_0_experimental_deconvolution.png` | M1 with the public workbook and real-data preset. |
| `General/screenshots/GDS_Deconv_v1_1_0_forward_model_comparison.png` | M2 with the public workbook and forward model preset. |
| `General/screenshots/GDS_Deconv_v1_1_0_simulation.png` | M3 with the noise-free 3 nm synthetic preset. |
| `AGENTS.md` and `memory-bank/` | Establish the requested development workflow and record design constraints, progress, and architecture. |

## Verification

The following commands were run in MATLAB R2023b. From the repository root
add `Design/tests` to the MATLAB path before running the test functions.

| Command | Observed result |
|---|---|
| `test_forward_parity; test_deconv_parity` with reference directories configured | PASS using the existing reference and again with regenerated reference files. Max observed array difference 0. Case D iterations matched 13 CRAS and 11 MRI. |
| `test_forward_parity; test_deconv_parity` with variables unset and with empty reference locations | SKIPPED in each case with missing-reference diagnostics. |
| `make_reference` | PASS. Four MAT-files generated in temporary output. |
| `test_ga` | PASS. Seeded public-sample CRAS re-convolution RMSE was 0.3958% in this test. |
| `test_e2e_gui` | PASS. M1 re-convolution RMSE was 5.119% against the measured example. M3 final-profile reference RMSE was 1.084% and its clean-synthetic re-convolution RMSE was 0.02427%. These values describe the tested presets and metrics. |
| `test_export` | PASS. Workbook headers and rows, PNG output, visibility controls, and GA gating checked. |
| `ui_snapshot` | PASS. All three current-version screenshots exported at 1463 × 753, with the RUN control detected in each. |
| `test_bisect_app; ui_measure; ui_pixels; ui_fit_check; ui_loose; test_dpi; test_render` | Diagnostics completed. The 723 px default window in this session requires scrolling to reach M1 RUN. The maximized release screenshots show all three RUN controls. |
| `verify_fixes` | PASS. Engine discovery, layer buttons, right-hand log, and fitting or scrolling of the controls checked. |
| `compile_GDS_Deconv` and `compile_GDS_Deconv(outputDir)` | PASS. The default build in a temporary copy also removed a staged old GDS executable while leaving an unrelated file intact. |
| Launch `GDS_Deconv_v1_1_0.exe` | PASS. The Windows subprocess produced the expected v1.1.0 GUI window. The shipped file's SHA-256 matches the verified build: `80BDF1D90A97BFE0BE9D9182A5F8ADEA235E02EB5B0301B35B6F1F551D55EE8A`. The module and export regressions were run against the MATLAB source. |

`git diff --check` passed. The scientific engine and sample workbooks match
the baseline. No external reference assets were copied into the repository.
The local branch is `main` at `fd8a74a`, with the revision in the working tree.

## Manuscript cross-check

The v7.1 equation previews show `N` for the manuscript's 10 and `pop` for
80. The available legacy GA scripts use `N = 80` for individuals and
`MP = 10` for the mutation/crossover probability-vector length. Those
copies currently set `iter = 1` with comments mentioning 50 and use
different stage-specific search bounds. The exact settings used to generate
the reported manuscript results still require the author's run records.
The manuscript was left unchanged.
