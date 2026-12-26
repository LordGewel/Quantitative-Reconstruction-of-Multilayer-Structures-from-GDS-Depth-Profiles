function ui_pixels()
%UI_PIXELS Objective pixel check of exported app screenshots.
f = fullfile(test_output_dir(), 'ui_measure_tab1.png');
img = double(imread(f));                              % height x width x 3 (y down)
[h, w, ~] = size(img);
fprintf('%s : %dx%d\n', f, w, h);

bg = double(reshape(mode(reshape(uint8(img), [], 3), 1), 1, 1, 3));
fprintf('background color : [%d %d %d]\n', bg(1), bg(2), bg(3));

% ---- per-row content fraction, printed at 20-row granularity ----
diffRow = mean(any(abs(img - bg) > 10, 3), 2);        % frac of non-bg px per row
prof = round(movmean(diffRow, 20) * 100);
fprintf('row-content profile (%% of row that is non-bg, every 20 rows):\n');
rows = 1:20:h;
fprintf('  row %3d : %d%%\n', [rows; prof(rows).']);

% ---- green RUN / pink Stop pixels ----
[ry, rx] = find(all(abs(img - reshape([217 255 217], 1, 1, 3)) < 14, 3));
if isempty(ry), fprintf('green (RUN) px  : NONE FOUND\n');
else, fprintf('green (RUN) px  : count=%d, rows %d..%d, cols %d..%d\n', ...
    numel(ry), min(ry), max(ry), min(rx), max(rx)); end
[sy, sx] = find(all(abs(img - reshape([255 230 230], 1, 1, 3)) < 14, 3));
if isempty(sy), fprintf('pink (Stop) px  : NONE FOUND\n');
else, fprintf('pink (Stop) px  : count=%d, rows %d..%d, cols %d..%d\n', ...
    numel(sy), min(sy), max(sy), min(sx), max(sx)); end

% ---- white panel blocks (panels are white-ish, bg is 240 gray) ----
white = mean(mean(img, 3) > 250, 2) > 0.5 & diffRow > 0.5;
wr = find(white);
if ~isempty(wr)
    starts = wr([true; diff(wr) > 30]);
    edges = [max(starts - 15, 1), min(starts + 45, h)];
    fprintf('white row blocks (panel interiors):\n');
    fprintf('  rows %4d..%4d\n', edges.');
end
fprintf('total rows with >2%% content: %d of %d\n', nnz(diffRow > 0.02), h);
end
