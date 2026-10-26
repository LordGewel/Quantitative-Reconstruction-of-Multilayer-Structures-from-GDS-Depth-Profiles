# GDS Deconv — MRI–CRAS Depth-Profile Reconstruction Tool

**GDS Deconv** is a standalone GUI tool for quantitative depth-profile
reconstruction from GDS (glow-discharge mass spectrometry, GDMS/GDOES)
sputter-depth-profile data. It is the companion software of the paper
*"Quantitative Reconstruction of Multilayer Structures from GDS Depth
Profiles based on the MRI–CRAS Inverse Framework"*.

## What problem does it solve?

In sputter depth profiling, the measured profile is broadened by two
effects acting in series: the **crater shape** (uneven sputtering across
the beam — CRAS model) and the finite **depth resolution** of the
measurement (MRI model). Buried multilayer structures are smeared into
overlapping gradients. GDS Deconv removes both distortions numerically and
recovers the true, square-wave-like layer profile.

## What does it do?

| Module | Function |
|--------|----------|
| **1 · Experimental Deconvolution** | Load a measured profile → two-step TV–Tikhonov deconvolution → reconstructed layer profile, validated by re-convolution error |
| **2 · Forward Fitting** | Build a model multilayer → forward convolution → overlay on the measurement → fit physical parameters |
| **3 · Simulation** | Generate a synthetic noisy profile → run the full pipeline → quantify the reconstruction error (reproduces the paper's numerical experiments) |

The regularization parameters can be entered manually (paper presets
included) or tuned automatically by a **genetic algorithm (GA)**.

## Repository layout

| Folder | Audience | Contents |
|--------|----------|----------|
| [`General/`](General/) | **Users** of the software | The packaged program `GDS_Deconv_v1_0.exe` (no MATLAB installation needed — only the free MATLAB Runtime R2023b), a short [Quick Start](General/Quick_Start.md), the full [User Manual](General/User_Manual.md), and a sample data file from the paper. |
| [`Design/`](Design/) | **Developers** continuing the project | The complete MATLAB source code (`src/`), the full test suite (`tests/`), the compiler script, sample data, and a [Development Guide](Design/Development_Guide.md) covering architecture, tests, and known quirks. |

New to the project? Follow the [Quick Start](General/Quick_Start.md) — a
first reconstruction takes about five minutes. The underlying method is
summarized in the [Implementation
Principles](General/User_Manual.md#5-implementation-principles) section of
the User Manual.

## Key facts

- The numerical engine is a **bit-exact port** of the paper's validated
  MATLAB scripts, verified by automated parity tests (see the
  [Development Guide](Design/Development_Guide.md)).
- Typical benchmark results: experimental-data second-convolution error
  **5.1 %**; noise-free simulation reconstruction error **0.024 %**.
- Requirements — exe: Windows + free MATLAB Runtime R2023b; source:
  MATLAB R2023b or newer.
- Current version: **v1.0**.

## Citation

If you use this software in your research, please cite the accompanying
paper *(citation / DOI to be added upon publication)*.
