function ui_snapshot()
%UI_SNAPSHOT Headless layout check: create app, dump window geometry, export PNG.
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src');
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src\engine');

ss  = get(groot, 'ScreenSize');
app = GDS_Deconv_Tool();
pause(2);

fprintf('ScreenSize        : [%g %g %g %g]\n', ss);
fprintf('Figure Position   : [%g %g %g %g]\n', app.fig.Position);
fprintf('Figure inner size : %g x %g\n', app.fig.InnerPosition(3), app.fig.InnerPosition(4));

out = 'D:/ZZ AI_Tool_Cache/GDS-Deconv/ui_tab1.png';
exportapp(app.fig, out);
fprintf('exported: %s\n', out);

app.tg.SelectedTab = app.tabSim;
pause(0.5);
exportapp(app.fig, 'D:/ZZ AI_Tool_Cache/GDS-Deconv/ui_tab3.png');
fprintf('exported: ui_tab3.png\n');

delete(app.fig);
fprintf('UI SNAPSHOT: OK\n');
end
