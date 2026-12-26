function folder = test_output_dir()
%TEST_OUTPUT_DIR Directory for generated test images and exports.
folder = getenv('GDS_DECONV_TEST_OUTPUT_DIR');
if isempty(folder)
    folder = fullfile(tempdir, 'GDS_Deconv_tests');
end
if ~isfolder(folder)
    mkdir(folder);
end
end
