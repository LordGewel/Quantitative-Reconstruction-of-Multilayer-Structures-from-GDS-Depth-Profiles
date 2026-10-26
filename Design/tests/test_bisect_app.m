function test_bisect_app()
%TEST_BISECT_APP Verify container chain + rendered content after the fix.
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src');
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src\engine');
cache = 'D:/ZZ AI_Tool_Cache/GDS-Deconv/';

app = GDS_Deconv_Tool();
drawnow;  pause(2);

fprintf('fig.Position : [%g %g %g %g]\n', app.fig.Position);
fprintf('tg.Position  : [%g %g %g %g]  (want ~1300 x ~700)\n', app.tg.Position);
tab = app.tg.SelectedTab;
fprintf('tab.Position : [%g %g %g %g]\n', tab.Position);

kids0 = tab.Children;
gl = kids0(arrayfun(@(c) isa(c, 'matlab.ui.container.GridLayout'), kids0));
gl = gl(1);
fprintf('gl.Position  : [%g %g %g %g]\n', gl.Position);
right = app.panels(1).txtStatus.Parent;
fprintf('right col    : [%g %g %g %g]  (want width ~700)\n', right.Position);
gp = app.ui.reg(1).ddMode.Parent.Parent;
while ~isa(gp, 'matlab.ui.container.Panel'), gp = gp.Parent; end
fprintf('reg panel    : [%g %g %g %g]\n', gp.Position);

% pixel check on all three tabs
tabs = [app.tabExp, app.tabFit, app.tabSim];
for t = 1:3
    app.tg.SelectedTab = tabs(t);
    drawnow;  pause(0.8);
    f = sprintf('%sfix_tab%d.png', cache, t);
    exportapp(app.fig, f);
    img = double(imread(f));
    [h, ~, ~] = size(img);
    bg = double(reshape(mode(reshape(uint8(img), [], 3), 1), 1, 1, 3));
    diffRow = mean(any(abs(img - bg) > 10, 3), 2);
    idx = find(diffRow > 0.02);
    % green RUN button present?
    [ry, ~] = find(all(abs(img - reshape([217 255 217], 1, 1, 3)) < 14, 3));
    fprintf('tab%d : content rows %d..%d of %d (%s), RUN green px=%d\n', ...
        t, idx(1), idx(end), h, ternary(idx(end) > h-15, 'FULL', 'BROKEN'), numel(ry));
end
delete(app.fig);
fprintf('VERIFY: DONE\n');
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
