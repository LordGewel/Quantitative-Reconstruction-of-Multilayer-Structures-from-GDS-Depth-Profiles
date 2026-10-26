function c = mri_matrix(w, lambda, sigma0, sigmak, sigmac, cons, sigmaModel, inddis, n)
%MRI_MATRIX MRI depth-resolution (convolution) matrix.
%   c = mri_matrix(w, lambda, sigma0, sigmak, sigmac, cons, sigmaModel, inddis, n)
%     w, lambda        : atomic mixing length, information depth
%     sigma0, sigmak   : roughness model parameters
%     sigmac           : exponent parameter (exp model only)
%     cons             : resolution-function half-window multiplier
%     sigmaModel       : 'linear' | 'const' | 'sqrt' | 'exp'
%     inddis           : depth grid spacing, n : number of grid points
%
%   Verbatim port of the "MRI卷积" section of the source scripts.

switch sigmaModel
    case 'linear'   % sigma grows linearly with depth
        sigma_change = @(s0, sk, i, d, sc) s0 + sk*(i*d);
    case 'const'
        sigma_change = @(s0, sk, i, d, sc) 0.1;
    case 'sqrt'
        sigma_change = @(s0, sk, i, d, sc) sqrt(s0 + sk*(i*d)^2);
    case 'exp'
        sigma_change = @(s0, sk, i, d, sc) sk*s0^(sc*(i*d));
    otherwise
        error('mri_matrix:badModel', 'Unknown sigma model: %s', sigmaModel);
end

c = zeros(n);
for i = 1:n
    sigema = sigma_change(sigma0, sigmak, i, inddis, sigmac);
    delta  = ceil(max([w, sigema, lambda]));
    sigwx  = -w:inddis:cons*delta;
    gw     = exp(-(sigwx+w)/w)/w;
    sigsx  = -cons*delta:inddis:cons*delta;
    gsigema = exp(-sigsx.^2/(2*(sigema.^2)))/(sqrt(2*pi)*sigema);
    siglx  = -cons*delta:inddis:0;
    glambda = exp(siglx/lambda)/lambda;
    sigy   = conv(conv(gw, gsigema), glambda);
    if floor((cons*delta+w)/inddis) == 0
        sigy = sigy(ceil((cons*delta+w)/inddis):floor((3*cons*delta+w)/inddis));
    else
        sigy = sigy(floor((cons*delta+w)/inddis):floor((3*cons*delta+w)/inddis)); % sampling
    end
    tms  = sum(sigy)*inddis;
    sigy = sigy./tms;
    sigy = fliplr(sigy);   % flip g of the integral
    delta = ceil(max([w, sigma_change(sigma0,sigmak,i,inddis,sigmac), lambda]));
    gap   = cons*(ceil(max([w, sigma_change(sigma0,sigmak,i,inddis,sigmac), lambda]))-delta);
    sigy  = sigy(gap+1:end-gap);
    if i <= cons*delta/inddis
        for k = 1:(length(sigy)+1)/2-1+i
            c(i,k) = sigy(floor((length(sigy)+1)/2)-i+k);
        end
    elseif i > cons*delta/inddis && i < n-cons*delta/inddis
        for k = 1:2*cons*delta/inddis
            c(i, i-floor(cons*delta/inddis)+k) = sigy(k);
        end
    else
        for k = 1:n-i+cons*delta/inddis
            c(i, i-floor(cons*delta/inddis)+k) = sigy(k);
        end
    end
end
end
