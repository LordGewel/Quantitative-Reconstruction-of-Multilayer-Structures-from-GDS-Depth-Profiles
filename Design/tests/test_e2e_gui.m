function test_e2e_gui()
%TEST_E2E_GUI Headless end-to-end test of the v0.2 GUI.
%   Drives the real callbacks (preset dropdown, RUN button) for all three
%   modules and checks the status readout. Programmatic .Value assignment
%   does NOT fire callbacks, so we invoke ValueChangedFcn explicitly.
%     matlab -batch "cd('...\tests'); test_e2e_gui"

ok = true;

app = GDS_Deconv_Tool();
pause(1);

%% --- M3 simulation (no data needed) ---
setPreset(3, '3 nm simulation (M3)');
app.tg.SelectedTab = app.tabSim;
app.ui.runs(3).btnRun.ButtonPushedFcn(app.ui.runs(3).btnRun, []);
s = strjoin(app.panels(3).txtStatus.Value, newline);
m3ok = contains(s, 'M3 done');
ok = ok && m3ok;
fprintf('M3 run: %s\n%s\n\n', tf(m3ok), s);

%% --- load paper data + M2 forward fitting ---
T = readtable('D:/ZZ AI_Tool_Cache/GDS-Deconv/ref_src/paper_data.xlsx', ...
              'VariableNamingRule', 'preserve');
app.loadDirect(T{:, 8}, T{:, 9}, 'paper_data.xlsx');
setPreset(2, 'Forward fitting (M2)');
app.tg.SelectedTab = app.tabFit;
app.ui.runs(2).btnRun.ButtonPushedFcn(app.ui.runs(2).btnRun, []);
s2 = strjoin(app.panels(2).txtStatus.Value, newline);
m2ok = contains(s2, 'M2 done');
ok = ok && m2ok;
fprintf('M2 run: %s\n%s\n\n', tf(m2ok), s2);

%% --- M1 experimental deconvolution (manual alpha/beta) ---
setPreset(1, 'Real-data GDMS (M1)');
app.tg.SelectedTab = app.tabExp;
app.ui.runs(1).btnRun.ButtonPushedFcn(app.ui.runs(1).btnRun, []);
s1 = strjoin(app.panels(1).txtStatus.Value, newline);
m1ok = contains(s1, 'M1 done');
ok = ok && m1ok;
fprintf('M1 run: %s\n%s\n\n', tf(m1ok), s1);

delete(app.fig);
if ok, fprintf('E2E GUI TEST: PASS\n'); else, fprintf('E2E GUI TEST: FAIL\n'); end

    function setPreset(tabIdx, name)
        dd = app.ui.preset{tabIdx};
        dd.Value = name;
        dd.ValueChangedFcn(dd, []);                 % fire like a user click
    end
end

function s = tf(x)
if x, s = 'ok'; else, s = 'FAIL'; end
end
