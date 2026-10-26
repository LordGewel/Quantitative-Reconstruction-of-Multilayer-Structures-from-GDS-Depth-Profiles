function [bestParams, info] = ga_optimize(evalFitness, opts)
%GA_OPTIMIZE GA optimization of TV-Tikhonov (alpha, beta) for one deconv stage.
%   bestParams = ga_optimize(evalFitness, opts)
%     evalFitness : handle @(alpha, beta) -> fitness scalar
%     opts fields (defaults follow main_CRAS.m / main_MRI.m):
%       N       population size            (80)
%       iter    generations                (50)
%       range   2x2 [amin amax; bmin bmax] ([1e-4 1e-1; 1e-4 1e-1])
%       seed    rng seed for reproducibility (optional)
%       stopFcn     optional @() -> bool, checked each generation (GUI Stop)
%       progressFcn optional @(t, iter, bestFitness) called each generation
%
%   Faithful port of the GA operators from the source folder 遗传算法/
%   (Initialize / MutChrom / AcrChrom / FindBest / ReplaceWorse), with two
%   documented deviations:
%     1. Original CalFitness_*.m have a loop-variable clobbering bug (inner
%        "for i=..." loops overwrite the outer individual index, so fitness
%        is always written at i=n). Here fitness is stored per individual.
%     2. mut / acr are drawn as scalars (original used 10x1 vectors compared
%        against a scalar, effectively min(mut)).
%   Replicated quirk: AcrChrom's node index floor((N_chrom-1)*rand+1) is
%   always 1 for N_chrom=2, i.e. crossover swaps alpha only.
%
%   info: struct with fields bestTrace, aveTrace, chrom_best.

% --- defaults ---
if ~isfield(opts,'N'),     opts.N = 80;            end
if ~isfield(opts,'iter'),  opts.iter = 50;         end
if ~isfield(opts,'range'), opts.range = [1e-4 1e-1; 1e-4 1e-1]; end
if isfield(opts,'seed'),   rng(opts.seed);         end

N       = opts.N;
N_chrom = 2;
iter    = opts.iter;
range   = opts.range;

mut = 0.001 + (0.1-0.001)*rand;     % mutation probability (scalar, see note 2)
acr = 0.7   + (0.9-0.7)*rand;       % crossover probability

chrom        = ga_initialize(N, range);
fitness      = ga_fitness_all(chrom, evalFitness);
chrom_best   = ga_find_best(chrom, fitness);
fitness_best = zeros(1, iter);
fitness_ave  = zeros(1, iter);
fitness_best(1) = chrom_best(end);
fitness_ave(1)  = mean(fitness);
if isfield(opts,'progressFcn'), opts.progressFcn(1, iter, chrom_best(end)); end

for t = 2:iter
    chrom   = ga_mutate(chrom, mut, range, t, iter);
    chrom   = ga_crossover(chrom, acr);
    fitness = ga_fitness_all(chrom, evalFitness);
    chrom_best_temp = ga_find_best(chrom, fitness);
    if chrom_best_temp(end) > chrom_best(end)
        chrom_best = chrom_best_temp;
    end
    [chrom, fitness] = ga_replace_worse(chrom, chrom_best, fitness); %#ok<ASGLU>
    fitness_best(t) = chrom_best(end);
    fitness_ave(t)  = mean(fitness);
    if isfield(opts,'progressFcn'), opts.progressFcn(t, iter, chrom_best(end)); end
    if isfield(opts,'stopFcn') && opts.stopFcn()
        fitness_best = fitness_best(1:t);
        fitness_ave  = fitness_ave(1:t);
        break
    end
end

bestParams = chrom_best(1:end-1);
info = struct('bestTrace', fitness_best, 'aveTrace', fitness_ave, ...
              'bestFitness', chrom_best(end), 'bestRMSE', 1/chrom_best(end) - 1e-4);
end

% ---------------------------------------------------------------- operators
function chrom_new = ga_initialize(N, range)   % Initialize.m
a_values = range(1,1) + (range(1,2)-range(1,1)) * rand(N,1);
b_values = range(2,1) + (range(2,2)-range(2,1)) * rand(N,1);
chrom_new = [a_values, b_values];
end

function fitness = ga_fitness_all(chrom, evalFitness)
fitness = zeros(size(chrom,1), 1);
for i = 1:size(chrom,1)
    fitness(i) = evalFitness(chrom(i,1), chrom(i,2));   % note 1: correct index
end
end

function chrom_best = ga_find_best(chrom, fitness)   % FindBest.m
[maxNum, maxCorr] = max(fitness);
chrom_best = [chrom(maxCorr,:), maxNum];
end

function chrom = ga_mutate(chrom, mut, range, t, iter)   % MutChrom.m
[N, N_chrom] = size(chrom);
for i = 1:N
    for j = 1:N_chrom
        if rand <= mut
            mut_num = rand*(1-t/iter)^2;
            if rand <= 0.5
                chrom(i,j) = chrom(i,j)*(1-mut_num);
            else
                chrom(i,j) = chrom(i,j)*(1+mut_num);
            end
            % IfOut.m: clamp to nearest bound
            if chrom(i,j) < range(j,1) || chrom(i,j) > range(j,2)
                if abs(chrom(i,j)-range(j,1)) < abs(chrom(i,j)-range(j,2))
                    chrom(i,j) = range(j,1);
                else
                    chrom(i,j) = range(j,2);
                end
            end
        end
    end
end
end

function chrom = ga_crossover(chrom, acr)   % AcrChrom.m
[N, N_chrom] = size(chrom);
for i = 1:N
    if rand < acr
        acr_chrom = floor((N-1)*rand+1);
        acr_node  = floor((N_chrom-1)*rand+1);   % always 1 when N_chrom=2 (quirk)
        temp = chrom(i, acr_node);
        chrom(i, acr_node) = chrom(acr_chrom, acr_node);
        chrom(acr_chrom, acr_node) = temp;
    end
end
end

function [chrom, fitness] = ga_replace_worse(chrom, chrom_best, fitness)   % ReplaceWorse.m
limit = (max(fitness)-min(fitness))*0.2 + min(fitness);
replace_corr = fitness < limit;
chrom(replace_corr,:)   = repmat(chrom_best(1:end-1), nnz(replace_corr), 1);
fitness(replace_corr)   = chrom_best(end);
end
