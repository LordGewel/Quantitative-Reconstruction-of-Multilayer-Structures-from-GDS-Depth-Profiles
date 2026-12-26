function ui_snapshot(outputDir)
%UI_SNAPSHOT Capture all three modules after running their public examples.
if nargin == 0
    outputDir = test_output_dir();
end
if ~isfolder(outputDir)
    mkdir(outputDir);
end
design = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(design, 'src'));

app = GDS_Deconv_Tool();
cleanup = onCleanup(@() delete(app.fig));
app.fig.WindowState = 'maximized';
pause(2);
fprintf('Screen size: [%g %g %g %g]\n', get(groot, 'ScreenSize'));
fprintf('Figure position: [%g %g %g %g]\n', app.fig.Position);
fprintf('Application window: %s\n', app.fig.Name);

[depth, intensity] = load_sample_profile();
app.loadDirect(depth, intensity, 'sample_data.xlsx');
capture(1, app.tabExp, 'Real-data GDMS (M1)', 'experimental_deconvolution');
capture(2, app.tabFit, 'Forward model comparison (M2)', 'forward_model_comparison');
capture(3, app.tabSim, '3 nm simulation (M3)', 'simulation');
fprintf('UI SNAPSHOT: PASS\n');

    function capture(index, tab, preset, name)
        app.tg.SelectedTab = tab;
        control = app.ui.preset{index};
        control.Value = preset;
        control.ValueChangedFcn(control, []);
        button = app.ui.runs(index).btnRun;
        button.ButtonPushedFcn(button, []);
        status = strjoin(app.panels(index).txtStatus.Value, newline);
        assert(contains(status, sprintf('M%d done', index)), '%s', status);
        drawnow;
        pause(0.5);
        versionName = strrep(app.version, '.', '_');
        file = fullfile(outputDir, sprintf('GDS_Deconv_%s_%s.png', versionName, name));
        exportapp(app.fig, file);
        assert(isfile(file), 'Screenshot was not generated: %s.', file);
        fprintf('Exported %s\n', file);
    end
end
