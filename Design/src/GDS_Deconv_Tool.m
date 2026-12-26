function app = GDS_Deconv_Tool()
%GDS_DECONV_TOOL GDS Deconv - MRI-CRAS Depth Profile Reconstruction Tool.
%   GUI for the paper's MRI-CRAS inverse framework:
%     Tab 1  Experimental Deconvolution  (MRI_CRA_total_final_real_1.m)
%     Tab 2  Forward Model Comparison    (manual physical parameters)
%     Tab 3  Simulation                   (MRI_CRA_total_final.m / Gaussion_noise.m)
%   Accepts depth-intensity profiles from glow discharge spectrometry (GDS),
%   including GDMS and GDOES. GA searches a TV-Tikhonov pair per inverse stage.
%
%   State (params, layer structure, data) is shared across tabs; handlers
%   are NESTED functions so they share `app`.

app = struct();
app.version = 'v1.1.0';

% engine functions must be reachable no matter how MATLAB was started
% (fixes "undefined function build_layers" when launching from src/ only)
addpath(fullfile(fileparts(mfilename('fullpath')), 'engine'));
app.stopFlag = false;
app.noise = 0;                                   % M3 Gaussian SD
app.seed  = 0;                                   % M3 noise seed

app.data = struct('T', [], 'file', '', 'zCol', 0, 'iCol', 0, ...
                  'rawZ', [], 'rawI', []);

% shared parameter state (default = paper real-data set)
app.P = struct('inddis',1, 'w',1e-5, 'lambda',1e-5, 'sig0',2.5, 'sigk',0.014, ...
    'sigc',0.05, 'cons',35, 'sigModel','linear', 'b',6, 'p',1.11, 'q',2, ...
    'aC',0.37, 'bC',0.18, 'aM',0.12, 'bM',0.62, 'maxGC',500, 'maxGM',500, ...
    'regMode','manual', 'gaN',40, 'gaIter',20, ...
    'aMin',0.01, 'aMax',0.5, 'bMin',0.01, 'bMax',0.3);
app.tn = [25.9 24.7 26.5 24.0 26.9 24.3 26.6 25.2 27.4 25.4 27.2 25.1 27.8 25.9 27.8 105];
app.firstHigh = [true true false];               % per module (M1/M2/M3)

% ---- window: screen-capped size, centered on the primary display ----
% (explicit centering: movegui proved unreliable here, windows drifted off-screen)
ss = get(groot, 'ScreenSize');
W  = min(1300, ss(3) - 100);
H  = min(920,  ss(4) - 100);   % -100 still clears the taskbar at 125% scale
app.fig = uifigure('Name', sprintf('GDS Deconv %s - MRI-CRAS Depth Profile Reconstruction', app.version), ...
    'Position', [ss(1) + max(20, (ss(3)-W)/2), ss(2) + max(20, (ss(4)-H)/2), W, H]);

% tabgroup parented to the figure with EXPLICIT normalized position:
% neither uigridlayout cells nor AutoResizeChildren stretch it reliably on R2023b
app.tg = uitabgroup(app.fig);
app.tg.Units = 'normalized';
app.tg.Position = [0 0 1 1];
app.tabExp = uitab(app.tg, 'Title', 'Experimental Deconvolution');
app.tabFit = uitab(app.tg, 'Title', 'Forward Model Comparison');
app.tabSim = uitab(app.tg, 'Title', 'Simulation');

app.ui = struct( ...
    'imp',    repmat(struct('lblFile',[],'ddZ',[],'ddI',[],'btnLoad',[]), 1, 0), ...
    'lay',    repmat(struct('tbl',[],'chk',[],'lblTot',[],'mod',[]),      1, 0), ...
    'phys',   repmat(struct('edits',struct(),'ddModel',[]),                1, 0), ...
    'reg',    repmat(struct('edits',struct(),'ddMode',[],'editsG',[]),    1, 0), ...
    'sim',    repmat(struct('edits',struct()),                             1, 0), ...
    'runs',   repmat(struct('btnRun',[],'btnStop',[],'mod',[]),           1, 0));
app.ui.curves = {[], [], []};    % per-tab curve checkboxes (handle arrays)
app.ui.preset = {};                                % plain cell (handles)
app.panels = repmat(struct('ax', [], 'txtStatus', []), 1, 3);
app.lastPlot = {[], [], []};                        % per-tab curves for export

