# Architecture

- `Design/src/GDS_Deconv_Tool.m` builds the three tabs, shares parameters across tabs and dispatches M1/M2/M3, plotting and exports.
- GUI display labels are separate from persisted export series names, keeping existing columns and saved selections compatible.
- `Design/src/engine/` contains the forward model, two-stage inverse solver, preprocessing, and GA search.
- `Design/tests/` contains numerical comparisons, end-to-end GUI tests, and layout diagnostics. `make_reference.m` invokes external original scripts.
- `load_sample_profile.m` reads the public workbook for self-contained tests. `test_output_dir.m` configures generated diagnostics. Parity data and original source paths are explicit environment settings.
- `Design/compile_GDS_Deconv.m` compiles the standalone GUI. `General/` carries the user executable, public sample workbook, and user guides. The developer workbook in `Design/sample_data/` contains the original column layout.
- `General/GDS_Deconv_v1_1_0.exe` is the R2023b build of the current GUI. `General/screenshots/` holds the three module snapshots produced by `ui_snapshot`.
