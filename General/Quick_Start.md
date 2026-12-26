# GDS Deconv v1.1.0 — Quick Start

## 1. Start GDS Deconv

- **Windows**. Install the free **MATLAB Runtime R2023b**, then launch
  [GDS_Deconv_v1_1_0.exe](GDS_Deconv_v1_1_0.exe).
- **From MATLAB R2023b or later**. Open `Design/src` and run
  `GDS_Deconv_Tool` for the v1.1.0 interface described below.

## 2. Reconstruct the supplied sample

1. In **Experimental Deconvolution**, choose the **Real-data GDMS (M1)** preset.
   Presets load predefined layer thicknesses and model and regularization
   settings. GA population, generation count, and bounds are separate settings.
2. Click **Browse…**, select `sample_data.xlsx` from this folder, choose **column 8
   for depth** and **column 9 for intensity**, and click **Load & Preview**.
3. Confirm the total thickness in **Reference Layer Structure (nm)** matches
   the data depth range on the calculation grid. The individual layers define
   the reference used for diagnostic comparisons. They are not inverse priors.
4. Click **RUN** to plot the reconstruction. **Re-convolution RMSE** compares
   the re-convolved reconstruction with the measured profile.
5. Use **Export Plot** for PNG/JPG/TIFF or **Export Data** for Excel/CSV/TXT.
   Click a legend entry or use a curve checkbox to toggle visibility.

## 3. Try the other modules

- **Forward Model Comparison** compares experimental data with the forward
  convolution of a model layer stack using manually specified physical
  parameters. For the supplied sample, choose **Forward model comparison (M2)**.
- **Simulation** uses the entered layers as the known synthetic ground truth.
  Choose a simulation preset, adjust Gaussian noise if desired, then click
  **RUN** to compare the reconstruction with that structure.

See the [User Manual](User_Manual.md) for input formats, metric definitions,
and regularization settings.
