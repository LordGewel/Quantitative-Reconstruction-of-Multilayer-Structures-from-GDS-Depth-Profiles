# GDS Deconv v1.0 — Development Guide

This guide is for researchers who want to **continue developing** the GDS
Deconv tool. It describes the architecture, the test suite, the known
quirks inherited from the paper's scripts, and how to build the exe.
Everything you need is in this folder.

## 1. Project overview

GDS Deconv turns the paper's validated MATLAB scripts (MRI–CRAS forward
model + two-step TV–Tikhonov inverse framework) into a no-code GUI
application, with three modules:

| Module | Source scripts | Purpose |
|--------|---------------|---------|
| **M1 Experimental Deconvolution** (core) | `MRI_CRA_total_final_real_1.m` | Load a measured depth profile → two-step deconvolution → square-wave reconstruction + second-convolution validation |
| **M2 Forward Convolution Fitting** | `MRI_CRA_conv_experiment_1.m`, `fit_paremeter.m`, `fit_ab1.m` | Build a square-wave multilayer → MRI+CRAS convolution → overlay with experimental data → fit physical params (b, p, σ₀, σₖ) |
| **M3 Simulation Mode** | `MRI_CRA_total_final.m`, `Gaussion_noise.m` | Synthetic multilayer + Gaussian noise → full forward+inverse pipeline → reproduce the paper's numerical experiments |

The GUI is a single-file MATLAB `uifigure` app (English UI). Regularization
parameters are entered manually (paper presets included) or optimized by a
genetic algorithm.

## 2. Directory layout

```
Design/
├── Development_Guide.md          # this file
├── compile_GDS_Deconv.m          # builds dist/GDS_Deconv_v1_0.exe (MATLAB Compiler)
├── sample_data/
│   └── 实验原始时间-浓度数据与转换深度谱.xlsx   # paper experimental data (cols 8/9)
├── src/
│   ├── GDS_Deconv_Tool.m         # GUI: 3 tabs, all modules functional.
│   │                             #   Nested functions share an `app` struct;
│   │                             #   app.loadDirect hook (live nested handle)
│   │                             #   enables headless/scripted data load (used by tests).
│   └── engine/                   # numerical core — verbatim port of the paper scripts
│       ├── build_layers.m        # square-wave multilayer builder (firstHigh toggle)
│       ├── mri_matrix.m          # MRI resolution matrix c (4 σ(z) models)
│       ├── cras_matrix.m         # CRAS crater matrix A (p<1 / p=1 / p>1), row-normalized
│       ├── deconv_step.m         # one TV–Tikhonov Newton stage (shared CRAS/MRI, early stop)
│       ├── preprocess_data.m     # non-finite removal + spline interp to 0:inddis:max + clip
│       └── ga_optimize.m         # GA for (α, β); 2 source bugs fixed (documented in header)
└── tests/                        # see §5
```

## 3. Architecture

Two layers, strictly separated:

1. **Engine layer** (`src/engine/`, 6 functions) — a **bit-exact port** of
   the paper's MATLAB code. No GUI dependencies. The algorithmic source of
   truth is the paper's scripts; every engine function reproduces them
   exactly (verified by the parity tests below). If you change numerical
   behavior here, you break parity with the paper — do so only deliberately.
2. **GUI layer** (`src/GDS_Deconv_Tool.m`) — one uifigure app with a
   tab group (3 tabs). UI callbacks gather parameters into the engine's
   argument convention, call the engine, and plot results. Export
   (PNG/JPG/TIFF figures, Excel/CSV/TXT data) remembers the last choice via
   `getpref`/`setpref`. The `app.loadDirect` nested handle lets tests drive
   data loading without file dialogs.

## 4. Running from source

Requires MATLAB **R2023b or newer**.

```matlab
cd Design/src
GDS_Deconv_Tool        % engine/ is added to the path automatically
```

## 5. Test suite (`tests/`)

| Test | What it checks |
|------|----------------|
| `test_forward_parity.m` | engine forward model vs. reference outputs of the original scripts — bit-exact |
| `test_deconv_parity.m` | full M1 pipeline (real_1) vs. reference — bit-exact, iteration counts match |
| `test_ga.m` | GA mechanics and convergence |
| `test_e2e_gui.m` | headless GUI drive of all 3 modules |
| `test_render.m`, `ui_pixels.m`, `ui_fit_check.m`, `ui_measure.m`, `ui_snapshot.m`, `ui_loose.m` | layout/render verification (exportapp screenshots + pixel analysis) |
| `test_export.m`, `test_dpi.m` | export paths and figure DPI |
| `test_bisect_app.m`, `verify_fixes.m` | regression bisection / fix verification helpers |

**Reference data for the parity tests.** `make_reference.m` regenerates the
reference `.mat` files by running the *original* paper scripts — those are
**not part of this repository** (external read-only material). The header of
`make_reference.m` documents where they are copied from and the two patches
required to run them (the `readtable` line removed; `cons=35 → cons=5`, see
§6). Without the original scripts and the reference cache, the parity tests
cannot run; all other tests are self-contained.

## 6. Known quirks inherited from the source scripts

Documented in the file headers — keep them in mind when touching the engine:

- `cras_matrix.m`: the `tcra` grid must be **colon-generated** (not
  `linspace`) for bit parity with the original code.
- `MRI_CRA_conv_experiment_1.m` is broken as written: with `cons = 35` and
  `inddis = 1` the resolution window exceeds the profile length and the
  matrix multiplication fails. The GUI uses `cons = 5` (the same value as
  the companion script `fit_ab1.m`).
- The original GA scripts had two bugs (fitness written only at the last
  individual; vector-valued mutation/crossover parameters) — fixed and
  documented in `src/engine/ga_optimize.m`.

## 7. Building the exe

`compile_GDS_Deconv.m` builds the standalone program with MATLAB Compiler
(requires the Compiler toolbox):

```matlab
cd Design
matlab -batch "compile_GDS_Deconv"
```

Notes:

- `mcc` output names **cannot contain dots** → `v1.0` becomes `v1_0` in the
  exe file name (`strrep` in the script). The window title carries the
  dotted version.
- The script deletes old `.exe`/`.prj` from `dist/` first — `dist/` keeps
  **only the current version**. When you release a new version, bump `ver`
  in the script *and* the window title, and re-copy the exe to `General/`.
- End users need the free **MATLAB Runtime R2023b**; the launcher points
  them to the download on first start.

## 8. R2023b uifigure layout pitfalls (do not regress)

All of these were hit and fixed during development; the layout tests above
guard them:

1. `uitabgroup` inside a `uigridlayout` cell does not stretch → attach the
   tab group directly to the figure with `Units='normalized';
   Position=[0 0 1 1]`; center the window manually via
   `get(groot,'ScreenSize')` (`movegui` is unreliable in `-batch`).
2. A grid child given only `Layout.Row` auto-places into column 1 → always
   set `Layout.Column` (or spans) for every grid child.
3. Fixed ~10 px spacer columns inside fit-height panels get force-stretched
   to ~41 px → keep total fixed column widths ≥ 60 px; numeric fields are
   right-aligned, so right-edge overflow hides the tail of the value.
4. Position-handle trees are **not** the render truth → verify layout with
   `exportapp` PNG + pixel analysis (see `test_bisect_app.m`,
   `ui_fit_check.m`).

---

*Bug reports / questions: please open an issue on the project's GitHub page.*
