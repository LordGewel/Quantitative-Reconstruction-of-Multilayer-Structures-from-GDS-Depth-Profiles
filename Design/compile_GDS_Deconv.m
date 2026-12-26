function compile_GDS_Deconv(dist)
%COMPILE_GDS_DECONV Build the standalone exe with MATLAB Compiler.
%   Output: dist/GDS_Deconv_v1_1_0.exe by default.
%   Run from Design: matlab -batch "compile_GDS_Deconv"
ver  = 'v1.1.0';
root = fileparts(mfilename('fullpath'));
defaultDist = nargin == 0;
if defaultDist
    dist = fullfile(root, 'dist');
end

if ~isfolder(dist)
    mkdir(dist);
end

name = strrep(sprintf('GDS_Deconv_%s', ver), '.', '_');       % mcc: no dots in name
mcc('-m', fullfile(root, 'src', 'GDS_Deconv_Tool.m'), ...
    '-a', fullfile(root, 'src', 'engine'), ...
    '-d', dist, '-o', name);
exe = fullfile(dist, [name '.exe']);
assert(isfile(exe), 'MATLAB Compiler did not produce %s.', exe);
if defaultDist
    previous = [dir(fullfile(dist, 'GDS_Deconv_v*.exe')); ...
                dir(fullfile(dist, 'GDS_Deconv_v*.prj'))];
    current = {[name '.exe'], [name '.prj']};
    for k = find(~ismember({previous.name}, current))
        delete(fullfile(dist, previous(k).name));
    end
end
fprintf('COMPILE DONE: %s\n', exe);
end
