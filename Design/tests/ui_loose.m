function ui_loose()
%UI_LOOSE Loose-color search for RUN/Stop buttons + crop bottom-left strip.
f = 'D:/ZZ AI_Tool_Cache/GDS-Deconv/fix_tab1.png';
img = double(imread(f));
[h, w, ~] = size(img);

% loose green: dominant G, well above R and B
gm = img(:,:,2) > 200 & img(:,:,2) > img(:,:,1) + 15 & img(:,:,2) > img(:,:,3) + 15;
[ry, rx] = find(gm);
fprintf('loose green px : %d\n', numel(ry));
if ~isempty(ry)
    fprintf('  rows %d..%d, cols %d..%d\n', min(ry), max(ry), min(rx), max(rx));
end
% loose pink: R>G>B, high R
pm = img(:,:,1) > 235 & img(:,:,1) > img(:,:,2) + 15 & img(:,:,2) >= img(:,:,3);
[py2, px2] = find(pm);
fprintf('loose pink  px : %d\n', numel(py2));
if ~isempty(py2)
    fprintf('  rows %d..%d, cols %d..%d\n', min(py2), max(py2), min(px2), max(px2));
end

% crop the whole left column (x 0..575) and the bottom strip of it
imwrite(uint8(img(:, 1:575, :)), 'D:/ZZ AI_Tool_Cache/GDS-Deconv/fix_left_col.png');
imwrite(uint8(img(end-220:end, 1:575, :)), 'D:/ZZ AI_Tool_Cache/GDS-Deconv/fix_left_bottom.png');
fprintf('crops saved\n');
end
