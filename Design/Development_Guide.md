# GDS Deconv v1.1.0 — Development Guide

GDS Deconv processes depth–intensity data from glow discharge spectrometry
(GDS), including glow discharge mass spectrometry (GDMS) and glow discharge
optical emission spectrometry (GDOES). Both use the same MRI–CRAS forward
model and TV–Tikhonov inverse workflow.

## 1. Modules

| Module | Current source entry | Purpose |
|---|---|---|
| M1 **Experimental Deconvolution** | `runM1()` | Estimate the profile from measured data in two stages. Compare with the entered reference and check forward-model consistency. |
| M2 **Forward Model Comparison** | `runM2()` | Build an entered model stack, apply MRI and CRAS using manually supplied physical parameters, overlay the result on the data, and report forward-convolution RMSE. |
| M3 **Simulation** | `runM3()` | Use a known synthetic structure to generate a clean profile, optionally add Gaussian noise, and evaluate the reconstruction. |

These entry points are nested functions in `src/GDS_Deconv_Tool.m`. M2 has no
physical-parameter optimizer. The external `MRI_CRA_conv_experiment_1.m`
script is a forward reference for the parity tests. The GUI does not invoke
the original paper scripts.

## 2. Architecture

- The GUI shares model inputs across its three tabs. `prepCommon()` builds the
  layer profile and matrices and checks the experimental grid length for M1
  and M2. M1's individual layers define reference diagnostics. The inverse
  stages receive the measured profile, matrices, and regularization settings.
  `wide` in `deconv_step()` normalizes the error trace.
- `src/engine/` implements layer construction, MRI and CRAS matrices,
  interpolation, TV–Tikhonov solver steps, and GA. Only deterministic cases
  specified below are covered by parity comparisons. The tests use an absolute
  numerical tolerance of 10⁻¹⁰. Case D also checks exact iteration counts.
- The GUI exposes `loadDirect`, `getPlot`, and `exportDirect` for scripted
  data loading and tests. Plot labels explain each curve's meaning. Export
  names and persisted curve-selection keys retain the established identifiers.
- `../General/sample_data.xlsx` is the public experimental example. Columns 8
  and 9 contain depth and intensity. `sample_data/` carries the developer
  workbook.

## 3. GA settings and revisions

Each GA call searches one TV–Tikhonov pair (α, β). M1 and M3 call it once
for CRAS and once for MRI, holding the MRI–CRAS physical parameters fixed.

| Setting | GUI defaults | Standalone `ga_optimize` fallbacks |
|---|---|---|
| Population | 40 | 80 |
| Generations | 20 | 50 |
| α bounds | 0.01–0.5 | 10⁻⁴–10⁻¹ |
| β bounds | 0.01–0.3 | 10⁻⁴–10⁻¹ |

The GUI passes its adjustable values via `gaOpts()`; the presets do not
select different GA search settings. Each call draws scalar mutation and
crossover probabilities internally from 0.001–0.1 and 0.7–0.9, respectively.
Standalone calls can set `opts.seed`. The GUI does not pass it. The simulation
noise seed initializes the random stream used by noise and any subsequent GA.

`ga_optimize.m` corrects fitness-index clobbering in the original scripts
and uses scalar probability draws instead of vector comparisons. As in the
original crossover operator, its crossover point is always the first of
the two genes, so only α is exchanged. The paper's GA run settings require
separate author verification.

## 4. Run from source

From the repository root in MATLAB R2023b or later:

```matlab
addpath(fullfile(pwd, 'Design', 'src'))
GDS_Deconv_Tool
```

## 5. Tests

Run from the repository root in MATLAB:

```matlab
addpath(fullfile(pwd, 'Design', 'tests'))
test_ga
test_e2e_gui
test_export
test_forward_parity
test_deconv_parity
```

| Test | Coverage |
|---|---|
| `test_ga` | Seeded GA search bounds, best-fitness trace, and CRAS re-convolution with the public sample. |
| `test_e2e_gui` | Real preset and RUN callbacks and status labels for all three modules, using the public sample. |
| `test_export` | Curve visibility, GA control enablement, stable workbook headers, and PNG export. |
| `test_forward_parity` | Forward kernels and profiles for cases A–C. |
| `test_deconv_parity` | Preprocessing, two-stage reconstruction, re-convolution, and iteration counts for case D. |

GUI and figure tests require a session that can render MATLAB figures.
For layout diagnostics, run `ui_snapshot`, `ui_measure`, `ui_fit_check`,
`test_bisect_app`, `test_dpi`, `test_render`, and `verify_fixes`.
`ui_pixels` analyzes the output of `ui_measure` and `ui_loose` analyzes
the output of `test_bisect_app`. To keep test images in a chosen folder,
set `GDS_DECONV_TEST_OUTPUT_DIR`. The default is a subfolder of MATLAB's
temporary directory.

**External references.** Set `GDS_DECONV_REFERENCE_DIR` to a folder holding
the four reference MAT-files. Set `GDS_DECONV_REFERENCE_SOURCE_DIR` to a
folder holding the original scripts and the matching workbook named
`paper_data.xlsx`. Case D also needs that workbook. Missing assets produce
`SKIPPED` messages. Neither the original scripts nor the reference MAT-files
are distributed here. To generate the references, set both variables and run
`make_reference` in the same MATLAB session after adding `Design/tests` to
the path. The script runs the external originals. It removes the unused
spreadsheet import and changes `cons` from 35 to 5 for case B so its window
fits the grid, and points case D at the supplied workbook.

## 6. Build the Windows executable

Use MATLAB R2023b with MATLAB Compiler. From the repository root in MATLAB:

```matlab
addpath(fullfile(pwd, 'Design'))
compile_GDS_Deconv
```

The default output is `Design/dist/GDS_Deconv_v1_1_0.exe`. After a successful
build, the default directory retains the current GDS Deconv build. Pass an
output directory to `compile_GDS_Deconv` to stage elsewhere. The shipped v1.1.0
binary and guides are in `General/`. Verify the compiled window title for
each release. Users need MATLAB Runtime R2023b.

## 7. R2023b layout notes

- Parent the tab group directly to the `uifigure` and use normalized position.
- Specify row and column for grid children. Narrow fixed spacers in fit-height
  grids can stretch.
- Inspect rendered `exportapp` PNGs when validating layout. Position handles
  alone cannot establish what the user sees.
