function ui_measure()
%UI_MEASURE All-tabs layout check: panel positions, RUN visibility, PNG size.
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));

app = GDS_Deconv_Tool();
drawnow;  pause(2);

tabs = [app.tabExp, app.tabFit, app.tabSim];
for t = 1:3
    app.tg.SelectedTab = tabs(t);
    drawnow;  pause(0.8);
    gp = panelOf(app.ui.lay(t).tbl);
    fprintf('%s : layer panel h=%g top=%g | RUN bottom=%g | figH=%g\n', ...
        tabs(t).Title, gp.Position(4), absTop(gp), absBottom(app.ui.runs(t).btnRun), ...
        app.fig.InnerPosition(4));
    out = fullfile(test_output_dir(), sprintf('ui_measure_tab%d.png', t));
    exportapp(app.fig, out);
    info = imfinfo(out);
    fprintf('   exported %dx%d px -> %s\n', info.Width, info.Height, out);
end
delete(app.fig);
fprintf('UI MEASURE: DONE\n');
end

function p = panelOf(h)
p = h.Parent;
while ~isa(p, 'matlab.ui.container.Panel')
    p = p.Parent;
end
end

function y = absTop(h)
q = h.Position(1:2) + [0, h.Position(4)];
p = h.Parent;
while ~isa(p, 'matlab.ui.Figure')
    q = q + p.Position(1:2);
    p = p.Parent;
end
y = q(2);
end

function y = absBottom(h)
q = h.Position(1:2);
p = h.Parent;
while ~isa(p, 'matlab.ui.Figure')
    q = q + p.Position(1:2);
    p = p.Parent;
end
y = q(2);
end
