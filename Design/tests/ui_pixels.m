function ui_pixels()
%UI_PIXELS Objective pixel check of exported app screenshots.
f = 'D:/ZZ AI_Tool_Cache/GDS-Deconv/ui_v02_tab1.png';
img = double(imread(f));                              % height x width x 3 (y down)
[h, w, ~] = size(img);
fprintf('%s : %dx%d\n', f, w, h);

bg = double(reshape(mode(reshape(uint8(img), [], 3), 1), 1, 1, 3));
fprintf('background color : [%d %d %d]\n', bg(1), bg(2), bg(3));

% ---- per-row content fraction, printed at 20-row granularity ----
diffRow = mean(any(abs(img - bg) > 10, 3), 2);        % frac of non-bg px per row
prof = round(movmean(diffRow, 20) * 100);
fprintf('row-content profile (%% of row that is non-bg, every 20 rows):\n');
fprintf('  row %3d : %s\n', 1:20:h, strjoin(arrayfun(@num2str, prof(1:20:end), ...
    'UniformOutput', false), ' '));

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
white = mean(img, 3) > 250 & diffRow > 0.5;
wr = find(white);
if ~isempty(wr)
    d = diff([0; wr; numel(wr)+1]);                    % contiguous blocks
    edges = [wr([true; d(1:end-1) > 30]) - 15, min(wr([true; d(1:end-1) > 30]) + 45, h)];
    fprintf('white row blocks (panel interiors):\n');
    fprintf('  rows %4d..%4d\n', edges(:,1), edges(:,2));
end
fprintf('total rows with >2%% content: %d of %d\n', nnz(diffRow > 0.02), h);
end
