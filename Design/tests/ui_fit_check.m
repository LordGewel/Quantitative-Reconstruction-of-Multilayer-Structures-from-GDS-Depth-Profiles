function ui_fit_check()
%UI_FIT_CHECK 3rd-column fields must sit inside their grid (no clipping).
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src');
addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src\engine');
app = GDS_Deconv_Tool();
drawnow;  pause(2);

ok = true;
e = app.ui.phys(1).edits.sig0;
ig = e.Parent;
f = e.Position(1) + e.Position(3) <= ig.Position(3) - 4;
ok = ok & f;
fprintf('phys sig0 : [%g .. %g]  ig w=%g  -> %s\n', ...
    e.Position(1), e.Position(1)+e.Position(3), ig.Position(3), pass(f));

e2 = app.ui.reg(1).edits.bMax;
f = e2.Position(1) + e2.Position(3) <= e2.Parent.Position(3) - 4;
ok = ok & f;
fprintf('reg  bMax : [%g .. %g]  ig w=%g  -> %s\n', ...
    e2.Position(1), e2.Position(1)+e2.Position(3), e2.Parent.Position(3), pass(f));

exportapp(app.fig, 'D:/ZZ AI_Tool_Cache/GDS-Deconv/fix_final.png');
delete(app.fig);
fprintf('FIT CHECK: %s\n', pass(ok));
end

function s = pass(f)
if f, s = 'FITS'; else, s = 'OVERFLOW'; end
end
