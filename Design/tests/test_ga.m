function test_ga()
%TEST_GA Validate GA optimizer mechanics + convergence on paper dataset.
%   Checks:
%     - returned (alpha, beta) inside the search range
%     - best-fitness trace monotonically non-decreasing (elitism)
%     - CRAS-stage re-convolution RMSE below the test threshold
%   Small population/generations keep runtime ~1 min (full settings are a
%   GUI runtime choice).

design = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(design, 'src', 'engine'));
[depth, intensity] = load_sample_profile();

inddis = 1;
wide   = 495.7;
[~, dt] = preprocess_data(depth, intensity, inddis);
A = cras_matrix(6, 1.11, 2, inddis, numel(dt));  % case D physical parameters

% fitness: CRAS-stage deconv (20 Newton gens, no early stop -- as CalFitness)
fitCRAS = @(a, b) ga_fit_cras(A, dt, a, b, inddis, wide);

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
% 3. CRAS-stage re-convolution RMSE below the test threshold
ok = ok && info.bestRMSE < 10;
fprintf('RMSE < 10%%:             %s (%.4g%%)\n', tf(info.bestRMSE<10), info.bestRMSE);
% 4. GA beats a random bad individual
fr = fitCRAS(0.5, 0.3);   % corner of the range
ok = ok && info.bestFitness > fr;
fprintf('beats range corner:     %s\n', tf(info.bestFitness > fr));

assert(ok, 'GA TEST: FAIL');
fprintf('\nGA TEST: PASS\n');
end

function f = ga_fit_cras(A, tvg, a, b, inddis, wide)
[f_out, ~] = deconv_step(A, tvg, a, b, inddis, wide, 20, false, false);
sec = A*f_out*inddis;
f = 1/((100*sqrt(sum((sec - tvg).^2)/numel(tvg))) + 1e-4);
end

function s = tf(x)
if x, s = 'ok'; else, s = 'FAIL'; end
end
