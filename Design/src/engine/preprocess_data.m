function [zGrid, data, nDroppedZ, nDroppedI] = preprocess_data(rawZ, rawI, inddis)
%PREPROCESS_DATA Experimental depth-profile preprocessing.
%   [zGrid, data] = preprocess_data(rawZ, rawI, inddis)
%   Verbatim port of the data-import section of the source scripts:
%     1. drop non-finite values (separate masks for z and I, as in scripts)
%     2. spline interpolation onto the uniform grid 0:inddis:max(z)
%     3. clip to [0,1]
%   Outputs are column vectors.

rawZ = rawZ(:).';
rawI = rawI(:).';
nDroppedZ = nnz(~isfinite(rawZ));
nDroppedI = nnz(~isfinite(rawI));
rawZ = rawZ(isfinite(rawZ));
rawI = rawI(isfinite(rawI));

zGrid = 0:inddis:max(rawZ);
data  = interp1(rawZ, rawI, zGrid, 'spline');
data(data>1) = 1;
data(data<0) = 0;
data  = data(:);
zGrid = zGrid(:);
end
