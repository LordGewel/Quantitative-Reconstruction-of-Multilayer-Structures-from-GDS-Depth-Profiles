function verify_fixes()
%VERIFY_FIXES user-reported issues: (1) engine path, (2) +/-Layer clipped,
% (3) reg labels renamed. Simulates the user's session: only src on path.
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));   % NOT engine/

app = GDS_Deconv_Tool();          % internal addpath must make engine visible
drawnow;  pause(2);

% simulate the user's 125%-scaled screen: cap the window at 764 high
app.fig.Position = [app.fig.Position(1), app.fig.Position(2), 1300, 764];
drawnow;  pause(1);
left = app.ui.lay(1).tbl.Parent.Parent.Parent;
tot = 0;  kids = left.Children;
for i = 1:numel(kids), tot = tot + kids(i).Position(4); end
content = tot + 5*(numel(kids)-1);
fprintf('user-screen layout: content=%g, viewport=%g, scrollable=%s\n', ...
    content, left.Position(4), left.Scrollable);
fprintf('layers panel h=%g (table row 126)\n', ...
    app.ui.lay(1).tbl.Parent.Parent.Position(4));

% (1) engine reachable without manual path setup
ok = exist('build_layers', 'file') == 2;
fprintf('engine on path after launch : %s\n', tf(ok));
f = content <= left.Position(4) || strcmp(left.Scrollable, 'on');
ok = ok && f;
fprintf('controls fit or can scroll : %s\n', tf(f));

% (2) +/-Layer button row fully inside the Layer Structure panel
g  = app.ui.lay(1);
gp = ancestor(g.tbl, 'matlab.ui.container.Panel');
bb = absBottom(g.chk.Parent);                    % button grid (+/-Layer row)
pb = absBottom(gp);
f  = bb >= pb + 1;          % y grows upward: button bottom must sit ABOVE panel bottom
ok = ok && f;
fprintf('+/-Layer row bottom=%g above panel bottom=%g -> %s\n', bb, pb, tf(f));

% (3) right column: status textarea fully inside, curve row tall enough
ta = app.panels(1).txtStatus;
f = ta.Position(2) >= 0 && ta.Position(4) >= 100;
ok = ok && f;
fprintf('status textarea  : h=%g y=%g -> %s\n', ta.Position(4), ta.Position(2), tf(f));

% (4) export for visual label check (reg panel crop, 4x zoom)
exportapp(app.fig, fullfile(test_output_dir(), 'userfix_tab1.png'));
img = double(imread(fullfile(test_output_dir(), 'userfix_tab1.png')));
imwrite(uint8(imresize(img(500:700, 1:575, :), 3, 'nearest')), ...
    fullfile(test_output_dir(), 'userfix_reg_zoom.png'));
delete(app.fig);
fprintf('VERIFY FIXES: %s\n', tf(ok));
assert(ok, 'VERIFY FIXES: FAIL');
end

function y = absBottom(h)
y = h.Position(2);
while ~strcmp(class(h.Parent), 'matlab.ui.Figure')
    h = h.Parent;
    y = y + h.Position(2);
end
end

function s = tf(x)
if x, s = 'PASS'; else, s = 'FAIL'; end
end
