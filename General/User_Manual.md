# GDS Deconv v1.0 — User Manual

Standalone tool for **MRI–CRAS depth-profile reconstruction** from GDMS
(Glow-Discharge Mass Spectrometry) sputter-depth-profile data. Implements the
inverse framework of the accompanying paper: forward convolution with the
**MRI resolution matrix** and the **CRAS crater-function matrix**, and a
two-step **TV–Tikhonov deconvolution** with optional **Genetic-Algorithm**
tuning of the regularization parameters.

Three independent modules (tabs):

| Tab | Module | Paper script |
|-----|--------|--------------|
| 1 | **Experimental Deconvolution** — reconstruct the true depth profile from measured data | `MRI_CRA_total_final_real_1.m` |
| 2 | **Forward Fitting** — convolve the model profile and compare with the measurement | `MRI_CRA_conv_experiment_1.m` (cons = 5) |
| 3 | **Simulation** — generate a noisy profile, reconstruct it, quantify the error | `MRI_CRA_total_final.m` / `Gaussion_noise.m` |

---

## 1. Installation

- **Standalone exe** (`GDS_Deconv_v1_0.exe`, in this folder): requires the
  free **MATLAB Runtime R2023b** — the launcher asks for it on first start
  and gives the download link.
- **From source (MATLAB R2023b+)**: in the `Design/` folder of this
  repository, `cd src` then run `GDS_Deconv_Tool`. The engine folder is
  added to the path automatically.

## 2. Quick start (each tab)

1. Pick a **Preset** (loads the paper's parameter set for that module).
2. Tab 1/2 only: **Browse…** → select the data file (`.xlsx` `.csv` `.txt`
   `.dat`), choose the depth / intensity columns, **Load & Preview**.
3. Edit the **Layer Structure** table (thickness in nm; `+ Layer` / `- Layer`
   add/remove; the total must match the data depth).
4. Adjust **Physical Parameters** if needed.
5. **RUN**. The status log reports errors and the used α/β; the plot updates.
6. Curves: use the **checkboxes** under the plot (or click a legend entry) to
   show/hide individual curves. **Export Plot** saves the figure (PNG/JPG/TIFF);
   **Export Data** saves selected curves (Excel/CSV/TXT; the selection is
   remembered for the next session).

**Stop** interrupts a running GA/deconvolution at the end of the current step.

## 3. Parameters

**Physical Parameters**

| Label | Meaning |
|-------|---------|
| `w`, `lambda` | MRI resolution-function weights (cm⁻¹ scale) |
| `sig0`, `sigk`, `sigc` | σ₀ / Δσ-per-depth / constant term of σ(z) (nm) |
| `sigma(z)` | σ(z) model: linear / const / sqrt / exp |
| `cons` | resolution half-window (grid points) |
| `b`, `p`, `q` | CRAS crater-function parameters (depth scale nm, shape exponents) |
| `inddis` | grid spacing of the depth axis (nm) |

**Deconvolution & Optimization** (tabs 1 and 3 only — forward fitting does not deconvolve)

| Label | Meaning |
|-------|---------|
| `mode` | `manual` — use the α/β below; `GA` — optimize α/β genetically (GA fields are grayed out in manual mode) |
| `max iters` | iteration cap of the TV–Tikhonov solver (per stage) |
| `α CRAS`, `β CRAS` | TV–Tikhonov weights of the crater-deconvolution stage |
| `α MRI`, `β MRI` | TV–Tikhonov weights of the resolution-deconvolution stage |
| `GA pop`, `GA gen` | GA population size / number of generations |
| `α min/max`, `β min/max` | GA search bounds |

**Noise (Simulation)** — `SD` Gaussian noise level (0 = noise-free), `seed`
RNG seed for reproducibility.

## 4. Output metrics (status log)

- *crater deconv error* — RMS difference between the CRAS-stage output and the
  MRI-convolved model, in %.
- *MRI deconv error* — RMS difference between the final reconstruction and the
  true (layer) profile, in %.
- *second-conv error* — RMS difference between re-convolving the reconstruction
  and the data — the practically meaningful figure of merit, in %.

---

## 5. Implementation Principles

**Forward model.** The layer structure is a square wave c(z) on the uniform
grid 0 : inddis : total depth. The measured signal is modelled as two
convolutions in series:

1. **MRI step** — the depth-resolution matrix `c` (Toeplitz from the MRI
   resolution function with weights `w`, `lambda`; its width parameter
   σ(z) = sig0 + sigk·z + sigc variants per the chosen σ(z) model, evaluated
   on a window of ±`cons` points).
2. **CRAS step** — the crater matrix `A` built from the crater-function
   shape with parameters `b`, `p`, `q` (three regimes p<1 / p=1 / p>1),
   row-normalized so that a homogeneous sample maps to a flat signal.

`I_model = A · (c · I_true · inddis) · inddis`.

**Inverse (two-step TV–Tikhonov).** Each stage minimizes
`½‖A·f − d‖² + α·‖f‖₁(TV) + β·‖f−f₀‖²` — a Tikhonov term toward the
previous iterate plus a total-variation term that preserves the sharp layer
interfaces. The minimization uses a Newton direction with a 0.618
golden-section line search, with early stopping when the step or the residual
stagnates. Stage 1 removes the crater function (matrix `A`), stage 2 the MRI
resolution (matrix `c`); the stage-1 output is smoothed (rloess) in between,
exactly as in the paper scripts.

**GA mode.** When `mode = GA`, each stage's (α, β) is optimized by a genetic
algorithm (population `GA pop`, generations `GA gen`, elitism +
replace-worst) with fitness 1/(RMSE% + 10⁻⁴) evaluated by running the stage
with a small iteration cap; the search is bounded by the α/β min/max fields.
Two bugs of the original GA scripts (fitness written only at the last
individual; vector-valued mutation/crossover parameters) are fixed and
documented in `src/engine/ga_optimize.m` (see the `Design/` folder).

**Parity with the source scripts.** Every engine function
(`build_layers`, `mri_matrix`, `cras_matrix`, `deconv_step`,
`preprocess_data`, `ga_optimize`) is a verbatim port of the paper's MATLAB
code and reproduces it **bit-exactly** (automated parity tests, see
`tests/test_forward_parity.m` and `tests/test_deconv_parity.m` in the
`Design/` folder). Known source quirks (colon-generated grids inside
`cras_matrix`; the `cons = 35` dimension error of the fitting script,
resolved with `cons = 5`) are documented in the file headers.

**Data preprocessing.** Non-finite rows are dropped, the signal is spline-
interpolated onto the 0 : inddis : max grid and clipped to [0, 1].

---

*Bug reports / questions: please open an issue on the project's GitHub page.*
