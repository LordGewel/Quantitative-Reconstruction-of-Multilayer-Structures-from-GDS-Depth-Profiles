function make_reference()
%MAKE_REFERENCE Generate reference outputs by running the ORIGINAL scripts.
%   Original scripts are copied verbatim (GBK encoding preserved) to
%   D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_src\  (ASCII paths).
%   Reference outputs are saved to  D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_mat\
%   Re-run whenever the original scripts change.

refSrc = 'D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_src';

%% Case A: MRI_CRA_total_final.m (concave crater p=2, inddis=0.1), verbatim
run(fullfile(refSrc, 'MRI_CRA_total_final.m'));
save('D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_mat\case_A_total_final.mat', ...
     'c','A','I_MRI','I_MRI_cra_0','x1','y','ra2','inddis');
clear

%% Case B: MRI_CRA_conv_experiment_1.m (convex crater p=0, inddis=1)
% The original reads a Desktop xlsx that no longer exists: drop the
% readtable line and truncate before the first use of "Cr{" (data import).
% Also: as written, cons=35 with inddis=1 makes the resolution window
% (2*cons*delta) exceed the profile length (n=496), so c auto-expands to
% 496x1126 and I_MRI=c*depth_data fails -- the original script is broken
% with these parameters. For reference generation we set cons=5 (same
% value as the companion script fit_ab1.m) so the script completes.
refSrc = 'D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_src';
lines = strsplit(fileread(fullfile(refSrc,'MRI_CRA_conv_experiment_1.m')), newline);
lines = lines(~cellfun(@(s) ~isempty(strfind(s,'readtable(')), lines)); %#ok<STREMP>
lines = strrep(lines, 'cons=35', 'cons=5');
cut = find(~cellfun(@isempty, strfind(lines, 'Cr{')), 1, 'first');
lines = lines(1:cut-1);
modFile = fullfile(refSrc, 'ref_caseB_conv_experiment.m');
fid = fopen(modFile,'w'); fwrite(fid, strjoin(lines, newline)); fclose(fid);
run(modFile);
save('D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_mat\case_B_conv_experiment.mat', ...
     'c','A','I_MRI','I_MRI_cra_0','x1','y','ra2','inddis');
clear

%% Case C: Gaussion_noise.m (w=lambda=1e-3, concave p=1.2), verbatim
refSrc = 'D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_src';
run(fullfile(refSrc, 'Gaussion_noise.m'));
save('D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_mat\case_C_gaussion_noise.mat', ...
     'c','A','I_MRI','I_MRI_cra_0','x1','y','ra2','inddis');
clear

%% Case D: MRI_CRA_total_final_real_1.m (experimental-data full pipeline)
% The original reads the paper xlsx from an old absolute path; point it at
% the ASCII-named copy in ref_src instead (only change).
refSrc = 'D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_src';
lines = strsplit(fileread(fullfile(refSrc,'MRI_CRA_total_final_real_1.m')), newline);
idx = find(~cellfun(@isempty, strfind(lines,'readtable(')), 1, 'first');
lines{idx} = 'Cr=readtable("D:/ZZ AI_Tool_Cache/GDS-Deconv/ref_src/paper_data.xlsx");';
modFile = fullfile(refSrc, 'ref_caseD_real_1.m');
fid = fopen(modFile,'w'); fwrite(fid, strjoin(lines, newline)); fclose(fid);
run(modFile);
save('D:\ZZ AI_Tool_Cache\GDS-Deconv\ref_mat\case_D_real_1.mat', ...
     'c','A','I_MRI','fit','x1','y','ra2','inddis','data','ra2_ex', ...
     'f_out_CRAS','f_out','con_after_deconv','wucha_CRAS','wucha_MRI', ...
     'num_deconv_CRAS','num_deconv_MRI');
clear

fprintf('make_reference: done.\n');
end
