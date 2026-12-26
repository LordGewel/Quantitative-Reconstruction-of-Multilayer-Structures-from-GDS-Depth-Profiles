# GDS Deconv v1.1.0 — User Manual

Standalone tool for **MRI–CRAS depth-profile reconstruction** from glow discharge
spectrometry (GDS) data. Depth–intensity inputs can come from glow discharge
mass spectrometry (GDMS) or glow discharge optical emission spectrometry (GDOES).
Both use the same numerical processing. The tool implements the
inverse framework of the accompanying paper: forward convolution with the
**MRI resolution matrix** and the **CRAS crater-function matrix**, and a
two-step **TV–Tikhonov deconvolution** with optional **Genetic-Algorithm**
tuning of the regularization parameters.

The three tabs share parameter values and layer thicknesses:

| Tab | Module | Layer input |
|-----|--------|-------------|
| 1 | **Experimental Deconvolution** estimates the depth profile from measured data. | **Reference Layer Structure (nm)** defines the reference profile for diagnostics. |
| 2 | **Forward Model Comparison** convolves the entered structure using manually specified physical parameters and compares it with the measurement. | **Model Layer Structure (nm)** supplies the input to the forward model. |
| 3 | **Simulation** generates a synthetic profile, optionally adds noise, and reconstructs it. | **Ground-truth Layer Structure (nm)** defines the known synthetic structure. |

---

## 1. Installation

- **Standalone exe**. [GDS_Deconv_v1_1_0.exe](GDS_Deconv_v1_1_0.exe)
  runs with the free **MATLAB Runtime R2023b**.
- **From source (MATLAB R2023b+)**: in the `Design/` folder of this
  repository, `cd src` then run `GDS_Deconv_Tool`. The engine folder is
  added to the path automatically.

## 2. Quick start (each tab)

1. Pick a **Preset** to load predefined thicknesses and physical and
   regularization settings. GA search settings remain separately adjustable.
2. Tab 1/2 only: **Browse…** → select the data file (`.xlsx` `.csv` `.txt`
   `.dat`), choose the depth / intensity columns, **Load & Preview**.
3. Edit the module's layer table. Use **+ Layer** and **− Layer** to adjust the
   thickness sequence in nm. In M1 and M2, the total thickness must cover the
   measured depth range and yield the same calculation-grid length.
4. Adjust **Physical Parameters** if needed. In M2, edit these manually and
   rerun the calculation to compare parameter sets.
5. Click **RUN**. The plot and status log update. M1 and M3 also show the α/β values used.
6. Curves: use the **checkboxes** under the plot (or click a legend entry) to
   show/hide individual curves. **Export Plot** saves the figure (PNG/JPG/TIFF);
   **Export Data** saves selected curves (Excel/CSV/TXT; the selection is
   remembered for the next session).

**Stop** interrupts a running GA/deconvolution at the end of the current step.

In M1, the sum of thicknesses sets the calculation depth grid. The individual
thicknesses and first-layer intensity setting create the displayed reference
square wave. They do not impose layer boundaries on the inverse solution.
Changing the partition at fixed total thickness changes reference diagnostics.

## 3. Parameters

**Physical Parameters**

| Label | Meaning |
|-------|---------|
| `w`, `lambda` | Atomic mixing length and information depth (nm) |
| `sig0`, `sigk`, `sigc` | Parameters of the chosen roughness-width model. In the linear model, `sig0` is the intercept in nm and `sigk` is the slope. `sigc` is used in the exponential model. |
| `sigma(z)` | σ(z) model: linear / const / sqrt / exp |
| `cons` | Multiplier that sets the resolution window relative to the largest MRI length scale |
| `b`, `p`, `q` | CRAS crater-function parameters (depth scale nm, shape exponents) |
| `inddis` | grid spacing of the depth axis (nm) |

**Deconvolution & Optimization** (M1 and M3)

| Label | Meaning |
|-------|---------|
| `mode` | `manual` — use the α/β below; `GA` — optimize α/β genetically (GA fields are grayed out in manual mode) |
| `max iters` | iteration cap of the TV–Tikhonov solver (per stage) |
| `α CRAS`, `β CRAS` | TV–Tikhonov weights of the crater-deconvolution stage |
| `α MRI`, `β MRI` | TV–Tikhonov weights of the resolution-deconvolution stage |
| `GA pop`, `GA gen` | GA population size and generation count. GUI defaults are 40 individuals and 20 generations. |
| `α min/max`, `β min/max` | GA search bounds. GUI defaults are α = 0.01–0.5 and β = 0.01–0.3. |

