function [x1, y, wide, z0] = build_layers(tn, inddis, firstHigh)
%BUILD_LAYERS Square-wave multilayer concentration profile.
%   [x1, y, wide, z0] = build_layers(tn, inddis, firstHigh)
%   tn        : vector of layer thicknesses (nm)
%   inddis    : depth grid spacing (nm)
%   firstHigh : true  -> odd layers have concentration 1 (fit_ab1 / real_1 convention)
%               false -> odd layers have concentration 0 (total_final convention)
%   x1        : depth grid (column), y : concentration profile (column)
%
%   Verbatim port of the layer-construction section of the source scripts,
%   including the off-by-one length fix from MRI_CRA_total_final_real_1.m.

wide  = sum(tn);
layer = numel(tn);
z0 = zeros(1, layer+1);
for i = 1:numel(z0)          % layer boundary positions
    if i == 1
        z0(1) = 0;           % start of first layer
    else
        z0(i) = z0(1) + sum(tn(1:i-1));
    end
end

x1 = z0(1):inddis:z0(end);
y = zeros(1, round((z0(end)-z0(1))/inddis+1));
for i = 1:layer              % alternating square wave
    len  = round((z0(i+1)-z0(i))/inddis);
    idx0 = round((z0(i)-z0(1))/inddis);
    isOdd = mod(i,2) == 1;
    if isOdd == firstHigh    % high-concentration layer
        y(idx0+1 : idx0+len) = 1;
    else
        y(idx0+1 : idx0+len) = 0;
    end
end

% off-by-one fix (MRI_CRA_total_final_real_1.m)
if numel(y) ~= numel(x1)
    y = y(1:end-1);
end
x1 = x1(:);
y  = y(:);
end
