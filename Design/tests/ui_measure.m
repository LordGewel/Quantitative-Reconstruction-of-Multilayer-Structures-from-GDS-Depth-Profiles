function ui_measure()
%UI_MEASURE All-tabs layout check: panel positions, RUN visibility, PNG size.
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src');
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src\engine');

app = GDS_Deconv_Tool();
drawnow;  pause(2);

tabs = [app.tabExp, app.tabFit, app.tabSim];
names = {'tab1 ExpDeconv', 'tab2 ForwardFit', 'tab3 Simulation'};
for t = 1:3
    app.tg.SelectedTab = tabs(t);
    drawnow;  pause(0.8);
    gp = panelOf(app.ui.reg(t).ddMode);               % reg panel of this tab
    fprintf('%s : reg panel h=%g top=%g | RUN bottom=%g | figH=%g\n', ...
        names{t}, gp.Position(4), absTop(gp), absBottom(app.ui.reg(t).btnRun), ...
        app.fig.InnerPosition(4));
    out = sprintf('D:/ZZ AI_Tool_Cache/GDS-Deconv/ui_v02_tab%d.png', t);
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
