function test_deconv_parity()
%TEST_DECONV_PARITY Verify the full two-step deconvolution pipeline against
%   the original MRI_CRA_total_final_real_1.m (case D reference).
%   Compares data preprocessing, matrices, both deconvolution stages,
%   second convolution and iteration counts.

design = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(design, 'src', 'engine'));
refMat = getenv('GDS_DECONV_REFERENCE_DIR');
refSrc = getenv('GDS_DECONV_REFERENCE_SOURCE_DIR');
refFile = fullfile(refMat, 'case_D_real_1.mat');
dataFile = fullfile(refSrc, 'paper_data.xlsx');
if isempty(refMat) || ~isfile(refFile) || isempty(refSrc) || ~isfile(dataFile)
    fprintf(['DECONV PARITY TEST: SKIPPED (requires case_D_real_1.mat in ' ...
             'GDS_DECONV_REFERENCE_DIR and paper_data.xlsx in GDS_DECONV_REFERENCE_SOURCE_DIR)\n']);
    return;
end
R = load(refFile);
tol = 1e-10;

% --- parameters of MRI_CRA_total_final_real_1.m ---
inddis = 1;
tn  = [25.9 24.7 26.5 24.0 26.9 24.3 26.6 25.2 27.4 25.4 27.2 25.1 27.8 25.9 27.8 105];
w = 1e-5; lambda = 1e-5;
sigma0 = 2.5; sigmak = 0.014; sigmac = 0.05; cons = 35;
b = 6; p = 1.11; q = 2;
alfa_CRAS = 0.37; belta_CRAS = 0.18;
alfa_MRI  = 0.12; belta_MRI  = 0.62;
MAXGEN = 500;

% --- engine pipeline ---
[x1, y, wide] = build_layers(tn, inddis, true);
n  = numel(x1);
c  = mri_matrix(w, lambda, sigma0, sigmak, sigmac, cons, 'linear', inddis, n);
A  = cras_matrix(b, p, q, inddis, n);
I_MRI = c*y*inddis;

T = readtable(dataFile);
[~, dataI] = preprocess_data(T{:,8}, T{:,9}, inddis);

[fCRAS, infoC] = deconv_step(A, dataI, alfa_CRAS, belta_CRAS, inddis, wide, MAXGEN, true, false);
[fMRI,  infoM] = deconv_step(c, fCRAS, alfa_MRI,  belta_MRI,  inddis, wide, MAXGEN, true, true);
secondConv = A*(c*fMRI*inddis)*inddis;

% --- compare ---
checks = {'data', R.data, dataI; 'c', R.c, c; 'A', R.A, A; 'I_MRI', R.I_MRI, I_MRI; ...
          'f_out_CRAS', R.f_out_CRAS, fCRAS; 'f_out', R.f_out, fMRI; ...
          'con_after_deconv', R.con_after_deconv, secondConv};
okAll = true;
for k = 1:size(checks,1)
    refv = checks{k,2}; got = checks{k,3};
    if ~isequal(size(refv(:)), size(got(:)))
        fprintf('  %-18s SIZE MISMATCH ref=%d got=%d  FAIL\n', checks{k,1}, numel(refv), numel(got));
        okAll = false; continue;
    end
    d = max(abs(refv(:)-got(:)));
    ok = d < tol;
    okAll = okAll && ok;
    if ok, tag = 'ok'; else, tag = 'FAIL'; end
    fprintf('  %-18s maxdiff=%.3e  %s\n', checks{k,1}, d, tag);
end
fprintf('  iter CRAS: ref=%d mine=%d   iter MRI: ref=%d mine=%d\n', ...
        R.num_deconv_CRAS, infoC.genRun, R.num_deconv_MRI, infoM.genRun);
okAll = okAll && (R.num_deconv_CRAS == infoC.genRun) && (R.num_deconv_MRI == infoM.genRun);

assert(okAll, 'DECONV PARITY TEST: FAIL');
fprintf('\nDECONV PARITY TEST: PASS (tol=%.0e)\n', tol);
end
