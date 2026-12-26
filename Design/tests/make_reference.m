function make_reference()
%MAKE_REFERENCE Run original paper scripts to regenerate parity MAT-files.
%   Set GDS_DECONV_REFERENCE_SOURCE_DIR to a folder with the four original
%   scripts and their source workbook (paper_data.xlsx).
%   Set GDS_DECONV_REFERENCE_DIR to the folder for the generated MAT-files.
%   These inputs are external to the public repository.

source = getenv('GDS_DECONV_REFERENCE_SOURCE_DIR');
destination = getenv('GDS_DECONV_REFERENCE_DIR');
assert(~isempty(source) && isfolder(source), ...
       'Set GDS_DECONV_REFERENCE_SOURCE_DIR to the original source folder.');
assert(~isempty(destination), 'Set GDS_DECONV_REFERENCE_DIR to the output folder.');
[~, sourceInfo] = fileattrib(source);
source = sourceInfo.Name;

scripts = {'MRI_CRA_total_final.m', 'MRI_CRA_conv_experiment_1.m', ...
           'Gaussion_noise.m', 'MRI_CRA_total_final_real_1.m'};
workbook = fullfile(source, 'paper_data.xlsx');
required = [fullfile(source, scripts), {workbook}];
missing = required(~isfile(required));
assert(isempty(missing), 'Missing reference inputs: %s', strjoin(missing, ', '));
if ~isfolder(destination)
    mkdir(destination);
end
[~, destinationInfo] = fileattrib(destination);
destination = destinationInfo.Name;

stage = tempname(test_output_dir());
mkdir(stage);
cleanup = onCleanup(@() remove_stage(stage));

names = {'case_A_total_final.mat', 'case_B_conv_experiment.mat', ...
         'case_C_gaussion_noise.mat', 'case_D_real_1.mat'};
forwardFields = {'c','A','I_MRI','I_MRI_cra_0','x1','y','ra2','inddis'};
inverseFields = {'c','A','I_MRI','fit','x1','y','ra2','inddis','data','ra2_ex', ...
    'f_out_CRAS','f_out','con_after_deconv','wucha_CRAS','wucha_MRI', ...
    'num_deconv_CRAS','num_deconv_MRI'};
for k = 1:numel(scripts)
    original = fileread(fullfile(source, scripts{k}));
    % Run each original in a separate workspace without clearing harness state.
    original = regexprep(original, '(?m)^\s*clear\s*,\s*clc\s*$', '');
    lines = regexp(original, '\r?\n', 'split');
    fields = forwardFields;
    if k == 2
        % The original import points to a private file. Only the forward
        % calculation is needed. Use cons=5 so the resolution window fits.
        cut = find(contains(lines, 'Cr{'), 1);
        assert(~isempty(cut), 'Case B: cannot identify the start of data comparison.');
        lines = lines(1:cut-1);
        lines(contains(lines, 'readtable(')) = [];
        window = ~cellfun(@isempty, regexp(lines, '^\s*cons\s*=\s*35\s*;', 'once'));
        assert(nnz(window) == 1, 'Case B: cannot identify the cons=35 assignment.');
        lines(window) = regexprep(lines(window), '^\s*cons\s*=\s*35\s*;', 'cons=5;');
    elseif k == 4
        import = find(contains(lines, 'readtable('), 1);
        assert(~isempty(import), 'Case D: cannot find the workbook import.');
        lines{import} = sprintf('Cr=readtable("%s");', workbook);
        fields = inverseFields;
    end
    scriptPath = fullfile(stage, scripts{k});
    writelines(string(lines), scriptPath);
    generate_case(scriptPath, fullfile(destination, names{k}), fields);
end
fprintf('make_reference: generated %d MAT-files.\n', numel(names));
end

function generate_case(scriptPath, outputPath, outputFields)
run(scriptPath);
save(outputPath, outputFields{:});
end

function remove_stage(stage)
delete(fullfile(stage, '*.m'));
rmdir(stage);
end
