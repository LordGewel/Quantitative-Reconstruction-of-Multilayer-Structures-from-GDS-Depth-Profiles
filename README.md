# GDS Deconv

GDS Deconv is a standalone graphical tool for quantitative reconstruction of
glow discharge spectrometry (GDS) depth profiles. It accepts depth–intensity
data from techniques including glow discharge mass spectrometry (GDMS) and
glow discharge optical emission spectrometry (GDOES), using the same
MRI–CRAS model for both.

The model accounts for crater shape (CRAS) and finite depth resolution (MRI).
The software accompanies *Quantitative Reconstruction of Multilayer Structures
from GDS Depth Profiles based on the MRI–CRAS Inverse Framework*.

| Module | What it does |
|---|---|
| **Experimental Deconvolution** (M1) | Estimate the depth profile from measured data by two-stage TV–Tikhonov deconvolution and check consistency by re-convolving the reconstruction. |
| **Forward Model Comparison** (M2) | Enter a multilayer structure and physical parameters manually, calculate its MRI–CRAS-convolved profile, and compare it with the experimental data. |
| **Simulation** (M3) | Generate a synthetic depth profile with optional Gaussian noise, reconstruct it, and assess the result against the known synthetic structure. |

The genetic algorithm searches for four TV–Tikhonov regularization
parameters, an α/β pair for each deconvolution stage. Deterministic forward
and inverse cases have reference comparisons at a stated numerical tolerance.
The GA implementation includes documented corrections to the original scripts.

## Run the software

- **Windows** uses [GDS_Deconv_v1_1_0.exe](General/GDS_Deconv_v1_1_0.exe)
  with the free MATLAB Runtime R2023b. The [Quick Start](General/Quick_Start.md)
  covers the installation and the included sample workbook.
- **MATLAB R2023b or newer** can run the v1.1.0 source in [Design/src](Design/src/).
  See the [Development Guide](Design/Development_Guide.md) for tests and the compiler.
- The [User Manual](General/User_Manual.md) explains the layer inputs, output
  metrics, and GA settings.

## v1.1.0 interface

[Experimental Deconvolution](General/screenshots/GDS_Deconv_v1_1_0_experimental_deconvolution.png) ·
[Forward Model Comparison](General/screenshots/GDS_Deconv_v1_1_0_forward_model_comparison.png) ·
[Simulation](General/screenshots/GDS_Deconv_v1_1_0_simulation.png)

## Citation

If you use the software in research, please cite the accompanying paper.
Citation details will be updated upon publication.
