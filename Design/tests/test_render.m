function test_render()
%TEST_RENDER Bisect which uigridlayout construct breaks the exportapp render.
G = reshape([25 230 25], 1, 1, 3);

% ---- case 1: plain grid, two 1x rows, button fills row 2 ----
fig = uifigure('Position', [60 60 500 400]);
gl = uigridlayout(fig);  gl.Padding = [0 0 0 0];
gl.RowHeight = {'1x','1x'};  gl.ColumnWidth = {'1x'};
b = uibutton(gl, 'push', 'Text', 'c1', 'BackgroundColor', [0.1 0.9 0.1]);
b.Layout.Row = 2;
drawnow;  pause(1);
rep('1 plain grid 2 rows', fig, G, 200, 400);
delete(fig);

% ---- case 2: panel + inner grid, button in inner row 2 ----
fig = uifigure('Position', [60 60 500 400]);
gl = uigridlayout(fig);  gl.Padding = [0 0 0 0];
gl.RowHeight = {'1x'};  gl.ColumnWidth = {'1x'};
gp = uipanel(gl, 'Title', 'p');
ig = uigridlayout(gp);  ig.Padding = [0 0 0 0];
ig.RowHeight = {'1x','1x'};  ig.ColumnWidth = {'1x'};
b = uibutton(ig, 'push', 'Text', 'c2', 'BackgroundColor', [0.1 0.9 0.1]);
b.Layout.Row = 2;
drawnow;  pause(1);
rep('2 panel+inner grid', fig, G, 215, 400);
delete(fig);

% ---- case 3a: Scrollable grid + fit rows + 2 panels, button in panel 2 ----
fig = uifigure('Position', [60 60 500 400]);
sg = uigridlayout(fig);  sg.Padding = [0 0 0 0];
sg.RowHeight = {'fit','fit'};  sg.ColumnWidth = {'1x'};  sg.Scrollable = 'on';
gp1 = uipanel(sg, 'Title', 'a');  gp1.Layout.Row = 1;
i1 = uigridlayout(gp1);  i1.Padding = [0 0 0 0];
i1.RowHeight = {150};  i1.ColumnWidth = {'1x'};
gp2 = uipanel(sg, 'Title', 'b');  gp2.Layout.Row = 2;
ig = uigridlayout(gp2);  ig.Padding = [0 0 0 0];
ig.RowHeight = {'1x'};  ig.ColumnWidth = {'1x'};
uibutton(ig, 'push', 'Text', 'c3a', 'BackgroundColor', [0.1 0.9 0.1]);
drawnow;  pause(1);
rep('3a Scrollable + fit rows', fig, G, 220, 400);
delete(fig);

% ---- case 3b: same but Scrollable off ----
fig = uifigure('Position', [60 60 500 400]);
sg = uigridlayout(fig);  sg.Padding = [0 0 0 0];
sg.RowHeight = {180, 180};  sg.ColumnWidth = {'1x'};
gp1 = uipanel(sg, 'Title', 'a');  gp1.Layout.Row = 1;
gp2 = uipanel(sg, 'Title', 'b');  gp2.Layout.Row = 2;
ig = uigridlayout(gp2);  ig.Padding = [0 0 0 0];
ig.RowHeight = {'1x'};  ig.ColumnWidth = {'1x'};
uibutton(ig, 'push', 'Text', 'c3b', 'BackgroundColor', [0.1 0.9 0.1]);
drawnow;  pause(1);
rep('3b fixed rows no scroll', fig, G, 185, 400);
delete(fig);

% ---- case 4: tabs + grid rows 1x/1x ----
fig = uifigure('Position', [60 60 500 400]);
tg = uitabgroup(fig);
tb = uitab(tg, 'Title', 't');
gl = uigridlayout(tb);  gl.Padding = [0 0 0 0];
gl.RowHeight = {'1x','1x'};  gl.ColumnWidth = {'1x'};
b = uibutton(gl, 'push', 'Text', 'c4', 'BackgroundColor', [0.1 0.9 0.1]);
b.Layout.Row = 2;
drawnow;  pause(1);
rep('4 tab + grid', fig, G, 215, 400);
delete(fig);
fprintf('RENDER BISECT: DONE\n');
end

function rep(name, fig, G, expTop, expBot)
out = sprintf('D:/ZZ AI_Tool_Cache/GDS-Deconv/render_%s.png', ...
    strrep(name, ' ', '_'));
exportapp(fig, out);
pim = double(imread(out));
[py, px] = find(all(abs(pim - G) < 25, 3));
if isempty(py)
    fprintf('%-26s : MISSING (expected rows %d..%d)\n', name, expTop, expBot);
else
    fprintf('%-26s : rows %d..%d cols %d..%d (expected rows %d..%d)\n', ...
        name, min(py), max(py), min(px), max(px), expTop, expBot);
end
end
