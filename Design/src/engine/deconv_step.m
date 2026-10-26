function [f_out, info] = deconv_step(K, tvg, alpha, beta, inddis, wide, maxGen, earlyStop, doSmooth)
%DECONV_STEP One TV-Tikhonov Newton deconvolution stage (CRAS or MRI).
%   [f_out, info] = deconv_step(K, tvg, alpha, beta, inddis, wide, maxGen, earlyStop, doSmooth)
%     K         : resolution matrix (A for the CRAS stage, c for the MRI stage)
%     tvg       : input signal (column) - measured data for CRAS stage,
%                 f_out_CRAS for the MRI stage
%     alpha,beta: TV-Tikhonov regularization parameters
%     inddis    : depth grid spacing, wide : total thickness (error trace only)
%     maxGen    : max Newton iterations
%     earlyStop : stop when step size tau < 1e-3 for 4 consecutive iterations
%                 (checked BEFORE the update, as in MRI_CRA_total_final_real_1.m)
%     doSmooth  : apply rloess smoothing to the output (MRI stage only)
%   f_out = f/inddis clipped to [0,1] (+ optional smoothing)
%   info  : struct with fields wucha0, tao (traces), genRun (iterations run)
%
%   Verbatim port of the deconvolution loops of the source scripts
%   (gradient, Hessian, golden-section line search on [1e-4, 5.1], L=0.001,
%   max 20 inner iterations, r=lower-bound fallback comparison).

n = size(K,1);
dz = inddis;
D = eye(n)+diag(-ones(n-1,1),1);
D = D(1:n-1,:);
f = zeros(n,1);
T_fun = @(A, x, b, al, be, Dm) 1/2*norm(A*x-b,2)^2 + al*sum(((Dm*x).^2+be^2).^0.5);

wucha0 = zeros(1,maxGen);
tao    = zeros(1,maxGen);
count  = 0;
genRun = maxGen;
for j = 1:maxGen
    re = K*f - tvg;                                   % AX - b
    wucha0(j) = sqrt(sum(re.^2)/(wide/inddis));
    grad_tv = D'*diag(((D*f/dz).^2+beta^2).^(-1/2))*D*f/dz;
    grad    = K'*re + alpha*grad_tv;
    Hessian = K'*K + alpha*D'*diag(((D*f/dz).^2+beta^2).^(-1/2))*D/dz;
    S = -Hessian\grad;

    % golden-section (0.618) line search along S
    lo = 0.0001; sup = 5.1;
    g1 = 0.618;  g2 = 0.382;  L = 0.001;
    lambda0 = lo + (sup-lo)*g2;
    u  = lo + (sup-lo)*g1;
    r  = lo;
    for i = 1:20
        T_lambda = T_fun(K, f+lambda0*S, tvg, alpha, beta, D);
        T_u      = T_fun(K, f+u*S,       tvg, alpha, beta, D);
        if T_lambda > T_u
            lo = lambda0;
            lambda0 = u;
            u = lo + g1*(sup-lo);
        else
            sup = u;
            u = lambda0;
            lambda0 = lo + g2*(sup-lo);
        end
        if (sup-lo) < L
            break
        end
    end
    btt = 1/2*(sup+lo);
    if T_fun(K, f+btt*S, tvg, alpha, beta, D) < T_fun(K, f+r*S, tvg, alpha, beta, D)
        btt = 1/2*(sup+lo);
    else
        btt = r;
    end
    tao(j) = btt;

    if earlyStop
        if btt < 1e-3
            count = count + 1;
        else
            count = 0;
        end
        if count == 4
            genRun = j;
            break                         % note: f is NOT updated on the break iteration
        end
    end
    f = f + btt*S;
end

f_out = f/inddis;
f_out(f_out>1) = 1;
f_out(f_out<0) = 0;
if doSmooth
    f_out = smooth(f_out, 'rloess');
end
info = struct('wucha0', wucha0(1:j), 'tao', tao(1:j), 'genRun', genRun);
end
