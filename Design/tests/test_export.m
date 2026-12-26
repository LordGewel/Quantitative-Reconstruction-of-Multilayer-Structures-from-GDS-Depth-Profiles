function test_export()
%TEST_EXPORT Checks curve memory, GA gating, legend toggle, exports.
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));   % NOT engine/
cache = test_output_dir();
ok = true;

app = GDS_Deconv_Tool();
pause(1);

% --- M3 run (populates curves) ---
dd = app.ui.preset{3};  dd.Value = '3 nm simulation (M3)';  dd.ValueChangedFcn(dd, []);
app.tg.SelectedTab = app.tabSim;
app.ui.runs(3).btnRun.ButtonPushedFcn(app.ui.runs(3).btnRun, []);

L = app.getPlot(3);                                % live read (snapshot is stale)
f = isequal(L.names, {'data', 'layer structure', 'second convolution', 'deconvolution'});
ok = ok && f;  fprintf('lastPlot curves   : %s (%d)\n', tf(f), numel(L.names));

% --- curve checkbox hides the right line (index-aligned) ---
app.ui.curves{3}(2).Value = false;  app.ui.curves{3}(2).ValueChangedFcn( ...
    app.ui.curves{3}(2), []);
f = strcmp(L.h(2).Visible, 'off');
app.ui.curves{3}(2).Value = true;   app.ui.curves{3}(2).ValueChangedFcn( ...
    app.ui.curves{3}(2), []);
f2 = strcmp(L.h(2).Visible, 'on');
ok = ok && f && f2;  fprintf('curve checkbox    : hide %s / show %s\n', tf(f), tf(f2));

% --- GA fields gated by mode (reg panels: index 1 = tab1, index 2 = tab3) ---
f  = strcmp(app.ui.reg(1).edits.gaN.Enable, 'off');            % manual default
ddm = app.ui.reg(2).ddMode;                                    % M3's reg panel
ddm.Value = 'GA';  ddm.ValueChangedFcn(ddm, []);
f2 = strcmp(app.ui.reg(2).edits.gaN.Enable, 'on');
ddm.Value = 'manual';  ddm.ValueChangedFcn(ddm, []);
f3 = strcmp(app.ui.reg(2).edits.aMax.Enable, 'off');
ok = ok && f && f2 && f3;
fprintf('GA gating         : off %s / GA %s / back %s\n', tf(f), tf(f2), tf(f3));

% --- legend click-to-toggle registered ---
lgd = legend(app.panels(3).ax);
f = ~isempty(lgd) && ~isempty(lgd.ItemHitFcn);
ok = ok && f;  fprintf('legend toggle     : %s\n', tf(f));

% --- xlsx export via hook (3 of 4 curves) ---
x = fullfile(cache, 'export_test.xlsx');
app.exportDirect(3, [1 2 4], x);
T = readtable(x, 'VariableNamingRule', 'preserve');
f = isequal(T.Properties.VariableNames, ...
        {'z_nm', 'data', 'layer_structure', 'deconvolution'}) ...
    && height(T) == numel(L.x);
ok = ok && f;  fprintf('xlsx export       : %s (%d rows x %d cols)\n', ...
    tf(f), height(T), width(T));

% --- plot png export ---
exportgraphics(app.panels(3).ax, fullfile(cache, 'export_test.png'), 'Resolution', 100);
f = exist(fullfile(cache, 'export_test.png'), 'file') == 2;
ok = ok && f;  fprintf('png export        : %s\n', tf(f));

delete(app.fig);
assert(ok, 'EXPORT TEST: FAIL');
fprintf('EXPORT TEST: PASS\n');
end

function s = tf(x)
if x, s = 'PASS'; else, s = 'FAIL'; end
end
