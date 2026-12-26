function [depth, intensity] = load_sample_profile()
%LOAD_SAMPLE_PROFILE Read the public workbook's depth and intensity columns.
repo = fileparts(fileparts(fileparts(mfilename('fullpath'))));
data = readtable(fullfile(repo, 'General', 'sample_data.xlsx'), ...
                 'VariableNamingRule', 'preserve');
depth = data{:, 8};
intensity = data{:, 9};
end