app.panels(1) = buildTab(app.tabExp, 1);
app.panels(2) = buildTab(app.tabFit, 2);
app.panels(3) = buildTab(app.tabSim, 3);
app.loadDirect = @loadDataDirect;                   % live handle (shares state)
app.exportDirect = @writeSeries;                    % scripting / test hook
app.getPlot = @getPlot;                             % live read of lastPlot{t}
syncAll();

    % ================================================================ BUILD
    function P = buildTab(tab, mod)             % mod = 1/2/3
        P = struct('ax', [], 'txtStatus', []);
        gl = uigridlayout(tab);
        gl.Padding = [8 8 8 8];   gl.ColumnWidth = {560, '1x'};
        gl.RowHeight = {'1x'};    gl.ColumnSpacing = 10;

        % left column: every row hugs its content; scrolls if the window
        % is too short to show all panels (nothing can be clipped away)
        left = uigridlayout(gl);
        left.Padding = [0 0 0 0];  left.ColumnWidth = {'1x'};
        left.RowSpacing = 4;       left.Scrollable = 'on';

        right = uigridlayout(gl);
        right.Padding = [0 0 0 0]; right.ColumnWidth = {'1x'};
        right.RowHeight = {'1x', 28, 24, 16, 110};   % plot flexes; log fully visible

        % ---- preset row ----
        pg = uigridlayout(left);
        pg.Padding = [0 0 0 0];      % zero padding: row height goes to the control
        pg.ColumnWidth = {52, '1x'};  pg.RowHeight = {22};  pg.Layout.Row = 1;
        lbl = uilabel(pg, 'Text', 'Preset:', 'FontSize', 10);
        lbl.Layout.Row = 1;
        dd = uidropdown(pg, 'FontSize', 10, 'Items', {'(custom)', ...
            'Real-data GDMS (M1)', 'Forward model comparison (M2)', ...
            '3 nm simulation (M3)', 'Noisy simulation (M3)'}, ...
            'ValueChangedFcn', @(s,~) onPreset(s.Value));
        dd.Layout.Row = 1;  dd.Layout.Column = 2;
        app.ui.preset{end+1} = dd; %#ok<AGROW>

        r = 2;
        if mod <= 2                              % ---- data import (M1/M2) ----
            buildImportGroup(left, r);           r = r + 1;
        end
        buildLayerGroup(left, r, mod);           r = r + 1;   % ---- layers ----
        buildPhysGroup(left, r);                 r = r + 1;   % ---- physics ----
        if mod == 3
            buildSimGroup(left, r);              r = r + 1;   % ---- noise ----
        end
        if mod ~= 2                              % M2 runs forward comparison only
            buildRegGroup(left, r);              r = r + 1;   % ---- reg params ----
        end
        buildRunRow(left, r, mod);               % ---- RUN / Stop ----
        left.RowHeight = repmat({'fit'}, 1, r);   % auto-height rows (set last)
        left.RowHeight{1}   = 30;                 % plain grids inflate 'fit' rows
        left.RowHeight{end} = 30;

        % ---- right column ----
        P.ax = uiaxes(right, 'FontSize', 10);
        P.ax.Layout.Row = 1;
        title(P.ax, 'Result');
        xlabel(P.ax, 'Depth z (nm)');  ylabel(P.ax, 'Normalised intensity (a.u.)');

        eg = uigridlayout(right);                    % export buttons row
        eg.Padding = [0 0 0 0];                      % full height to the buttons
        eg.Layout.Row = 2;  eg.ColumnWidth = {'1x', '1x'};  eg.RowHeight = {26};
        be = uibutton(eg, 'push', 'Text', 'Export Plot', 'FontSize', 9, ...
            'ButtonPushedFcn', @onExportPlot);
        be.Layout.Column = 1;
        bd = uibutton(eg, 'push', 'Text', 'Export Data', 'FontSize', 9, ...
            'ButtonPushedFcn', @onExportData);
        bd.Layout.Column = 2;

        cn = curveLabels(mod);                       % curve show/hide checkboxes
        cg = uigridlayout(right);
        cg.Padding = [0 0 0 0];                      % full height to the boxes
        cg.Layout.Row = 3;  cg.ColumnWidth = repmat({'fit'}, 1, numel(cn));
        cg.RowHeight = {26};
        cbCell = cell(1, numel(cn));
        for k2 = 1:numel(cn)
            cb = uicheckbox(cg, 'Text', cn{k2}, 'FontSize', 10, 'Value', true, ...
                'ValueChangedFcn', @(s, ~) onCurveToggle(mod, k2, s));
            cb.Layout.Column = k2;
            cbCell{k2} = cb;
        end
        app.ui.curves{mod} = [cbCell{:}];            % handle array (never from [])

        lt = uilabel(right, 'Text', 'Status / Log', 'FontWeight', 'bold', 'FontSize', 10);
        lt.Layout.Row = 4; %#ok<NASGU>
        P.txtStatus = uitextarea(right, 'FontName', 'Consolas', 'FontSize', 9, 'Editable', 'off');
        P.txtStatus.Layout.Row = 5;
        P.txtStatus.Value = {'Ready.'};
    end

    function buildImportGroup(left, row)
        gp = uipanel(left, 'Title', 'Data Import', 'FontSize', 10);
        gp.Layout.Row = row;
        ig = uigridlayout(gp);
        ig.Padding = [10 3 10 4];  ig.ColumnWidth = {80, '1x', 14, 80, '1x'};
        ig.RowSpacing = 5;  ig.RowHeight = {22, 22, 26};

        b = uibutton(ig, 'push', 'Text', 'Browse...', 'FontSize', 10, 'ButtonPushedFcn', @onBrowse);
        b.Layout.Row = 1;  b.Layout.Column = 1;
        g = struct();
        g.lblFile = uilabel(ig, 'Text', '(no file)', 'FontName', 'Consolas', ...
            'FontSize', 9, 'HorizontalAlignment', 'left');
        g.lblFile.Layout.Row = 1;  g.lblFile.Layout.Column = [2 5];

        l = uilabel(ig, 'Text', 'z column:', 'FontSize', 10, 'HorizontalAlignment', 'right');
        l.Layout.Row = 2;  l.Layout.Column = 1;
        g.ddZ = uidropdown(ig, 'FontSize', 10, 'ValueChangedFcn', @(s,~) setCol('z', s.Value));
        g.ddZ.Layout.Row = 2;  g.ddZ.Layout.Column = 2;
        l = uilabel(ig, 'Text', 'I column:', 'FontSize', 10, 'HorizontalAlignment', 'right');
        l.Layout.Row = 2;  l.Layout.Column = 4;
        g.ddI = uidropdown(ig, 'FontSize', 10, 'ValueChangedFcn', @(s,~) setCol('i', s.Value));
        g.ddI.Layout.Row = 2;  g.ddI.Layout.Column = 5;

        g.btnLoad = uibutton(ig, 'push', 'Text', 'Load && Preview', ...
            'FontSize', 10, 'FontWeight', 'bold', 'ButtonPushedFcn', @onLoadPreview);
        g.btnLoad.Layout.Row = 3;  g.btnLoad.Layout.Column = [1 5];
        app.ui.imp(end+1) = g; %#ok<AGROW>
    end

    function buildLayerGroup(left, row, mod)
        titles = {'Reference Layer Structure (nm)', 'Model Layer Structure (nm)', ...
                  'Ground-truth Layer Structure (nm)'};
        gp = uipanel(left, 'Title', titles{mod}, 'FontSize', 10);
        gp.Layout.Row = row;
        lg = uigridlayout(gp);
        lg.Padding = [10 2 10 3];  lg.ColumnWidth = {'1x'};
        lg.RowHeight = {150, 32, 20};  lg.RowSpacing = 4;

        g = struct();
        g.tbl = uitable(lg, 'ColumnName', {'Thickness'}, 'ColumnWidth', {170}, ...
            'ColumnEditable', true, 'ColumnFormat', {'numeric'}, ...
            'CellEditCallback', @onLayerEdit);
        g.tbl.Layout.Row = 1;

        bg = uigridlayout(lg);
        bg.Padding = [0 0 0 0];                      % full height to the buttons
        bg.Layout.Row = 2;  bg.ColumnWidth = {72, 72, 105, '1x'};  bg.RowHeight = {26};
        bA = uibutton(bg, 'push', 'Text', '+ Layer', 'FontSize', 9, 'ButtonPushedFcn', @(~,~) onLayerAdd);
        bA.Layout.Column = 1;
        bD = uibutton(bg, 'push', 'Text', '- Layer', 'FontSize', 9, 'ButtonPushedFcn', @(~,~) onLayerDel);
        bD.Layout.Column = 2;
        g.chk = uicheckbox(bg, 'Text', '1st layer = 1', 'FontSize', 9, ...
            'ValueChangedFcn', @(s,~) setFirstHigh(mod, s.Value));
        g.chk.Layout.Column = 4;

        g.lblTot = uilabel(lg, 'Text', '', 'FontSize', 9, 'FontColor', [0.2 0.2 0.2]);
        g.lblTot.Layout.Row = 3;
        if mod == 1
            guidance = ['Match total depth to the data. Individual layers define a reference,\n' ...
                        'not an inverse prior. Reference RMSE measures true error only\n' ...
                        'when the reference is the known ground truth.'];
            g.tbl.Tooltip = sprintf(guidance);
            g.lblTot.Tooltip = g.tbl.Tooltip;
        end
        g.mod = mod;
        app.ui.lay(end+1) = g; %#ok<AGROW>
    end

    function buildPhysGroup(left, row)
        gp = uipanel(left, 'Title', 'Physical Parameters', 'FontSize', 10);
        gp.Layout.Row = row;
        ig = uigridlayout(gp);
        ig.Padding = [8 2 8 4];  ig.RowSpacing = 3;
        % spacers get force-stretched by fit-panels, so keep totals well under 560
        ig.ColumnWidth = {58, 80, 6, 58, 80, 6, 58, 80};    % 3 label+field pairs
        ig.RowHeight = {24, 24, 24, 24};

        g = struct('edits', struct());
        pos = {'w','lambda','sig0'; 'sigk','sigc','cons'; 'b','p','q'};
        for r = 1:3
            for c = 1:3
                f = pos{r,c};
                l = uilabel(ig, 'Text', [f ':'], 'FontSize', 9, 'HorizontalAlignment', 'right');
                l.Layout.Row = r;  l.Layout.Column = 3*c-2;
                e = uieditfield(ig, 'numeric', 'ValueDisplayFormat', '%.6g', ...
                    'FontSize', 9, 'ValueChangedFcn', @(~,~) onParamChange());
                e.Layout.Row = r;  e.Layout.Column = 3*c-1;
                g.edits.(f) = e;
            end
        end
        l = uilabel(ig, 'Text', 'inddis:', 'FontSize', 9, 'HorizontalAlignment', 'right');
        l.Layout.Row = 4;  l.Layout.Column = 1;
        e = uieditfield(ig, 'numeric', 'ValueDisplayFormat', '%.6g', ...
            'FontSize', 9, 'ValueChangedFcn', @(~,~) onParamChange());
        e.Layout.Row = 4;  e.Layout.Column = 2;
        g.edits.inddis = e;
        l = uilabel(ig, 'Text', 'sigma(z):', 'FontSize', 9, 'HorizontalAlignment', 'right');
        l.Layout.Row = 4;  l.Layout.Column = 4;
        g.ddModel = uidropdown(ig, 'Items', {'linear','const','sqrt','exp'}, ...
            'FontSize', 9, 'ValueChangedFcn', @(~,~) onParamChange());
        g.ddModel.Layout.Row = 4;  g.ddModel.Layout.Column = 5;
        app.ui.phys(end+1) = g; %#ok<AGROW>
    end

    function buildRegGroup(left, row)
        gp = uipanel(left, 'Title', 'Deconvolution & Optimization', 'FontSize', 10);
        gp.Layout.Row = row;
        ig = uigridlayout(gp);
        ig.Padding = [8 2 8 4];  ig.RowSpacing = 3;
        % spacers get force-stretched by fit-panels, so keep totals well under 560
        ig.ColumnWidth = {58, 80, 6, 58, 80, 6, 58, 80};    % 3 label+field pairs
        ig.RowHeight = {24, 24, 24, 24};

        g = struct('edits', struct());
        l = uilabel(ig, 'Text', 'mode:', 'FontSize', 9, 'HorizontalAlignment', 'right');
        l.Layout.Row = 1;  l.Layout.Column = 1;
        g.ddMode = uidropdown(ig, 'Items', {'manual','GA'}, 'FontSize', 9, ...
            'ValueChangedFcn', @(~,~) onParamChange());
        g.ddMode.Layout.Row = 1;  g.ddMode.Layout.Column = 2;
        l = uilabel(ig, 'Text', 'max iters:', 'FontSize', 9, 'HorizontalAlignment', 'right');
        l.Layout.Row = 1;  l.Layout.Column = 4;
        g.editsG = struct();
        g.editsG.maxGen = uieditfield(ig, 'numeric', 'ValueDisplayFormat', '%.6g', ...
            'FontSize', 9, 'ValueChangedFcn', @(~,~) onParamChange());
        g.editsG.maxGen.Layout.Row = 1;  g.editsG.maxGen.Layout.Column = 5;

        pf = {'aC','bC','aM','bM','gaN','gaIter','aMin','aMax','bMin','bMax'};
        pl = {'\alpha CRAS', '\beta CRAS', '\alpha MRI', '\beta MRI', ...
              'GA pop', 'GA gen', '\alpha min', '\alpha max', ...
              '\beta min', '\beta max'};                    % paper-style names
        for k = 1:numel(pf)
            f = pf{k};
            r = 1 + floor((k-1)/3);  c = 1 + rem(k-1, 3);
            l = uilabel(ig, 'Text', [pl{k} ':'], 'FontSize', 9, ...
                'HorizontalAlignment', 'right', 'Interpreter', 'tex');
            l.Layout.Row = r+1;  l.Layout.Column = 3*c-2;
            e = uieditfield(ig, 'numeric', 'ValueDisplayFormat', '%.6g', ...
                'FontSize', 9, 'ValueChangedFcn', @(~,~) onParamChange());
            e.Layout.Row = r+1;  e.Layout.Column = 3*c-1;
            g.edits.(f) = e;
        end

        app.ui.reg(end+1) = g; %#ok<AGROW>
    end

    function buildRunRow(left, row, mod)
        rg = uigridlayout(left);
        rg.Padding = [0 0 0 0];                      % full height to the buttons
        rg.Layout.Row = row;  rg.ColumnWidth = {'1x', '1x'};  rg.RowHeight = {30};
        g = struct('mod', mod);
        g.btnRun = uibutton(rg, 'push', 'Text', 'RUN', 'FontWeight', 'bold', ...
            'FontSize', 10, 'BackgroundColor', [0.85 1 0.85], 'ButtonPushedFcn', @onRun);
        g.btnRun.Layout.Column = 1;
        g.btnStop = uibutton(rg, 'push', 'Text', 'Stop', 'FontSize', 10, ...
            'BackgroundColor', [1 0.9 0.9], 'ButtonPushedFcn', @onStop);
        g.btnStop.Layout.Column = 2;
        app.ui.runs(end+1) = g; %#ok<AGROW>
    end

    function buildSimGroup(left, row)
        gp = uipanel(left, 'Title', 'Noise (Simulation)', 'FontSize', 10);
        gp.Layout.Row = row;
        ig = uigridlayout(gp);
        ig.Padding = [8 2 8 4];  ig.ColumnWidth = {72, 86, 10, 72, 86};  ig.RowHeight = {24};
        g = struct('edits', struct());
        l = uilabel(ig, 'Text', 'SD:', 'FontSize', 9, 'HorizontalAlignment', 'right');
        l.Layout.Row = 1;  l.Layout.Column = 1;
        g.edits.noise = uieditfield(ig, 'numeric', 'Value', app.noise, ...
            'ValueDisplayFormat', '%.6g', 'FontSize', 9, ...
            'ValueChangedFcn', @(s,~) setNoise(s.Value));
        g.edits.noise.Layout.Row = 1;  g.edits.noise.Layout.Column = 2;
        l = uilabel(ig, 'Text', 'seed:', 'FontSize', 9, 'HorizontalAlignment', 'right');
        l.Layout.Row = 1;  l.Layout.Column = 3;
        g.edits.seed = uieditfield(ig, 'numeric', 'Value', app.seed, ...
            'ValueDisplayFormat', '%.6g', 'FontSize', 9, ...
            'ValueChangedFcn', @(s,~) setSeed(s.Value));
        g.edits.seed.Layout.Row = 1;  g.edits.seed.Layout.Column = 4;
        app.ui.sim(end+1) = g; %#ok<AGROW>
    end

    % ============================================================== ACTIONS
    function onBrowse(~, ~)
        [f, p] = uigetfile({'*.xlsx;*.csv;*.txt;*.dat', 'Data files'; '*.*', 'All files'}, ...
                           'Select depth-profile data');
        if isequal(f, 0), return; end
        fname = fullfile(p, f);
        try
            T = readtable(fname, 'VariableNamingRule', 'preserve');
        catch ME
            uialert(app.fig, ['Could not read file:' newline errMsg(ME)], 'Read error', 'Icon', 'error');
            return
        end
        app.data.T = T;  app.data.file = fname;
        names = T.Properties.VariableNames;
        numIdx = find(varfun(@isnumeric, T, 'OutputFormat', 'uniform'));
        if numel(numIdx) >= 2, zc = numIdx(1); ic = numIdx(2);
        elseif numel(numIdx) == 1, zc = numIdx(1); ic = zc;
        else, zc = 1; ic = 1; end
        app.data.zCol = zc;  app.data.iCol = ic;
        labels = arrayfun(@(k) sprintf('%d - %s', k, names{k}), 1:numel(names), 'UniformOutput', false);
        for k = 1:numel(app.ui.imp)
            g = app.ui.imp(k);
            g.ddZ.Items = labels; g.ddZ.ItemsData = 1:numel(names); g.ddZ.Value = zc;
            g.ddI.Items = labels; g.ddI.ItemsData = 1:numel(names); g.ddI.Value = ic;
            g.lblFile.Text = shorten(f, 38);
        end
        setStatus(sprintf('Loaded: %s\n  %d rows x %d cols. Depth col %d, intensity col %d.', ...
            fname, height(T), width(T), zc, ic));
    end

    function onLoadPreview(~, ~)
        P = app.panels(currentTab());
        if isempty(app.data.T)
            uialert(app.fig, 'Browse and select a data file first.', 'No data', 'Icon', 'warning');
            return
        end
        try
            z = app.data.T{:, app.data.zCol};  ity = app.data.T{:, app.data.iCol};
            assert(isnumeric(z) && isnumeric(ity), 'Selected columns must be numeric.');
        catch ME
            uialert(app.fig, errMsg(ME), 'Invalid column', 'Icon', 'error');  return
        end
        app.data.rawZ = z;  app.data.rawI = ity;
        plot(P.ax, z, ity, '-', 'LineWidth', 1);
        title(P.ax, shorten(basename(app.data.file), 45));
        xlabel(P.ax, sprintf('Depth z (col %d)', app.data.zCol));
        ylabel(P.ax, sprintf('Intensity (col %d)', app.data.iCol));
        setStatus(sprintf('Preview: %d points. z in [%.4g, %.4g], I in [%.4g, %.4g].', ...
            numel(z), min(z,[],'omitnan'), max(z,[],'omitnan'), ...
            min(ity,[],'omitnan'), max(ity,[],'omitnan')));
    end

    function onLayerEdit(~, ev)
        app.tn(ev.Indices(1)) = ev.NewData;
        layerSync();
        setStatus(sprintf('Layer %d thickness -> %g. Total = %g nm (%d layers).', ...
            ev.Indices(1), ev.NewData, sum(app.tn), numel(app.tn)));
    end

    function onLayerAdd(~, ~)
        app.tn(end+1) = round(median(app.tn)); %#ok<AGROW>
        layerSync();
    end

    function onLayerDel(~, ~)
        if numel(app.tn) > 1, app.tn(end) = []; end
        layerSync();
    end

    function onParamChange()
        for k = 1:numel(app.ui.phys)                 % read + propagate
            g = app.ui.phys(k);
            fn = fieldnames(g.edits);
            for j = 1:numel(fn)
                app.P.(fn{j}) = g.edits.(fn{j}).Value;
            end
            app.P.sigModel = g.ddModel.Value;
        end
        for k = 1:numel(app.ui.reg)
            g = app.ui.reg(k);
            fn = fieldnames(g.edits);
            for j = 1:numel(fn)
                app.P.(fn{j}) = g.edits.(fn{j}).Value;
            end
            app.P.maxGC = g.editsG.maxGen.Value;  app.P.maxGM = g.editsG.maxGen.Value;
            app.P.regMode = g.ddMode.Value;
        end
        syncAll();
    end

    function onPreset(v)
        switch v
            case 'Real-data GDMS (M1)'
                app.P = setp(app.P, 1,1e-5,1e-5,2.5,0.014,0.05,35,6,1.11,2, ...
                             0.37,0.18,0.12,0.62,500);
                app.tn = [25.9 24.7 26.5 24.0 26.9 24.3 26.6 25.2 27.4 25.4 27.2 25.1 27.8 25.9 27.8 105];
            case 'Forward model comparison (M2)'
                app.P = setp(app.P, 1,1e-5,1e-5,5.6,0.02369,0.05,5,36.8,0,2, ...
                             0.01,0.2,0.12,0.62,500);
                app.tn = [25.9 24.7 26.5 24.0 26.9 24.3 26.6 25.2 27.4 25.4 27.2 25.1 27.8 25.9 27.8 105];
            case '3 nm simulation (M3)'
                app.P = setp(app.P, 0.1,1e-5,1e-5,1.5,0.01,0.05,5,2,2,2, ...
                             5e-11,5.7e-11,8.4e-5,8.9e-5,300);
                app.tn = [3*ones(1,6), 10];
                app.noise = 0;
            case 'Noisy simulation (M3)'
                app.P = setp(app.P, 0.1,1e-3,1e-3,0.6,0.06,0.05,5,5,1.2,2, ...
                             1e-1,1e-5,0.1,1,300);
                app.tn = [3*ones(1,6), 10];
                app.noise = 0.03;
        end
        syncAll();
        setStatus(sprintf('Preset applied: %s\n  inddis=%g, sigma model=%s, %d layers, total %g nm.', ...
            v, app.P.inddis, app.P.sigModel, numel(app.tn), sum(app.tn)));
    end

    function P = setp(P, dd, wv, lv, s0, sk, sc, cons, bv, pv, qv, aC, bC, aM, bM, mg)
        P.inddis=dd; P.w=wv; P.lambda=lv; P.sig0=s0; P.sigk=sk; P.sigc=sc; P.cons=cons;
        P.b=bv; P.p=pv; P.q=qv; P.aC=aC; P.bC=bC; P.aM=aM; P.bM=bM; P.maxGC=mg; P.maxGM=mg;
    end

    function onStop(~, ~)
        app.stopFlag = true;
        setStatus('Stop requested - finishing current step...');
    end

    function onRun(~, ~)
        app.stopFlag = false;
        mod = currentTab();
        try
            if mod == 1,      runM1();
            elseif mod == 2,  runM2();
            else,             runM3();
            end
        catch ME
            uialert(app.fig, errMsg(ME), 'Run failed', 'Icon', 'error');
            setStatus(['ERROR: ' errMsg(ME)]);
        end
    end

    % ============================================================== RUNNERS
    function runM1()
        needData();
        setStatus('M1: building matrices...');  drawnow;
        S = prepCommon(1);
        if strcmp(app.P.regMode, 'GA')
            [aC, bC] = gaCRAS(S);
            [fC, ic1] = deconv_step(S.A, S.dataI, aC, bC, app.P.inddis, ...
                                    S.wide, app.P.maxGC, true, false);
        else
            aC = app.P.aC;  bC = app.P.bC;
            [fC, ic1] = deconv_step(S.A, S.dataI, aC, bC, app.P.inddis, ...
                                    S.wide, app.P.maxGC, true, false);
        end
        setStatus('M1: MRI deconvolution...');  drawnow;
        if strcmp(app.P.regMode, 'GA')
            [aM, bM] = gaMRI(S, fC);
        else
            aM = app.P.aM;  bM = app.P.bM;
        end
        [fM, ic2] = deconv_step(S.c, fC, aM, bM, app.P.inddis, S.wide, ...
                                app.P.maxGM, true, true);
        sec = S.A*(S.c*fM*app.P.inddis)*app.P.inddis;
        e1 = 100*sqrt(mean((fC - S.I_MRI).^2));
        e2 = 100*sqrt(mean((fM - S.y).^2));
        e3 = 100*sqrt(mean((sec - S.dataI).^2));
        P = app.panels(1);
        plotResult(1, P.ax, S, S.dataI, fM, sec);
        setStatus(sprintf(['M1 done (CRAS: alpha=%.4g, beta=%.4g;  MRI: alpha=%.4g, beta=%.4g)\n' ...
            '  CRAS-stage reference RMSE  = %.4g %%  (%d CRAS iters)\n' ...
            '  Final-profile reference RMSE = %.4g %%  (%d MRI iters)\n' ...
            '  Re-convolution RMSE vs measured data = %.4g %%'], ...
            aC, bC, aM, bM, e1, ic1.genRun, e2, ic2.genRun, e3));
    end

    function runM2()
        needData();
        setStatus('M2: building matrices...');  drawnow;
        S = prepCommon(2);
        fit = S.A*S.I_MRI*app.P.inddis;
        fit(fit>1) = 1;  fit(fit<0) = 0;
        e = 100*sqrt(mean((fit - S.dataI).^2));
        P = app.panels(2);
        plotResult(2, P.ax, S, S.dataI, [], fit);
        title(P.ax, 'Forward convolution vs experimental data');
        setStatus(sprintf(['M2 done. Forward convolution RMSE = %.4g %%\n' ...
            '  b=%g, p=%g, sig0=%g, sigk=%g, cons=%g, sigma model=%s'], ...
            e, app.P.b, app.P.p, app.P.sig0, app.P.sigk, app.P.cons, app.P.sigModel));
    end

    function runM3()
        setStatus('M3: building matrices...');  drawnow;
        S = prepCommon(3);
        I0 = S.A*S.I_MRI*app.P.inddis;                  % clean convolved profile
        rng(app.seed);
        noisy = I0 + app.noise*randn(size(I0));
        noisy(noisy>1) = 1;  noisy(noisy<0) = 0;
        S.dataI = noisy;                                % GA fitness target
        if strcmp(app.P.regMode, 'GA')
            [aC, bC] = gaCRAS(S);
        else
            aC = app.P.aC;  bC = app.P.bC;
        end
        [fC, ic1] = deconv_step(S.A, noisy, aC, bC, app.P.inddis, S.wide, ...
                                app.P.maxGC, true, false);
        if strcmp(app.P.regMode, 'GA')
            [aM, bM] = gaMRI(S, fC);
        else
            aM = app.P.aM;  bM = app.P.bM;
        end
        [fM, ic2] = deconv_step(S.c, fC, aM, bM, app.P.inddis, S.wide, ...
                                app.P.maxGM, true, true);
        sec = S.A*(S.c*fM*app.P.inddis)*app.P.inddis;
        e1 = 100*sqrt(mean((fC - S.I_MRI).^2));
        e2 = 100*sqrt(mean((fM - S.y).^2));
        e3 = 100*sqrt(mean((sec - I0).^2));
        P = app.panels(3);
        plotResult(3, P.ax, S, noisy, fM, sec);
        setStatus(sprintf(['M3 done (SD=%g, seed=%g, CRAS: alpha=%.4g, beta=%.4g;  MRI: alpha=%.4g, beta=%.4g)\n' ...
            '  CRAS-stage reference RMSE  = %.4g %%  (%d CRAS iters)\n' ...
            '  Final-profile reference RMSE = %.4g %%  (%d MRI iters)\n' ...
            '  Re-convolution RMSE vs clean synthetic data = %.4g %%'], ...
            app.noise, app.seed, aC, bC, aM, bM, e1, ic1.genRun, e2, ic2.genRun, e3));
    end

    function S = prepCommon(mod)
        [x1, y, wide] = build_layers(app.tn, app.P.inddis, app.firstHigh(mod));
        n = numel(x1);
        c = mri_matrix(app.P.w, app.P.lambda, app.P.sig0, app.P.sigk, app.P.sigc, ...
                       app.P.cons, app.P.sigModel, app.P.inddis, n);
        assert(isequal(size(c), [n n]), ['Resolution window exceeds profile length ' ...
            '(reduce cons or sigma): got %dx%d, expected %dx%d.'], size(c), n, n);
        A = cras_matrix(app.P.b, app.P.p, app.P.q, app.P.inddis, n);
        S = struct('x1',x1, 'y',y, 'wide',wide, 'c',c, 'A',A, ...
                   'I_MRI', c*y*app.P.inddis);
        if mod ~= 3
            [~, S.dataI] = preprocess_data(app.data.rawZ, app.data.rawI, app.P.inddis);
            assert(numel(S.dataI) == n, ...
                ['Data grid (%d points, z up to %g) does not match layer structure ' ...
                '(%d points, total %g nm). Adjust layer thicknesses so the total ' ...
                'equals the data depth.'], numel(S.dataI), ...
                max(app.data.rawZ,[],'omitnan'), n, wide);
        end
    end

    function [aC, bC] = gaCRAS(S)
        setStatus('GA: optimizing CRAS (alpha, beta)...');  drawnow;
        bp = ga_optimize(@(a,b) fitCRAS(S, a, b), gaOpts());
        app.P.aC = bp(1);  app.P.bC = bp(2);  syncAll();
        aC = bp(1);  bC = bp(2);
    end

    function [aM, bM] = gaMRI(S, fC)
        setStatus('GA: optimizing MRI (alpha, beta)...');  drawnow;
        bp = ga_optimize(@(a,b) fitMRI(S, fC, a, b), gaOpts());
        app.P.aM = bp(1);  app.P.bM = bp(2);  syncAll();
        aM = bp(1);  bM = bp(2);
    end

    function opts = gaOpts()
        opts = struct('N', app.P.gaN, 'iter', app.P.gaIter, ...
            'range', [app.P.aMin app.P.aMax; app.P.bMin app.P.bMax], ...
            'stopFcn', @stopRequested, 'progressFcn', @gaProgress);
    end

    function f = fitCRAS(S, a, b)
        fo = deconv_step(S.A, S.dataI, a, b, app.P.inddis, S.wide, 20, false, false);
        f = 1/((100*sqrt(mean((S.A*fo*app.P.inddis - S.dataI).^2))) + 1e-4);
    end

    function f = fitMRI(S, fC, a, b)
        fo = deconv_step(S.c, fC, a, b, app.P.inddis, S.wide, 20, false, false);
        sec = S.A*(S.c*fo*app.P.inddis)*app.P.inddis;
        f = 1/((100*sqrt(mean((sec - S.dataI).^2))) + 1e-4);
    end

    % ============================================================== HELPERS
    function needData()
        assert(~isempty(app.data.rawZ), 'Load experimental data first (Browse -> Load).');
    end

    function m = errMsg(ME)
        % English-only display: on a non-English MATLAB the locale message is
        % replaced by a generic English line carrying the error id; the full
        % report (with stack) always goes to the command window for debugging.
        fprintf(2, '%s\n', ME.getReport());
        if all(double(char(ME.message)) < 128)     % pure ASCII = English locale text
            m = ME.message;
        else
            m = sprintf(['MATLAB error <%s> occurred. ' ...
                'Details were printed in the MATLAB command window.'], ME.identifier);
        end
    end

    function onExportPlot(~, ~)
        P = app.panels(currentTab());
        [f, p] = uiputfile({'*.png', 'PNG image'; '*.jpg', 'JPEG image'; ...
                           '*.tif', 'TIFF image'}, 'Export plot');
        if isequal(f, 0), return; end
        fname = fullfile(p, f);
        lgd = legend(P.ax);
        try
            if isempty(lgd)
                exportgraphics(P.ax, fname, 'Resolution', 150);
            else
                exportgraphics([P.ax, lgd], fname, 'Resolution', 150);
            end
        catch
            exportgraphics(P.ax, fname, 'Resolution', 150);
        end
        setStatus(sprintf('Plot exported: %s', fname));
    end

    function onExportData(~, ~)
        t = currentTab();
        L = app.lastPlot{t};
        if isempty(L)
            uialert(app.fig, 'Run a module first - there are no curves to export.', ...
                'No data', 'Icon', 'warning');
            return
        end
        labels = curveLabels(t);
        [~, indices] = ismember(L.names, curveNames(t));
        [indx, ok] = listdlg('Name', 'Select curves to export', ...
            'ListString', labels(indices), 'InitialValue', find(prefSel(L.names)), ...
            'SelectionMode', 'multiple', 'PromptString', 'Curves:', ...
            'OKString', 'Export', 'CancelString', 'Cancel', 'ListSize', [220 108]);
        if ~ok || isempty(indx), return; end
        prefSave(L.names, indx);
        [f, p] = uiputfile({'*.xlsx', 'Excel workbook'; '*.csv', 'CSV file'; ...
                           '*.txt', 'Text file (tab-separated)'}, 'Export data');
        if isequal(f, 0), return; end
        fname = fullfile(p, f);
        writeSeries(t, indx, fname);
        setStatus(sprintf('Data exported: %s  (%d curves).', fname, numel(indx)));
    end

    function writeSeries(t, indx, fname)            % also the test hook
        L = app.lastPlot{t};
        T = table(L.x, 'VariableNames', {'z_nm'});
        for i = indx(:)'
            T.(strrep(L.names{i}, ' ', '_')) = L.ys{i}(:);   % names are plain words
        end
        ext = regexp(fname, '\.(\w+)$', 'tokens', 'once');
        if isempty(ext), ext = {''}; end
        switch lower(ext{1})
            case 'txt'
                writetable(T, fname, 'Delimiter', '\t');
            otherwise                              % xlsx / csv
                writetable(T, fname);
        end
    end

    function sel = prefSel(names)                   % remembered selection
        sel = true(size(names));                    % default: everything
        if ispref('GDS_Deconv_Tool', 'exportSeries')
            p = getpref('GDS_Deconv_Tool', 'exportSeries');
            for i = 1:numel(names)
                j = find(strcmp(p.names, names{i}), 1);
                if ~isempty(j), sel(i) = p.on(j); end
            end
        end
    end

    function prefSave(names, indx)
        on = false(size(names));  on(indx) = true;
        setpref('GDS_Deconv_Tool', 'exportSeries', struct('names', {names}, 'on', on));
    end

    function plotResult(mod, ax, S, dataLine, fM, sec)
        % Keep the original series names for export and saved preferences:
        %   M1 & M3 : data, layer structure, second convolution, deconvolution
        %   M2      : data, layer structure, fitting
        hold(ax, 'on');
        leg = {};  ys = {};  hpCell = {};
        if ~isempty(dataLine)
            hpCell{end+1} = plot(ax, S.x1, dataLine, '.', 'MarkerSize', 4, ...
                                 'Color', [0 0.55 0]);
            leg{end+1} = 'data';                ys{end+1} = dataLine; %#ok<AGROW>
        end
        hpCell{end+1} = stairs(ax, S.x1, S.y, 'k--', 'LineWidth', 1);
        leg{end+1} = 'layer structure';          ys{end+1} = S.y; %#ok<AGROW>
        if ~isempty(sec)
            hpCell{end+1} = plot(ax, S.x1, sec, 'b-', 'LineWidth', 1);
            if mod == 2, nm = 'fitting'; else, nm = 'second convolution'; end
            leg{end+1} = nm;                     ys{end+1} = sec; %#ok<AGROW>
        end
        if ~isempty(fM)
            hpCell{end+1} = plot(ax, S.x1, fM, 'r-', 'LineWidth', 1.2);
            leg{end+1} = 'deconvolution';        ys{end+1} = fM; %#ok<AGROW>
        end
        hold(ax, 'off');
        hp = [hpCell{:}];                        % graphics array (never from [])
        labels = curveLabels(mod);
        [~, indices] = ismember(leg, curveNames(mod));
        lgd = legend(ax, hp, labels(indices));
        lgd.ItemHitFcn = @(~, ev) onLegendHit(mod, ev.Peer);  % click = show/hide
        xlabel(ax, 'Depth z (nm)');
        ylabel(ax, 'Normalised intensity (a.u.)');

        % apply the curve-selection checkboxes (index-aligned with legend)
        cbs = app.ui.curves{mod};
        for i = 1:numel(hp)
            if i <= numel(cbs) && ~cbs(i).Value, hp(i).Visible = 'off'; end
        end

        L = struct();                                % remember curves for export
        L.x = S.x1(:);  L.names = leg;  L.ys = ys;  L.h = hp;
        app.lastPlot{mod} = L;
    end

    function onLegendHit(mod, hLine)               % keep checkbox in sync
        vis = strcmp(hLine.Visible, 'on');         % state BEFORE the toggle
        L = app.lastPlot{mod};
        idx = find(L.h == hLine, 1);
        if vis, hLine.Visible = 'off'; else, hLine.Visible = 'on'; end
        if ~isempty(idx) && idx <= numel(app.ui.curves{mod})
            app.ui.curves{mod}(idx).Value = ~vis;
        end
    end

    function onCurveToggle(mod, i, s)              % checkbox = official state
        L = app.lastPlot{mod};
        if ~isempty(L) && numel(L.h) >= i
            if s.Value, L.h(i).Visible = 'on'; else, L.h(i).Visible = 'off'; end
        end
    end

    function names = curveNames(mod)
        if mod == 2
            names = {'data', 'layer structure', 'fitting'};
        else
            names = {'data', 'layer structure', 'second convolution', 'deconvolution'};
        end
    end

    function labels = curveLabels(mod)
        switch mod
            case 1
                labels = {'measured data', 'reference', 're-convolution', 'reconstruction'};
            case 2
                labels = {'measured data', 'model', 'forward convolution'};
            case 3
                labels = {'synthetic data', 'ground truth', 're-convolution', 'reconstruction'};
        end
    end

    function layerSync()
        for k = 1:numel(app.ui.lay)
            g = app.ui.lay(k);
            g.tbl.Data = app.tn(:);
            g.lblTot.Text = sprintf('%d layers, total %g nm', numel(app.tn), sum(app.tn));
            g.chk.Value = app.firstHigh(g.mod);
        end
    end

    function setFirstHigh(mod, v)
        app.firstHigh(mod) = v;
    end

    function setCol(which, v)
        if strcmp(which, 'z'), app.data.zCol = v; else, app.data.iCol = v; end
    end

    function loadDataDirect(rawZ, rawI, fname)      % scripting / test hook
        app.data.T = table(rawZ, rawI, 'VariableNames', {'z', 'I'});
        app.data.file = fname;
        app.data.zCol = 1;  app.data.iCol = 2;
        app.data.rawZ = rawZ;  app.data.rawI = rawI;
    end

    function L = getPlot(t)                         % scripting / test hook
        L = app.lastPlot{t};
    end

    function setNoise(v), app.noise = v; end
    function setSeed(v),  app.seed  = v; end
    function s = stopRequested(), s = app.stopFlag; end

    function gaProgress(t, it, bf)
        setStatus(sprintf('GA generation %d / %d   best fitness = %.6g', t, it, bf));
        drawnow limitrate;
    end

    function syncAll()
        for k = 1:numel(app.ui.phys)
            g = app.ui.phys(k);
            fn = fieldnames(g.edits);
            for j = 1:numel(fn)
                g.edits.(fn{j}).Value = app.P.(fn{j});
            end
            g.ddModel.Value = app.P.sigModel;
        end
        for k = 1:numel(app.ui.reg)
            g = app.ui.reg(k);
            fn = fieldnames(g.edits);
            for j = 1:numel(fn)
                g.edits.(fn{j}).Value = app.P.(fn{j});
            end
            g.editsG.maxGen.Value = app.P.maxGC;
            g.ddMode.Value = app.P.regMode;
        end
        for k = 1:numel(app.ui.sim)
            g = app.ui.sim(k);
            g.edits.noise.Value = app.noise;  g.edits.seed.Value = app.seed;
        end
        layerSync();
        syncRegEnable();
    end

    function syncRegEnable()
        % GA settings only apply in GA mode: gray them out otherwise
        isGA = strcmp(app.P.regMode, 'GA');
        if isGA, en = 'on'; else, en = 'off'; end
        gaf = {'gaN', 'gaIter', 'aMin', 'aMax', 'bMin', 'bMax'};
        for k = 1:numel(app.ui.reg)
            g = app.ui.reg(k);
            for j = 1:numel(gaf)
                g.edits.(gaf{j}).Enable = en;
            end
        end
    end

    function idx = currentTab()
        idx = find(app.tg.SelectedTab == [app.tabExp, app.tabFit, app.tabSim]);
        if isempty(idx), idx = 1; end
    end

    function setStatus(msg)
        lines = strsplit(strtrim(msg), newline);
        for ti = 1:3
            if ~isempty(app.panels(ti).txtStatus)
                app.panels(ti).txtStatus.Value = lines(:);
            end
        end
    end

    function s = shorten(s, n)
        if numel(s) > n, s = ['...' s(end-n+4:end)]; end
    end

    function b = basename(p)
        [~, b] = fileparts(p);
    end
end
