function test_ga()
%TEST_GA Validate GA optimizer mechanics + convergence on paper dataset.
%   Plan Step 3 acceptance:
%     - returned (alpha, beta) inside the search range
%     - best-fitness trace monotonically non-decreasing (elitism)
%     - best RMSE in the same ballpark as paper manual params
%       (real_1 second-conv error with manual params = 5.12 %)
%   Small population/generations keep runtime ~1 min (full settings are a
%   GUI runtime choice).

addpath('D:\AAA AI Project\Paper APP_GDS Deconv\src\engine');
R = load('D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_mat\case_D_real_1.mat');

inddis = 1;
wide   = 495.7;
A  = R.A;                 % CRAS matrix from reference case
dt = R.data;              % preprocessed experimental profile

% fitness: CRAS-stage deconv (20 Newton gens, no early stop -- as CalFitness)
fitCRAS = @(a, b) ga_fit_cras(A, dt, a, b, inddis, wide);

rng(0);                                                   % seed via opts below
[bp, info] = ga_optimize(fitCRAS, struct( ...
    'N', 10, 'iter', 6, ...
    'range', [0.01 0.5; 0.01 0.3], ...
    'seed', 42));

fprintf('best alpha=%.4g  beta=%.4g  fitness=%.4g  RMSE=%.4g%%\n', ...
        bp(1), bp(2), info.bestFitness, info.bestRMSE);

ok = true;
% 1. inside range
r = [0.01 0.5; 0.01 0.3];
ok = ok && bp(1)>=r(1,1) && bp(1)<=r(1,2) && bp(2)>=r(2,1) && bp(2)<=r(2,2);
fprintf('range check:            %s\n', tf(ok));
% 2. monotone best trace
mono = all(diff(info.bestTrace) >= -1e-15);
ok = ok && mono;
fprintf('best-trace monotone:    %s\n', tf(mono));
% 3. RMSE sane (< 10 %, paper manual = 5.12 %)
ok = ok && info.bestRMSE < 10;
fprintf('RMSE < 10%%:             %s (%.4g%%)\n', tf(info.bestRMSE<10), info.bestRMSE);
% 4. GA beats a random bad individual
fr = fitCRAS(0.5, 0.3);   % corner of the range
ok = ok && info.bestFitness > fr;
fprintf('beats range corner:     %s\n', tf(info.bestFitness > fr));

if ok, fprintf('\nGA TEST: PASS\n'); else, fprintf('\nGA TEST: FAIL\n'); end
end

function f = ga_fit_cras(A, tvg, a, b, inddis, wide)
[f_out, ~] = deconv_step(A, tvg, a, b, inddis, wide, 20, false, false);
sec = A*f_out*inddis;
f = 1/((100*sqrt(sum((sec - tvg).^2)/numel(tvg))) + 1e-4);
end

function s = tf(x)
if x, s = 'ok'; else, s = 'FAIL'; end
end
