# GDS Deconv v1.0 — Quick Start

## 1. Install

1. Double-click **`GDS_Deconv_v1_0.exe`** (in this folder).
2. On first start the launcher asks for the free **MATLAB Runtime R2023b**
   and shows the download link if it is missing. Install it once;
   afterwards the program starts directly.

## 2. First reconstruction in five steps (tab 1 — Experimental Deconvolution)

1. Start the program → the **Experimental Deconvolution** tab opens.
2. Pick a **Preset** — this loads the paper's parameter set.
3. **Browse…** → select `sample_data.xlsx` (provided next to this guide —
   experimental data from the paper) → choose the depth column and the
   intensity column → **Load & Preview**.
4. Click **RUN**. The status log reports the errors; the curves appear in
   the plot.
5. **Export Plot** / **Export Data** to save the figure and the curves
   (PNG/JPG/TIFF and Excel/CSV/TXT).

- Show/hide curves with the checkboxes below the plot, or by clicking a
  legend entry.
- **Stop** interrupts a running GA/deconvolution at the end of the current
  step.

## 3. The other tabs

- **Forward Fitting** — no deconvolution: build a model layer stack,
  convolve it, and compare with the measurement to fit the physical
  parameters (crater `b`, `p`, σ₀, σₖ …).
- **Simulation** — generate a synthetic profile, add Gaussian noise,
  reconstruct it, and read off the error statistics; use it to reproduce
  the paper's numerical experiments.

## 4. Where to find the details

All parameters, output metrics, and the underlying method (MRI + CRAS
forward model, two-step TV–Tikhonov inversion, GA tuning) are documented
in the **[User Manual](User_Manual.md)**.
