function compile_GDS_Deconv()
%COMPILE_GDS_DECONV Build the standalone exe with MATLAB Compiler.
%   Output: dist/GDS_Deconv_v1.0.exe (dist keeps only the current version).
%   Run from project root:  matlab -batch "compile_GDS_Deconv"
ver  = 'v1.0';
root = fileparts(mfilename('fullpath'));
dist = fullfile(root, 'dist');

if exist(dist, 'dir')                    % dist keeps ONLY the current version
    old = [dir(fullfile(dist, '*.exe')); dir(fullfile(dist, '*.prj'))];
    for k = 1:numel(old), delete(fullfile(old(k).folder, old(k).name)); end
else
    mkdir(dist);
end

mcc('-m', fullfile(root, 'src', 'GDS_Deconv_Tool.m'), ...
    '-a', fullfile(root, 'src', 'engine'), ...
    '-d', dist, ...
    '-o', strrep(sprintf('GDS_Deconv_%s', ver), '.', '_'));   % mcc: no dots in name
fprintf('COMPILE DONE: %s\n', ...
    fullfile(dist, sprintf('%s.exe', strrep(sprintf('GDS_Deconv_%s', ver), '.', '_'))));
end
