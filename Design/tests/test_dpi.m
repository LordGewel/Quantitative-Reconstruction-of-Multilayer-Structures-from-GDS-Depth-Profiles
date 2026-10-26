function test_dpi()
%TEST_DPI Where does a known button actually render? (getframe vs exportapp)
ssLogical = get(groot, 'ScreenSize');
scale = java.awt.Toolkit.getDefaultToolkit().getScreenSize().width / ssLogical(3);
fprintf('physical/logical scale : %.3f (Windows scale = %.0f%%)\n', scale, 100*scale);

G = reshape([25 230 25], 1, 1, 3);                     % button color (0.1 0.9 0.1)
WL = [400 300];  BL = [50 50 100 40];                  % logical window / button rect

fig = uifigure('Position', [80 80 WL(1) WL(2)]);
uibutton(fig, 'push', 'Text', 'RUN', 'Position', BL, ...
    'BackgroundColor', [0.1 0.9 0.1]);
drawnow;  pause(1.5);

% ---- 1) getframe: MATLAB's own capture of the rendered page ----
F = getframe(fig);
sz = size(F.cdata);
[gy, gx] = find(all(abs(double(F.cdata) - G) < 25, 3));
fprintf('getframe  : cdata %dx%d (window %dx%d logical)\n', sz(2), sz(1), WL);
if isempty(gy)
    fprintf('           button NOT FOUND in getframe\n');
else
    hpx = max(gy)-min(gy)+1;  wpx = max(gx)-min(gx)+1;
    fprintf('           button rows %d..%d cols %d..%d -> %dx%d px', ...
        min(gy), max(gy), min(gx), max(gx), wpx, hpx);
    fprintf('  (render/logical w = %.2f)\n', wpx/BL(3));
end

% ---- 2) exportapp PNG ----
out = 'D:/ZZ AI_Tool_Cache/GDS-Deconv/dpi_test.png';
exportapp(fig, out);
pim = double(imread(out));
[py, px2] = find(all(abs(pim - G) < 25, 3));
fprintf('exportapp : png %dx%d\n', size(pim, 2), size(pim, 1));
if isempty(py)
    fprintf('           button NOT FOUND in exportapp png\n');
else
    fprintf('           button rows %d..%d cols %d..%d -> %dx%d px', ...
        min(py), max(py), min(px2), max(px2), ...
        max(px2)-min(px2)+1, max(py)-min(py)+1);
    fprintf('  (png/logical w = %.2f)\n', (max(px2)-min(px2)+1)/BL(3));
end
delete(fig);
fprintf('DPI TEST: DONE\n');
end