**Noise (Simulation).** `SD` sets the Gaussian noise level (0 gives a
noise-free profile). `seed` initializes MATLAB's random number generator before
noise generation. If GA is run next, it draws from that same random stream.
The GUI has no separate GA seed field.

Direct calls to `ga_optimize` use 80 individuals and 50 generations if the
caller omits the corresponding options. Its fallback search bounds are
10⁻⁴–10⁻¹ for both α and β. The GUI supplies its own population, generation
count, and bounds. Standalone callers may pass `opts.seed`. Each GA call
draws one scalar mutation probability from 0.001–0.1 and one scalar crossover
probability from 0.7–0.9 internally. These probabilities are not GUI controls.

## 4. Output metrics (status log)

All RMSE values are computed on normalized intensities and multiplied by 100.

| Metric | Comparison |
|---|---|
| **CRAS-stage reference RMSE** (M1/M3) | CRAS-stage output versus the MRI-convolved reference structure. |
| **Final-profile reference RMSE** (M1/M3) | Final reconstruction versus the entered square-wave structure. |
| **Re-convolution RMSE** (M1/M3) | Forward-convolved reconstruction versus the measured profile in M1 or the **clean** synthetic profile in M3. The synthetic data markers show the noisy profile when noise is enabled. |
| **Forward convolution RMSE** (M2) | Forward-convolved model profile versus the measured profile. |

> For an experimental sample with unknown layer structure, the first two
> metrics measure agreement with the entered reference. A credible
> measurement of reconstruction accuracy requires known ground truth.
> M1 re-convolution RMSE measures consistency with the data under the
> assumed MRI–CRAS model. This residual alone cannot establish a unique
> or physically correct reconstruction.

M3 starts from known synthetic ground truth, so its final-profile reference
RMSE quantifies reconstruction accuracy for that simulated case.

---

## 5. Implementation Principles

**Forward model.** The layer structure is a square wave c(z) on the uniform
grid 0 : inddis : total depth. The measured signal is modelled as two
convolutions in series:

1. **MRI step.** The depth-resolution matrix `c` combines mixing, roughness,
   and information depth. The roughness width can vary with depth. In the
   linear model, σ(z) = sig0 + sigk·z.
2. **CRAS step** — the crater matrix `A` built from the crater-function
   shape with parameters `b`, `p`, `q` (three regimes p<1 / p=1 / p>1),
   row-normalized so that a homogeneous sample maps to a flat signal.

`I_model = A · (c · I_true · inddis) · inddis`.

**Inverse (two-step TV–Tikhonov).** Each stage balances a squared data
residual against a smoothed total-variation penalty on adjacent-depth
differences. α weights the penalty and β sets its smoothing scale. The
solver uses a Newton direction and a golden-section line search. With
early stopping enabled, it stops after four consecutive steps below 10⁻³.
Stage 1 uses the crater matrix `A`. Stage 2 uses the MRI matrix `c` and
applies robust local regression smoothing (rloess) to its output.

**GA mode.** The genetic algorithm optimizes four TV–Tikhonov
regularization parameters: α and β for CRAS, then α and β for MRI.
The forward model's physical inputs stay fixed. Each stage scores
candidates with 1/(RMSE% + 10⁻⁴) using a limited-iteration solve and
re-convolution against the data. The original GA's fitness-index overwrite
was corrected so each individual receives a fitness value. Mutation and
crossover probabilities are drawn as scalars in the current implementation.
The paper's run configuration must be established separately from these defaults.

**Reference comparisons.** The
[Development Guide](../Design/Development_Guide.md#5-tests) describes
the deterministic parity cases and their tolerance. GA uses the corrected
implementation described above.

**Data preprocessing.** Non-finite rows are dropped, the signal is spline-
interpolated onto the 0 : inddis : max grid and clipped to [0, 1].

---

*Bug reports / questions: please open an issue on the project's GitHub page.*
