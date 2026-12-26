function test_e2e_gui()
%TEST_E2E_GUI End-to-end test of the GUI with a render-capable MATLAB session.
%   Drives the real callbacks (preset dropdown, RUN button) for all three
%   modules and checks the status readout. Programmatic .Value assignment
%   does NOT fire callbacks, so we invoke ValueChangedFcn explicitly.

design = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(design, 'src'));

app = GDS_Deconv_Tool();
cleanup = onCleanup(@() delete(app.fig));
pause(1);

assert(strcmp(app.tabFit.Title, 'Forward Model Comparison'));
assert(strcmp(app.ui.lay(1).tbl.Parent.Parent.Title, 'Reference Layer Structure (nm)'));
assert(contains(app.ui.lay(1).tbl.Tooltip, 'inverse prior'));
assert(strcmp(app.ui.lay(2).tbl.Parent.Parent.Title, 'Model Layer Structure (nm)'));
assert(strcmp(app.ui.lay(3).tbl.Parent.Parent.Title, 'Ground-truth Layer Structure (nm)'));

%% --- M3 simulation (no data needed) ---
setPreset(3, '3 nm simulation (M3)');
app.tg.SelectedTab = app.tabSim;
app.ui.runs(3).btnRun.ButtonPushedFcn(app.ui.runs(3).btnRun, []);
s = strjoin(app.panels(3).txtStatus.Value, newline);
m3ok = contains(s, 'M3 done') && contains(s, 'RMSE vs clean synthetic data');
fprintf('M3 run: %s\n%s\n\n', tf(m3ok), s);

%% --- load public sample + M2 forward comparison ---
[depth, intensity] = load_sample_profile();
app.loadDirect(depth, intensity, 'sample_data.xlsx');
setPreset(2, 'Forward model comparison (M2)');
app.tg.SelectedTab = app.tabFit;
app.ui.runs(2).btnRun.ButtonPushedFcn(app.ui.runs(2).btnRun, []);
s2 = strjoin(app.panels(2).txtStatus.Value, newline);
m2ok = contains(s2, 'M2 done') && contains(s2, 'Forward convolution RMSE');
fprintf('M2 run: %s\n%s\n\n', tf(m2ok), s2);

%% --- M1 experimental deconvolution (manual alpha/beta) ---
setPreset(1, 'Real-data GDMS (M1)');
app.tg.SelectedTab = app.tabExp;
app.ui.runs(1).btnRun.ButtonPushedFcn(app.ui.runs(1).btnRun, []);
s1 = strjoin(app.panels(1).txtStatus.Value, newline);
m1ok = contains(s1, 'M1 done') && contains(s1, 'CRAS-stage reference RMSE') ...
    && contains(s1, 'Final-profile reference RMSE') && contains(s1, 'RMSE vs measured data');
fprintf('M1 run: %s\n%s\n\n', tf(m1ok), s1);

assert(m1ok && m2ok && m3ok, 'E2E GUI TEST: FAIL');
fprintf('E2E GUI TEST: PASS\n');

    function setPreset(tabIdx, name)
        dd = app.ui.preset{tabIdx};
        dd.Value = name;
        dd.ValueChangedFcn(dd, []);                 % fire like a user click
    end
end

function s = tf(x)
if x, s = 'ok'; else, s = 'FAIL'; end
end
