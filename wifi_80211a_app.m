%% 
function app = wifi_80211a_app()
%WIFI_80211A_APP Programmatic GUI for the IEEE 802.11a OFDM simulator.

rootDir = fileparts(mfilename('fullpath'));
addpath(genpath(rootDir));

scr = get(0, 'ScreenSize');
figW = min(1180, max(900, scr(3) - 80));
figH = min(680, max(540, scr(4) - 120));
figX = max(20, floor((scr(3) - figW) / 2));
figY = max(40, floor((scr(4) - figH) / 2));

fig = uifigure('Name', 'IEEE 802.11a WLAN Physical Layer (OFDM) Simulator', ...
    'Position', [figX figY figW figH], ...
    'Color', [0.96 0.97 0.98]);

outer = uigridlayout(fig, [1 2]);
outer.RowHeight = {'1x'};
outer.ColumnWidth = {435, '1x'};
outer.Padding = [10 10 10 10];
outer.ColumnSpacing = 10;
outer.BackgroundColor = [0.96 0.97 0.98];

%% Left Sidebar: Scrollable Settings Stack + Pinned Execution Footer
leftShell = uigridlayout(outer, [2 1]);
leftShell.Layout.Row = 1;
leftShell.Layout.Column = 1;
leftShell.RowHeight = {'1x', 118};
leftShell.Padding = [0 0 0 0];
leftShell.RowSpacing = 8;
leftShell.BackgroundColor = [0.96 0.97 0.98];

left = uigridlayout(leftShell, [5 1], 'Scrollable', 'on');
left.Layout.Row = 1;
left.Layout.Column = 1;
left.RowHeight = {172, 260, 285, 158, 355};
left.Padding = [2 2 6 2];
left.RowSpacing = 8;
left.BackgroundColor = [0.96 0.97 0.98];

%% Right Workspace: 4 Visualization Tabs
tabs = uitabgroup(outer);
tabs.Layout.Row = 1;
tabs.Layout.Column = 2;
tabMetrics   = uitab(tabs, 'Title', 'Text Recovery & Metrics');
tabConst     = uitab(tabs, 'Title', 'Constellation Diagrams');
tabBer       = uitab(tabs, 'Title', 'BER vs. SNR Performance');
tabInspector = uitab(tabs, 'Title', 'Channel Inspector');

%% Tab 1: Text Recovery & System Metrics
gMetrics = uigridlayout(tabMetrics, [4 2]);
gMetrics.RowHeight = {92, 28, 24, '1x'};
gMetrics.ColumnWidth = {'1x', '1x'};
gMetrics.Padding = [10 10 10 10];
gMetrics.RowSpacing = 6;
gMetrics.ColumnSpacing = 10;

kpiGrid = uigridlayout(gMetrics, [1 5]);
kpiGrid.Layout.Row = 1;
kpiGrid.Layout.Column = [1 2];
kpiGrid.ColumnWidth = {'1x', '1.15x', '1.05x', '0.85x', '1.25x'};
kpiGrid.Padding = [0 0 0 0];
kpiGrid.ColumnSpacing = 8;

[~, lblBERVal]  = makeKpiCard(kpiGrid, 1, 'Bit Error Rate (BER)', '—');
[~, lblErrVal]  = makeKpiCard(kpiGrid, 2, 'Bit Errors (Err / Total)', '—');
[~, lblRateVal] = makeKpiCard(kpiGrid, 3, 'Effective Data Rate', '54 Mbps');
[~, lblSymVal]  = makeKpiCard(kpiGrid, 4, 'OFDM Data Symbols', '—');
[panCP, lblCPVal, lblCPTitle] = makeKpiCard(kpiGrid, 5, 'CP Guard (0.80 us Max)', 'Pending');
panCP.BackgroundColor = [0.93 0.94 0.96];

lblSummary = uilabel(gMetrics, ...
    'Text', '  Configure parameters on the left and click "Run Custom Simulation" to begin.', ...
    'BackgroundColor', [0.91 0.94 0.98], ...
    'FontColor', [0.12 0.22 0.38], ...
    'FontWeight', 'bold');
lblSummary.Layout.Row = 2;
lblSummary.Layout.Column = [1 2];

lblTxHdr = uilabel(gMetrics, 'Text', 'Transmitted ASCII Text', ...
    'FontWeight', 'bold', 'FontColor', [0.15 0.20 0.28]);
lblTxHdr.Layout.Row = 3;
lblTxHdr.Layout.Column = 1;

lblRxHdr = uilabel(gMetrics, 'Text', 'Recovered ASCII Text', ...
    'FontWeight', 'bold', 'FontColor', [0.15 0.20 0.28]);
lblRxHdr.Layout.Row = 3;
lblRxHdr.Layout.Column = 2;

txText = uitextarea(gMetrics, 'Editable', 'off', 'FontName', 'Consolas', 'FontSize', 11);
txText.Layout.Row = 4;
txText.Layout.Column = 1;
txText.Value = {'Transmitted payload will appear here.'};

rxText = uitextarea(gMetrics, 'Editable', 'off', 'FontName', 'Consolas', 'FontSize', 11);
rxText.Layout.Row = 4;
rxText.Layout.Column = 2;
rxText.Value = {'Recovered payload will appear here after simulation.'};

%% Tab 2: Constellation Diagrams
gConst = uigridlayout(tabConst, [1 1]);
gConst.RowHeight = {'1x'};
gConst.ColumnWidth = {'1x'};
gConst.Padding = [10 10 10 10];
axConst = uiaxes(gConst);
axConst.Layout.Row = 1;
axConst.Layout.Column = 1;
title(axConst, 'Received Symbol Constellation');
xlabel(axConst, 'In-Phase (I)');
ylabel(axConst, 'Quadrature (Q)');
grid(axConst, 'on');

%% Tab 3: BER vs. SNR Performance
gBer = uigridlayout(tabBer, [2 1]);
gBer.RowHeight = {'1x', 36};
gBer.ColumnWidth = {'1x'};
gBer.Padding = [10 10 10 10];
gBer.RowSpacing = 6;
axBer = uiaxes(gBer);
axBer.Layout.Row = 1;
axBer.Layout.Column = 1;
axBer.YScale = 'log';
title(axBer, 'BER vs. SNR Performance');
xlabel(axBer, 'SNR (dB)');
ylabel(axBer, 'Bit Error Rate (BER)');
grid(axBer, 'on');

berBar = uigridlayout(gBer, [1 2]);
berBar.Layout.Row = 2;
berBar.Layout.Column = 1;
berBar.ColumnWidth = {'1x', 130};
berBar.Padding = [0 0 0 0];
uilabel(berBar, ...
    'Text', 'Tip: Choose a Multi-Rate Comparison Mode + Sweep to overlay modulation/coding curves.', ...
    'FontColor', [0.35 0.40 0.48]);
btnSaveFig = uibutton(berBar, 'push', 'Text', 'Save BER Figure...', ...
    'ButtonPushedFcn', @saveFigure);
btnSaveFig.Layout.Row = 1;
btnSaveFig.Layout.Column = 2;

%% Tab 4: Channel Inspector
gInspector = uigridlayout(tabInspector, [2 1]);
gInspector.RowHeight = {'1x', '1x'};
gInspector.ColumnWidth = {'1x'};
gInspector.Padding = [10 10 10 10];
gInspector.RowSpacing = 10;

axChan = uiaxes(gInspector);
axChan.Layout.Row = 1;
axChan.Layout.Column = 1;
title(axChan, 'Channel Impulse Response |h[n]| vs. Cyclic Prefix Window');
xlabel(axChan, 'Tap Index n (samples @ 20 MHz)');
ylabel(axChan, '|h[n]|');
grid(axChan, 'on');

axFreq = uiaxes(gInspector);
axFreq.Layout.Row = 2;
axFreq.Layout.Column = 1;
title(axFreq, 'Channel Frequency Magnitude |H_k| Across Active Subcarriers');
xlabel(axFreq, 'Subcarrier Offset Index k (-26 to +26)');
ylabel(axFreq, '|H_k| (dB)');
grid(axFreq, 'on');

%% Section 1: Data Input
panData = uipanel(left, 'Title', '1. Payload Data Input', 'FontWeight', 'bold');
panData.Layout.Row = 1;
gd = uigridlayout(panData, [4 2]);
gd.RowHeight = {24, 24, 26, '1x'};
gd.ColumnWidth = {115, '1x'};
gd.Padding = [8 6 8 6];
gd.RowSpacing = 5;

lblSrc = uilabel(gd, 'Text', 'Source');
ddSource = uidropdown(gd, 'Items', {'Lab Test File 1', 'Lab Test File 2', ...
    'Browse .txt File...', 'Custom Text Input', 'Sample Text Generator'}, ...
    'Value', 'Lab Test File 1', 'ValueChangedFcn', @sourceChanged, ...
    'Tooltip', 'Choose the ASCII payload to segment into 1000-byte 802.11a frames.');
lblSrc.Layout.Row = 1; lblSrc.Layout.Column = 1;
ddSource.Layout.Row = 1; ddSource.Layout.Column = 2;

lblBytes = uilabel(gd, 'Text', 'Sample Bytes');
spBytes = uispinner(gd, 'Limits', [64 5000], 'Value', 1000, 'Step', 64, ...
    'Tooltip', 'Number of ASCII bytes generated when "Sample Text Generator" is selected.');
lblBytes.Layout.Row = 2; lblBytes.Layout.Column = 1;
spBytes.Layout.Row = 2; spBytes.Layout.Column = 2;

btnLoad = uibutton(gd, 'push', 'Text', 'Preview / Load', ...
    'ButtonPushedFcn', @generateOrLoad, ...
    'Tooltip', 'Load the selected source text into the Transmitted Text preview.');
btnLoad.Layout.Row = 3;
btnLoad.Layout.Column = [1 2];

taCustom = uitextarea(gd, 'Value', 'Enter custom ASCII text here.', ...
    'Tooltip', 'Custom text payload when "Custom Text Input" is selected.');
taCustom.Layout.Row = 4;
taCustom.Layout.Column = [1 2];
taCustom.Visible = 'off';

%% Section 2: Modulation & Coding (Single + Easy Checkbox Multi-Rate Comparison)
allRateItems = { ...
    '6 Mbps [BPSK 1/2]', '9 Mbps [BPSK 3/4]', ...
    '12 Mbps [QPSK 1/2]', '18 Mbps [QPSK 3/4]', ...
    '24 Mbps [16QAM 1/2]', '36 Mbps [16QAM 3/4]', ...
    '48 Mbps [64QAM 2/3]', '54 Mbps [64QAM 3/4]'};
rateNumbers = [6, 9, 12, 18, 24, 36, 48, 54];
rateShortLabels = { ...
    '6 Mbps (BPSK 1/2)',   '9 Mbps (BPSK 3/4)', ...
    '12 Mbps (QPSK 1/2)',  '18 Mbps (QPSK 3/4)', ...
    '24 Mbps (16QAM 1/2)', '36 Mbps (16QAM 3/4)', ...
    '48 Mbps (64QAM 2/3)', '54 Mbps (64QAM 3/4)'};

panMode = uipanel(left, 'Title', '2. Modulation & Coding Rate', 'FontWeight', 'bold');
panMode.Layout.Row = 2;
gm = uigridlayout(panMode, [5 1]);
gm.RowHeight = {24, 24, 24, 26, '1x'};
gm.ColumnWidth = {'1x'};
gm.Padding = [8 6 8 6];
gm.RowSpacing = 5;

rowCmp = uigridlayout(gm, [1 2]);
rowCmp.Layout.Row = 1;
rowCmp.ColumnWidth = {120, '1x'};
rowCmp.Padding = [0 0 0 0];
uilabel(rowCmp, 'Text', 'Comparison Mode');
ddCompareMode = uidropdown(rowCmp, 'Items', { ...
    'Single Rate', ...
    'Compare Custom Selection', ...
    'Compare All 8 Rates', ...
    'Same Code Rate 1/2 (BPSK/QPSK/16QAM)', ...
    'Same Code Rate 3/4 (BPSK/QPSK/16QAM/64QAM)', ...
    'Same Mod: BPSK (1/2 vs 3/4)', ...
    'Same Mod: QPSK (1/2 vs 3/4)', ...
    'Same Mod: 16QAM (1/2 vs 3/4)', ...
    'Same Mod: 64QAM (2/3 vs 3/4)'}, ...
    'Value', 'Single Rate', 'ValueChangedFcn', @compareModeChanged, ...
    'Tooltip', 'Run a single rate or pick a multi-rate comparison preset.');

rowSingle = uigridlayout(gm, [1 2]);
rowSingle.Layout.Row = 2;
rowSingle.ColumnWidth = {120, '1x'};
rowSingle.Padding = [0 0 0 0];
uilabel(rowSingle, 'Text', 'Single Rate Mode');
ddMode = uidropdown(rowSingle, 'Items', [allRateItems, {'Custom Mod + Rate'}], ...
    'Value', '54 Mbps [64QAM 3/4]', 'ValueChangedFcn', @modeChanged, ...
    'Tooltip', 'Select an IEEE 802.11a PHY mode or choose Custom Mod + Rate.');

rowCustom = uigridlayout(gm, [1 3]);
rowCustom.Layout.Row = 3;
rowCustom.ColumnWidth = {120, '1x', '0.85x'};
rowCustom.Padding = [0 0 0 0];
rowCustom.ColumnSpacing = 5;
uilabel(rowCustom, 'Text', 'Custom Mod / Rate');
ddMod = uidropdown(rowCustom, 'Items', {'BPSK', 'QPSK', '16QAM', '64QAM'}, 'Value', '64QAM', ...
    'Tooltip', 'Subcarrier constellation (when Custom Mod + Rate is selected).');
ddRate = uidropdown(rowCustom, 'Items', {'1/2', '2/3', '3/4', 'uncoded'}, 'Value', '3/4', ...
    'Tooltip', 'Convolutional puncturing rate (when Custom Mod + Rate is selected).');

rowPresets = uigridlayout(gm, [1 4]);
rowPresets.Layout.Row = 4;
rowPresets.ColumnWidth = {120, '1x', '1x', '1x'};
rowPresets.Padding = [0 0 0 0];
rowPresets.ColumnSpacing = 5;
uilabel(rowPresets, 'Text', 'Compare Presets', 'FontWeight', 'bold', 'FontColor', [0.20 0.30 0.45]);
btnAll8 = uibutton(rowPresets, 'push', 'Text', 'All 8', ...
    'ButtonPushedFcn', @(~,~) setRatePreset('all8'), ...
    'Tooltip', 'Check all 8 IEEE 802.11a rates and enable multi-rate comparison.');
btn4Mods = uibutton(rowPresets, 'push', 'Text', '4 Mods', ...
    'ButtonPushedFcn', @(~,~) setRatePreset('4mods'), ...
    'Tooltip', 'Check 6, 12, 24, and 54 Mbps (one per modulation family).');
btnClearRates = uibutton(rowPresets, 'push', 'Text', 'Clear', ...
    'ButtonPushedFcn', @(~,~) setRatePreset('clear'), ...
    'Tooltip', 'Uncheck all multi-rate comparison boxes.'); %#ok<NASGU>

rateGrid = uigridlayout(gm, [4 2]);
rateGrid.Layout.Row = 5;
rateGrid.RowHeight = {22, 22, 22, 22};
rateGrid.ColumnWidth = {'1x', '1x'};
rateGrid.Padding = [0 0 0 0];
rateGrid.RowSpacing = 2;
rateGrid.ColumnSpacing = 4;

defaultChecked = [true, false, true, false, true, false, false, true]; % 6, 12, 24, 54
cbRates = gobjects(1, 8);
for rIdx = 1:8
    cb = uicheckbox(rateGrid, 'Text', rateShortLabels{rIdx}, ...
        'Value', defaultChecked(rIdx), ...
        'ValueChangedFcn', @rateCheckboxChanged, ...
        'Tooltip', ['Include ', rateShortLabels{rIdx}, ' in multi-rate BER comparison.']);
    cb.Layout.Row = ceil(rIdx / 2);
    cb.Layout.Column = mod(rIdx - 1, 2) + 1;
    cbRates(rIdx) = cb;
end

%% Section 3: Interactive TX / RX Block Selector
panBlocks = uipanel(left, 'Title', '3. TX / RX Processing Blocks', 'FontWeight', 'bold');
panBlocks.Layout.Row = 3;
gb = uigridlayout(panBlocks, [9 2]);
gb.RowHeight = {18, 22, 22, 22, 22, 22, 22, 22, 24};
gb.ColumnWidth = {'1.05x', '0.95x'};
gb.Padding = [8 6 8 6];
gb.RowSpacing = 4;

hdrTx = uilabel(gb, 'Text', 'Transmitter (TX)', 'FontWeight', 'bold', 'FontColor', [0.15 0.30 0.55]);
hdrRx = uilabel(gb, 'Text', 'Receiver (RX)', 'FontWeight', 'bold', 'FontColor', [0.15 0.30 0.55]);
hdrTx.Layout.Row = 1; hdrTx.Layout.Column = 1;
hdrRx.Layout.Row = 1; hdrRx.Layout.Column = 2;

cbScr   = uicheckbox(gb, 'Text', 'Scrambler (x^7+x^4+1)', 'Value', true, 'ValueChangedFcn', @txBlockChanged, ...
    'Tooltip', 'XOR payload with IEEE 802.11a pseudo-random scrambler.');
cbRxScr = uicheckbox(gb, 'Text', 'RX Descrambler', 'Value', true, ...
    'Tooltip', 'Descramble decoded bits at the receiver.');
cbScr.Layout.Row = 2; cbScr.Layout.Column = 1;
cbRxScr.Layout.Row = 2; cbRxScr.Layout.Column = 2;

cbFec   = uicheckbox(gb, 'Text', 'FEC Encoder (K=7)', 'Value', true, 'ValueChangedFcn', @txBlockChanged, ...
    'Tooltip', 'Convolutional encoding + puncturing; disabling sends uncoded bits.');
cbRxFec = uicheckbox(gb, 'Text', 'RX Viterbi Decoder', 'Value', true, ...
    'Tooltip', 'Viterbi FEC decoding at the receiver.');
cbFec.Layout.Row = 3; cbFec.Layout.Column = 1;
cbRxFec.Layout.Row = 3; cbRxFec.Layout.Column = 2;

cbInt   = uicheckbox(gb, 'Text', 'Block Interleaver', 'Value', true, 'ValueChangedFcn', @txBlockChanged, ...
    'Tooltip', '2-stage interleaving per OFDM symbol to spread burst errors.');
cbRxInt = uicheckbox(gb, 'Text', 'RX Deinterleaver', 'Value', true, ...
    'Tooltip', 'Deinterleave soft LLRs before Viterbi decoding.');
cbInt.Layout.Row = 4; cbInt.Layout.Column = 1;
cbRxInt.Layout.Row = 4; cbRxInt.Layout.Column = 2;

cbPil   = uicheckbox(gb, 'Text', 'Pilot Subcarriers (4)', 'Value', true, 'ValueChangedFcn', @txBlockChanged, ...
    'Tooltip', 'Insert standard {+1,+1,+1,-1} pilots at offsets {-21,-7,+7,+21}.');
cbRxPil = uicheckbox(gb, 'Text', 'RX Pilots', 'Value', true, ...
    'Tooltip', 'Extract 48 data tones while skipping the 4 pilot bins.');
cbPil.Layout.Row = 5; cbPil.Layout.Column = 1;
cbRxPil.Layout.Row = 5; cbRxPil.Layout.Column = 2;

cbCp    = uicheckbox(gb, 'Text', 'Cyclic Prefix (16 samp)', 'Value', true, 'ValueChangedFcn', @txBlockChanged, ...
    'Tooltip', 'Prepend 16-sample (0.8 us) CP guard interval to eliminate ISI.');
cbRxCp  = uicheckbox(gb, 'Text', 'RX Remove CP', 'Value', true, ...
    'Tooltip', 'Strip 16-sample cyclic prefix before 64-pt FFT.');
cbCp.Layout.Row = 6; cbCp.Layout.Column = 1;
cbRxCp.Layout.Row = 6; cbRxCp.Layout.Column = 2;

cbPre = uicheckbox(gb, 'Text', 'Preamble & LTS Ch. Est.', 'Value', true, ...
    'Tooltip', 'Prepend STS+LTS preamble; RX estimates H_k from LTS (off = ideal known H_k).');
cbPre.Layout.Row = 7; cbPre.Layout.Column = [1 2];

cbSts = uicheckbox(gb, 'Text', 'STS Sliding-Window Timing Sync', 'Value', false, ...
    'Tooltip', 'Use delayed-autocorrelation frame start detection over STS + LTS.');
cbSts.Layout.Row = 8; cbSts.Layout.Column = [1 2];

cbMirror = uicheckbox(gb, 'Text', 'Auto-Mirror TX Blocks to RX (Uncheck to test mismatch)', ...
    'Value', true, 'ValueChangedFcn', @mirrorChanged, 'FontWeight', 'bold', ...
    'Tooltip', 'Keep RX block switches synchronized with TX; uncheck to inject TX/RX mismatches.');
cbMirror.Layout.Row = 9; cbMirror.Layout.Column = [1 2];

%% Section 4: Precision & Fixed-Point Settings
panPrecision = uipanel(left, 'Title', '4. Arithmetic Precision', 'FontWeight', 'bold');
panPrecision.Layout.Row = 4;
gp = uigridlayout(panPrecision, [4 2]);
gp.RowHeight = {24, 24, 24, 24};
gp.ColumnWidth = {150, '1x'};
gp.Padding = [8 6 8 6];
gp.RowSpacing = 5;

uilabel(gp, 'Text', 'Mode');
ddPrecision = uidropdown(gp, 'Items', {'Floating-Point', 'Fixed-Point', 'Compare Float vs. Fixed'}, ...
    'Value', 'Floating-Point', 'ValueChangedFcn', @precisionChanged, ...
    'Tooltip', 'Run double-precision, Fixed-Point Designer (fi), or overlay both.');

uilabel(gp, 'Text', 'Word Length (bits)');
spWL = uispinner(gp, 'Limits', [8 32], 'Value', 16, ...
    'Tooltip', 'Total signed fixed-point word length (default 16 bits).');

uilabel(gp, 'Text', 'FFT/EQ Frac Bits');
spFrac = uispinner(gp, 'Limits', [4 24], 'Value', 13, ...
    'Tooltip', 'Fractional precision for FFT/IFFT and equalizer datapaths (default 13).');

uilabel(gp, 'Text', 'Viterbi Soft Bits');
spViterbi = uispinner(gp, 'Limits', [2 12], 'Value', 6, ...
    'Tooltip', 'Quantized branch metric bit-width for soft Viterbi decoding (default 6).');

%% Section 5: Wireless Channel, Noise & Equalizer
panChannel = uipanel(left, 'Title', '5. Wireless Channel, Noise & Equalizer', 'FontWeight', 'bold');
panChannel.Layout.Row = 5;
gc = uigridlayout(panChannel, [9 2]);
gc.RowHeight = {24, 24, 24, 24, 24, 24, 24, 24, 24};
gc.ColumnWidth = {150, '1x'};
gc.Padding = [8 6 8 6];
gc.RowSpacing = 5;

uilabel(gc, 'Text', 'Channel Model');
ddChannel = uidropdown(gc, 'Items', {'Lab Default 4-Tap FIR (0.15 us)', ...
    'Flat Fading (1-Tap)', 'ISI Stress Test (20 Taps > CP)', 'Custom FIR Vector'}, ...
    'Value', 'Lab Default 4-Tap FIR (0.15 us)', 'ValueChangedFcn', @channelChanged, ...
    'Tooltip', 'Select indoor multipath channel; >16 taps exceeds the 0.8 us CP guard.');

uilabel(gc, 'Text', 'Custom FIR Taps');
edFir = uieditfield(gc, 'text', 'Value', '0.82+0.205j, 0.41+0.103j, 0.205+0.205j', ...
    'ValueChangedFcn', @channelChanged, ...
    'Tooltip', 'Complex FIR impulse response taps when Custom FIR Vector is selected.');
edFir.Enable = 'off';

uilabel(gc, 'Text', 'Equalizer');
ddEq = uidropdown(gc, 'Items', {'Wiener (LMMSE)', 'Zero-Forcing (ZF)', ...
    'Compare ZF vs. Wiener', 'None (Unequalized)'}, 'Value', 'Wiener (LMMSE)', ...
    'Tooltip', 'Frequency-domain equalizer applied after 64-pt FFT.');

uilabel(gc, 'Text', 'Noise / SNR Mode');
ddNoise = uidropdown(gc, 'Items', {'Noiseless Verification', 'Single SNR / EbN0', 'SNR / EbN0 Sweep'}, ...
    'Value', 'Single SNR / EbN0', 'ValueChangedFcn', @noiseChanged, ...
    'Tooltip', 'Noiseless tests exact recovery; Single Value or Sweep adds selected noise.');

uilabel(gc, 'Text', 'Noise Model');
ddNoiseModel = uidropdown(gc, 'Items', { ...
    'AWGN (Gaussian)', ...
    'Impulsive Noise (Burst)', ...
    'AWGN + Phase Noise', ...
    'AWGN + CFO (ICI)', ...
    'AWGN + Narrowband Jammer'}, ...
    'Value', 'AWGN (Gaussian)', 'ValueChangedFcn', @noiseModelChanged, ...
    'Tooltip', 'Choose additive noise and RF/channel impairment model.');

lblNoiseParam = uilabel(gc, 'Text', 'Noise Param (N/A)');
spNoiseParam = uispinner(gc, 'Limits', [0 100], 'Value', 1, 'Enable', 'off', ...
    'Tooltip', 'Adjust impairment severity for the selected Noise Model.');

uilabel(gc, 'Text', 'Power Metric');
ddSnrMetric = uidropdown(gc, 'Items', {'SNR (dB)', 'Eb/N0 (dB)'}, ...
    'Value', 'SNR (dB)', ...
    'Tooltip', 'Interpret noise level as channel SNR (dB) or bit-energy-to-noise Eb/N0 (dB).');

uilabel(gc, 'Text', 'Single Value (dB)');
spSnr = uispinner(gc, 'Limits', [0 35], 'Value', 20, ...
    'Tooltip', 'Target SNR or Eb/N0 in dB for Single Value mode.');

uilabel(gc, 'Text', 'Sweep (Start:Step:Stop)');
edSweep = uieditfield(gc, 'text', 'Value', '0:4:24', ...
    'Tooltip', 'MATLAB vector expression of SNR or Eb/N0 values in dB, e.g., 0:4:24.');
edSweep.Enable = 'off';

%% Pinned Footer: Execution Buttons & Status
panExec = uipanel(leftShell, 'Title', '6. Run Simulation', 'FontWeight', 'bold');
panExec.Layout.Row = 2;
panExec.Layout.Column = 1;
ge = uigridlayout(panExec, [3 1]);
ge.RowHeight = {30, 28, 22};
ge.Padding = [8 6 8 6];
ge.RowSpacing = 5;

btnRun = uibutton(ge, 'push', 'Text', 'Run Custom Simulation', ...
    'BackgroundColor', [0.09 0.44 0.78], 'FontColor', 'w', 'FontWeight', 'bold', ...
    'Tooltip', 'Execute TX -> Channel -> RX with the selected rate(s) and noise model.');
btnRun.ButtonPushedFcn = @runCustom;

btnLab = uibutton(ge, 'push', 'Text', 'Run All Lab Deliverables (Exports 6 Figures)', ...
    'Tooltip', 'Verify test_file_1 & test_file_2 across all 8 rates and export all Phase 2 PNGs.');
btnLab.Layout.Row = 2;
btnLab.ButtonPushedFcn = @runLab;

lblStatus = uilabel(ge, 'Text', 'Ready — click "Run Custom Simulation" to start.', ...
    'FontColor', [0.20 0.25 0.33]);
lblStatus.Layout.Row = 3;

%% Initialize UI States & Inspector
compareModeChanged([], []);
precisionChanged([], []);
mirrorChanged([], []);
noiseModelChanged([], []);
noiseChanged([], []);
channelChanged([], []);
sourceChanged([], []);

state = struct();
state.fig = fig;
state.rootDir = rootDir;
state.ddSource = ddSource;
state.spBytes = spBytes;
state.taCustom = taCustom;
state.ddCompareMode = ddCompareMode;
state.ddMode = ddMode;
state.ddMod = ddMod;
state.ddRate = ddRate;
state.cbRates = cbRates;
state.btnAll8 = btnAll8;
state.btn4Mods = btn4Mods;
state.btnClearRates = btnClearRates;
state.cbScr = cbScr;
state.cbFec = cbFec;
state.cbInt = cbInt;
state.cbPil = cbPil;
state.cbCp = cbCp;
state.cbPre = cbPre;
state.cbSts = cbSts;
state.cbMirror = cbMirror;
state.cbRxScr = cbRxScr;
state.cbRxFec = cbRxFec;
state.cbRxInt = cbRxInt;
state.cbRxPil = cbRxPil;
state.cbRxCp = cbRxCp;
state.ddPrecision = ddPrecision;
state.spWL = spWL;
state.spFrac = spFrac;
state.spViterbi = spViterbi;
state.ddChannel = ddChannel;
state.edFir = edFir;
state.ddEq = ddEq;
state.ddNoiseModel = ddNoiseModel;
state.lblNoiseParam = lblNoiseParam;
state.spNoiseParam = spNoiseParam;
state.ddSnrMetric = ddSnrMetric;
state.ddNoise = ddNoise;
state.spSnr = spSnr;
state.edSweep = edSweep;
state.lblStatus = lblStatus;
state.lblSummary = lblSummary;
state.lblTxHdr = lblTxHdr;
state.lblRxHdr = lblRxHdr;
state.lblBER = lblBERVal;
state.lblErr = lblErrVal;
state.lblRate = lblRateVal;
state.lblSym = lblSymVal;
state.lblCP = lblCPVal;
state.lblCPTitle = lblCPTitle;
state.panCP = panCP;
state.txText = txText;
state.rxText = rxText;
state.axConst = axConst;
state.axBer = axBer;
state.axChan = axChan;
state.axFreq = axFreq;
state.currentData = generateSampleTextSafe(1000);
state.browsedFilePath = '';
state.browsedFileText = '';
fig.UserData = state;

try
    initTxt = loadSelectedData();
    txText.Value = charLines(initTxt);
    lblTxHdr.Text = sprintf('Transmitted ASCII Text (%d bytes)', length(uint8(char(initTxt))));
catch
end

app = fig;

    function sourceChanged(~, ~)
        customMode = strcmp(ddSource.Value, 'Custom Text Input');
        taCustom.Visible = ternary(customMode, 'on', 'off');
        sampleMode = strcmp(ddSource.Value, 'Sample Text Generator');
        spBytes.Enable = ternary(sampleMode, 'on', 'off');
        if strcmp(ddSource.Value, 'Browse .txt File...')
            if isfield(fig.UserData, 'browsedFilePath') && isempty(fig.UserData.browsedFilePath)
                lblStatus.Text = 'Please click "Preview / Load" to add a .txt file.';
            end
        end
    end

    function compareModeChanged(~, ~)
        cMode = ddCompareMode.Value;
        isSingle = strcmp(cMode, 'Single Rate');
        ddMode.Enable = ternary(isSingle, 'on', 'off');
        modeChanged([], []);

        cmpEnable = ternary(isSingle, 'off', 'on');
        btnAll8.Enable = cmpEnable;
        btn4Mods.Enable = cmpEnable;
        btnClearRates.Enable = cmpEnable;
        for idx = 1:8
            cbRates(idx).Enable = cmpEnable;
        end

        if ~isSingle
            switch cMode
                case 'Compare All 8 Rates'
                    setCheckboxMask(true(1, 8));
                case 'Same Code Rate 1/2 (BPSK/QPSK/16QAM)'
                    setCheckboxMask([true, false, true, false, true, false, false, false]); % 6, 12, 24
                case 'Same Code Rate 3/4 (BPSK/QPSK/16QAM/64QAM)'
                    setCheckboxMask([false, true, false, true, false, true, false, true]); % 9, 18, 36, 54
                case 'Same Mod: BPSK (1/2 vs 3/4)'
                    setCheckboxMask([true, true, false, false, false, false, false, false]); % 6, 9
                case 'Same Mod: QPSK (1/2 vs 3/4)'
                    setCheckboxMask([false, false, true, true, false, false, false, false]); % 12, 18
                case 'Same Mod: 16QAM (1/2 vs 3/4)'
                    setCheckboxMask([false, false, false, false, true, true, false, false]); % 24, 36
                case 'Same Mod: 64QAM (2/3 vs 3/4)'
                    setCheckboxMask([false, false, false, false, false, false, true, true]); % 48, 54
            end
        end
    end

    function setCheckboxMask(vals)
        for idx = 1:8
            cbRates(idx).Value = vals(idx);
        end
    end

    function setRatePreset(presetName)
        switch presetName
            case 'all8'
                ddCompareMode.Value = 'Compare All 8 Rates';
                compareModeChanged([], []);
            case '4mods'
                ddCompareMode.Value = 'Compare Custom Selection';
                compareModeChanged([], []);
                setCheckboxMask([true, false, true, false, true, false, false, true]); % 6, 12, 24, 54
            case 'clear'
                ddCompareMode.Value = 'Compare Custom Selection';
                compareModeChanged([], []);
                setCheckboxMask(false(1, 8));
        end
    end

    function rateCheckboxChanged(~, ~)
        if ~strcmp(ddCompareMode.Value, 'Single Rate')
            ddCompareMode.Value = 'Compare Custom Selection';
        end
    end

    function modeChanged(~, ~)
        if strcmp(ddCompareMode.Value, 'Single Rate')
            customMode = strcmp(ddMode.Value, 'Custom Mod + Rate');
            ddMod.Enable = ternary(customMode, 'on', 'off');
            ddRate.Enable = ternary(customMode, 'on', 'off');
        else
            ddMod.Enable = 'off';
            ddRate.Enable = 'off';
        end
    end

    function txBlockChanged(~, ~)
        if cbMirror.Value
            cbRxScr.Value = cbScr.Value;
            cbRxFec.Value = cbFec.Value;
            cbRxInt.Value = cbInt.Value;
            cbRxPil.Value = cbPil.Value;
            cbRxCp.Value  = cbCp.Value;
        end
    end

    function mirrorChanged(~, ~)
        independent = ~cbMirror.Value;
        cbRxScr.Enable = ternary(independent, 'on', 'off');
        cbRxFec.Enable = ternary(independent, 'on', 'off');
        cbRxInt.Enable = ternary(independent, 'on', 'off');
        cbRxPil.Enable = ternary(independent, 'on', 'off');
        cbRxCp.Enable  = ternary(independent, 'on', 'off');
        txBlockChanged([], []);
    end

    function precisionChanged(~, ~)
        fixedMode = ~strcmp(ddPrecision.Value, 'Floating-Point');
        spWL.Enable = ternary(fixedMode, 'on', 'off');
        spFrac.Enable = ternary(fixedMode, 'on', 'off');
        spViterbi.Enable = ternary(fixedMode, 'on', 'off');
    end

    function channelChanged(~, ~)
        custom = strcmp(ddChannel.Value, 'Custom FIR Vector');
        edFir.Enable = ternary(custom, 'on', 'off');
        updateChannelPlot();
    end

    function noiseModelChanged(~, ~)
        if strcmp(ddNoise.Value, 'Noiseless Verification')
            ddNoise.Value = 'Single SNR / EbN0';
            spSnr.Enable = 'on';
            edSweep.Enable = 'off';
        end
        switch ddNoiseModel.Value
            case 'AWGN (Gaussian)'
                lblNoiseParam.Text = 'Noise Param (N/A)';
                spNoiseParam.Enable = 'off';
            case 'Impulsive Noise (Burst)'
                lblNoiseParam.Text = 'Impulse Prob (%)';
                spNoiseParam.Limits = [0.1 25];
                spNoiseParam.Step = 0.5;
                spNoiseParam.Value = 1.0;
                spNoiseParam.Enable = 'on';
            case 'AWGN + Phase Noise'
                lblNoiseParam.Text = 'Phase Jitter (deg)';
                spNoiseParam.Limits = [0 30];
                spNoiseParam.Step = 0.5;
                spNoiseParam.Value = 2.0;
                spNoiseParam.Enable = 'on';
            case 'AWGN + CFO (ICI)'
                lblNoiseParam.Text = 'CFO Offset (Hz)';
                spNoiseParam.Limits = [0 50000];
                spNoiseParam.Step = 250;
                spNoiseParam.Value = 1500;
                spNoiseParam.Enable = 'on';
            case 'AWGN + Narrowband Jammer'
                lblNoiseParam.Text = 'Jammer SIR (dB)';
                spNoiseParam.Limits = [-5 30];
                spNoiseParam.Step = 1;
                spNoiseParam.Value = 10;
                spNoiseParam.Enable = 'on';
        end
    end

    function noiseChanged(~, ~)
        edSweep.Enable = ternary(strcmp(ddNoise.Value, 'SNR / EbN0 Sweep'), 'on', 'off');
        spSnr.Enable   = ternary(strcmp(ddNoise.Value, 'Single SNR / EbN0'), 'on', 'off');
        isNoiseless = strcmp(ddNoise.Value, 'Noiseless Verification');
        if isNoiseless
            spNoiseParam.Enable = 'off';
        else
            switch ddNoiseModel.Value
                case 'AWGN (Gaussian)'
                    spNoiseParam.Enable = 'off';
                otherwise
                    spNoiseParam.Enable = 'on';
            end
        end
    end

    function generateOrLoad(~, ~)
        try
            if strcmp(ddSource.Value, 'Browse .txt File...')
                [fileName, pathName] = uigetfile({'*.txt','Text files (*.txt)'}, 'Select text file');
                if isequal(fileName, 0)
                    if isempty(fig.UserData.browsedFilePath)
                        lblStatus.Text = 'No .txt file selected. Please add a .txt file.';
                        uialert(fig, 'No .txt file was selected. Please add a .txt file to continue.', ...
                            'No .txt File Selected', 'Icon', 'warning');
                    end
                    return;
                end
                fullFile = fullfile(pathName, fileName);
                txt = fileread(fullFile);
                st = fig.UserData;
                st.browsedFilePath = fullFile;
                st.browsedFileText = txt;
                fig.UserData = st;
            else
                txt = loadSelectedData();
            end
            st = fig.UserData;
            st.currentData = txt;
            fig.UserData = st;
            txText.Value = charLines(txt);
            rxText.Value = {'Loaded payload — click "Run Custom Simulation" to decode.'};
            nBytes = length(uint8(char(txt)));
            lblTxHdr.Text = sprintf('Transmitted ASCII Text (%d bytes)', nBytes);
            lblRxHdr.Text = 'Recovered ASCII Text';
            lblRxHdr.FontColor = [0.15 0.20 0.28];
            lblStatus.Text = sprintf('Loaded %d bytes into preview.', nBytes);
        catch ME
            lblStatus.Text = ['Load error: ', ME.message];
            uialert(fig, ME.message, 'Data Load Error');
        end
    end

    function txt = loadSelectedData()
        switch ddSource.Value
            case 'Lab Test File 1'
                txt = fileread(fullfile(rootDir, 'data', 'test_file_1.txt'));
            case 'Lab Test File 2'
                txt = fileread(fullfile(rootDir, 'data', 'test_file_2.txt'));
            case 'Browse .txt File...'
                if isfield(fig.UserData, 'browsedFilePath') && ~isempty(fig.UserData.browsedFilePath)
                    txt = fig.UserData.browsedFileText;
                else
                    txt = '';
                end
            case 'Custom Text Input'
                txt = char(strjoin(string(taCustom.Value), newline));
            case 'Sample Text Generator'
                txt = generateSampleTextSafe(spBytes.Value);
            otherwise
                txt = stateData();
        end
    end

    function txt = stateData()
        if isfield(fig.UserData, 'currentData')
            txt = fig.UserData.currentData;
        else
            txt = generateSampleTextSafe(1000);
        end
    end

    function runCustom(~, ~)
        btnRun.Enable = 'off';
        btnLab.Enable = 'off';
        lblStatus.Text = 'Building configuration...';
        drawnow;
        try
            if strcmp(ddSource.Value, 'Browse .txt File...') && ...
                    (~isfield(fig.UserData, 'browsedFilePath') || isempty(fig.UserData.browsedFilePath))
                lblStatus.Text = 'No .txt file selected. Please add a .txt file first.';
                uialert(fig, 'You selected "Browse .txt File..." without adding a file. Please click "Preview / Load" to add a .txt file first.', ...
                    'Add .txt File', 'Icon', 'warning');
                btnRun.Enable = 'on';
                btnLab.Enable = 'on';
                return;
            end

            baseCfg = buildBaseConfig();
            rateCfgs = buildRateConfigs(baseCfg);
            K = numel(rateCfgs);

            txt = loadSelectedData();
            if isempty(txt)
                lblStatus.Text = 'Payload is empty. Please enter or load text first.';
                uialert(fig, 'The payload text is empty. Please add text or choose a .txt file.', ...
                    'Empty Payload', 'Icon', 'warning');
                btnRun.Enable = 'on';
                btnLab.Enable = 'on';
                return;
            end
            st = fig.UserData;
            st.currentData = txt;
            fig.UserData = st;
            txText.Value = charLines(txt);
            nBytes = length(uint8(char(txt)));

            snrMode = ddNoise.Value;
            if strcmp(snrMode, 'SNR / EbN0 Sweep')
                snrVec = evalSweep(edSweep.Value);
            elseif strcmp(snrMode, 'Single SNR / EbN0')
                snrVec = spSnr.Value;
            else
                snrVec = Inf;
            end

            precision = ddPrecision.Value;
            eqLabel   = ddEq.Value;
            runFixed  = contains(precision, 'Compare') || contains(precision, 'Fixed');
            runFloat  = ~strcmp(precision, 'Fixed-Point');

            nSnr = numel(snrVec);
            berFloatMat  = zeros(K, nSnr);
            berFixedMat  = zeros(K, nSnr);
            berZfMat     = zeros(K, nSnr);
            berWienerMat = zeros(K, nSnr);
            rateLabels   = cell(1, K);

            constZf = []; constWiener = []; constUnequalized = [];
            constFloat = []; constFixed = [];
            rxTextLast = '';
            lastErrPrimary = 0;
            lastTotBits = 0;
            symbolsPerRun = 0;
            lastFrames = [];

            for k = 1:K
                cfgK = rateCfgs{k};
                rateLabels{k} = sprintf('%g Mbps (%s %s)', cfgK.mode.rateMbps, cfgK.mode.modType, cfgK.mode.codeRate);
                frames = build_80211a_frame(txt, cfgK.mode.modType, cfgK.mode.codeRate, cfgK);
                lastFrames = frames;

                for si = 1:nSnr
                    cfgK.channel.snrDb = snrVec(si);
                    cfgK.channel.addNoise = ~isinf(snrVec(si));

                    eZF = 0; eW = 0; eFloat = 0; eFixed = 0;
                    rxTextAll = '';
                    symbolsThisSnr = 0;

                    if k == K && si == nSnr
                        constZf = []; constWiener = []; constUnequalized = [];
                        constFloat = []; constFixed = [];
                    end

                    for fi = 1:numel(frames)
                        cfgK.seed = 1000 + si * 10 + fi;
                        lblStatus.Text = sprintf('Rate %d/%d (%g Mbps), %s = %g dB, frame %d/%d...', ...
                            k, K, cfgK.mode.rateMbps, ddSnrMetric.Value, snrVec(si), fi, numel(frames));
                        drawnow;

                        if runFloat
                            tx = ofdm_tx_float(frames(fi), cfgK);
                            ch = apply_wireless_channel(tx.txSignal, cfgK);
                            rx = ofdm_rx_float(ch, tx, cfgK);
                            out = pickEqResult(rx, eqLabel);
                            eFloat = eFloat + double(out.numErr);
                            if ~isempty(rx.zfResult), eZF = eZF + double(rx.zfResult.numErr); end
                            if ~isempty(rx.wienerResult), eW = eW + double(rx.wienerResult.numErr); end

                            if k == K && si == nSnr
                                constFloat = [constFloat; rx.rxAfterEq(:)]; %#ok<AGROW>
                                if ~isempty(rx.rxAfterEqZF), constZf = [constZf; rx.rxAfterEqZF(:)]; end %#ok<AGROW>
                                if ~isempty(rx.rxAfterEqWiener), constWiener = [constWiener; rx.rxAfterEqWiener(:)]; end %#ok<AGROW>
                                if contains(lower(eqLabel), 'none')
                                    constUnequalized = [constUnequalized; rx.rxBeforeEq(:)]; %#ok<AGROW>
                                end
                                rxTextAll = [rxTextAll, char(out.rxText)]; %#ok<AGROW>
                                st = fig.UserData;
                                st.lastHest = rx.H_est;
                                fig.UserData = st;
                            end
                        end

                        if runFixed
                            tx = ofdm_tx_fixed(frames(fi), cfgK);
                            ch = apply_wireless_channel(tx.txSignal, cfgK);
                            rx = ofdm_rx_fixed(ch, tx, cfgK);
                            out = pickEqResult(rx, eqLabel);
                            eFixed = eFixed + double(out.numErr);

                            if k == K && si == nSnr
                                constFixed = [constFixed; rx.rxAfterEq(:)]; %#ok<AGROW>
                                if ~runFloat
                                    if ~isempty(rx.rxAfterEqZF), constZf = [constZf; rx.rxAfterEqZF(:)]; end %#ok<AGROW>
                                    if ~isempty(rx.rxAfterEqWiener), constWiener = [constWiener; rx.rxAfterEqWiener(:)]; end %#ok<AGROW>
                                    if contains(lower(eqLabel), 'none')
                                        constUnequalized = [constUnequalized; rx.rxBeforeEq(:)]; %#ok<AGROW>
                                    end
                                    rxTextAll = [rxTextAll, char(out.rxText)]; %#ok<AGROW>
                                end
                                st = fig.UserData;
                                st.lastHest = rx.H_est;
                                fig.UserData = st;
                            end
                            if ~runFloat
                                if ~isempty(rx.zfResult), eZF = eZF + double(rx.zfResult.numErr); end
                                if ~isempty(rx.wienerResult), eW = eW + double(rx.wienerResult.numErr); end
                            end
                        end

                        symbolsThisSnr = symbolsThisSnr + tx.numDataSym;
                    end

                    tot = sum([frames.numSegBits]);
                    if runFloat
                        berFloatMat(k, si)  = eFloat / tot;
                        berZfMat(k, si)     = eZF / tot;
                        berWienerMat(k, si) = eW / tot;
                    end
                    if runFixed
                        berFixedMat(k, si) = eFixed / tot;
                        if ~runFloat && contains(eqLabel, 'Compare')
                            berZfMat(k, si)     = eZF / tot;
                            berWienerMat(k, si) = eW / tot;
                        end
                    end

                    if k == K && si == nSnr
                        rxTextLast    = rxTextAll;
                        lastTotBits   = tot;
                        symbolsPerRun = symbolsThisSnr;
                        if strcmp(precision, 'Fixed-Point')
                            lastErrPrimary = eFixed;
                        elseif contains(eqLabel, 'Compare')
                            lastErrPrimary = eW;
                        elseif contains(eqLabel, 'Zero')
                            lastErrPrimary = eZF;
                        else
                            lastErrPrimary = eFloat;
                        end
                    end
                end
            end

            lastCfg = rateCfgs{K};
            rxText.Value = charLines(rxTextLast);
            lblTxHdr.Text = sprintf('Transmitted ASCII Text (%d bytes, %d frames)', nBytes, numel(lastFrames));
            if lastErrPrimary == 0 && strcmp(rxTextLast, char(txt))
                lblRxHdr.Text = sprintf('Recovered ASCII Text (%g Mbps) — Exact Match (0 Errors)', lastCfg.mode.rateMbps);
                lblRxHdr.FontColor = [0.10 0.50 0.22];
            else
                lblRxHdr.Text = sprintf('Recovered ASCII Text (%g Mbps) — %d Bit Errors', lastCfg.mode.rateMbps, round(lastErrPrimary));
                lblRxHdr.FontColor = [0.75 0.14 0.14];
            end

            activeMat = selectPrimaryBerMat(berFloatMat, berFixedMat, berZfMat, berWienerMat, precision, eqLabel);
            lblBERVal.Text = sprintf('%.3e', activeMat(K, nSnr));
            lblErrVal.Text = sprintf('%d / %d', round(lastErrPrimary), lastTotBits);

            if lastCfg.tx.fec && ~strcmpi(lastCfg.mode.codeRate, 'uncoded')
                lblRateVal.Text = sprintf('%.3g Mbps', lastCfg.mode.rateMbps);
            else
                lblRateVal.Text = sprintf('%.3g Mbps (Uncoded)', lastCfg.mode.N_CBPS / 4);
            end
            lblSymVal.Text = sprintf('%d', symbolsPerRun);

            chCheck = apply_wireless_channel([1; zeros(63, 1)], lastCfg);
            if chCheck.cpGuardOk
                lblCPVal.Text = sprintf('CP OK (%.2f us)', chCheck.delaySpreadUs);
                panCP.BackgroundColor = [0.18 0.65 0.30];
                lblCPVal.FontColor = 'w';
                lblCPTitle.FontColor = [0.92 0.98 0.92];
            else
                lblCPVal.Text = sprintf('ISI WARN (%.2f us)', chCheck.delaySpreadUs);
                panCP.BackgroundColor = [0.82 0.20 0.20];
                lblCPVal.FontColor = 'w';
                lblCPTitle.FontColor = [1.00 0.92 0.92];
            end

            snrDesc = ternary(isinf(snrVec(end)), 'Noiseless', sprintf('%s = %g dB', ddSnrMetric.Value, snrVec(end)));
            noiseDesc = ternary(isinf(snrVec(end)), 'Noiseless', ddNoiseModel.Value);
            if K == 1
                lblSummary.Text = sprintf('Last Run: %s (%s) | %s | %s | %s | %s', ...
                    lastCfg.mode.modType, lastCfg.mode.codeRate, precision, eqLabel, noiseDesc, snrDesc);
            else
                parts = cell(1, K);
                for k = 1:K
                    parts{k} = sprintf('%gM=%.2e', rateCfgs{k}.mode.rateMbps, activeMat(k, nSnr));
                end
                lblSummary.Text = sprintf('Compared %d rates @ %s [%s]: %s', ...
                    K, snrDesc, noiseDesc, strjoin(parts, ', '));
            end

            plotConstellations(constUnequalized, constZf, constWiener, constFloat, constFixed, ...
                lastCfg.mode.modType, precision, eqLabel, noiseDesc, snrDesc);
            plotBer(snrVec, berFloatMat, berFixedMat, berZfMat, berWienerMat, rateLabels, precision, eqLabel);
            updateInspector(lastCfg);

            lblStatus.Text = 'Simulation complete.';
        catch ME
            lblStatus.Text = ['Simulation error: ', ME.message];
            uialert(fig, ME.message, 'Simulation Error');
        end
        btnRun.Enable = 'on';
        btnLab.Enable = 'on';
    end

    function rateCfgs = buildRateConfigs(baseCfg)
        if strcmp(ddCompareMode.Value, 'Single Rate')
            rateCfgs = {baseCfg};
            return;
        end
        checkedMask = false(1, 8);
        for idx = 1:8
            checkedMask(idx) = logical(cbRates(idx).Value);
        end
        if ~any(checkedMask)
            % Default to 6 & 54 Mbps if user clicked Clear and ran without re-checking
            checkedMask([1, 8]) = true;
            cbRates(1).Value = true;
            cbRates(8).Value = true;
        end
        selRates = rateNumbers(checkedMask);
        rateCfgs = cell(1, numel(selRates));
        for idx = 1:numel(selRates)
            cfgK = baseCfg;
            cfgK.mode = resolve_mode_params(selRates(idx), '', baseCfg);
            rateCfgs{idx} = cfgK;
        end
    end

    function out = pickEqResult(rx, eqLabel)
        if contains(eqLabel, 'Zero') && ~isempty(rx.zfResult)
            out = rx.zfResult;
        elseif contains(eqLabel, 'Compare') && ~isempty(rx.wienerResult)
            out = rx.wienerResult;
        else
            out = rx;
        end
    end

    function mat = selectPrimaryBerMat(berFloatMat, berFixedMat, berZfMat, berWienerMat, precision, eqLabel)
        if strcmp(precision, 'Fixed-Point')
            if contains(eqLabel, 'Compare') && any(berWienerMat(:) > 0)
                mat = berWienerMat;
            else
                mat = berFixedMat;
            end
        elseif contains(eqLabel, 'Compare')
            mat = berWienerMat;
        elseif contains(eqLabel, 'Zero')
            mat = berZfMat;
        else
            mat = berFloatMat;
        end
    end

    function cfg = buildBaseConfig()
        if strcmp(ddCompareMode.Value, 'Single Rate') && strcmp(ddMode.Value, 'Custom Mod + Rate')
            cfg = get_default_config(ddMod.Value, ddRate.Value);
        else
            rate = str2double(regexp(ddMode.Value, '^\d+', 'match', 'once'));
            if isnan(rate), rate = 54; end
            cfg = get_default_config(rate);
        end

        cfg.mirror_tx_rx   = cbMirror.Value;
        cfg.tx.scrambler   = cbScr.Value;
        cfg.tx.fec         = cbFec.Value;
        cfg.tx.interleaver = cbInt.Value;
        cfg.tx.pilots      = cbPil.Value;
        cfg.tx.cp          = cbCp.Value;
        cfg.tx.preamble    = cbPre.Value;
        cfg.rx.scrambler   = logical(cbRxScr.Value);
        cfg.rx.fec         = logical(cbRxFec.Value);
        cfg.rx.interleaver = logical(cbRxInt.Value);
        cfg.rx.pilots      = logical(cbRxPil.Value);
        cfg.rx.cp          = logical(cbRxCp.Value);
        cfg.rx.sync_mode   = ternary(cbSts.Value, 'sts_lts', 'lts');

        eqText = ddEq.Value;
        if contains(eqText, 'Compare')
            cfg.rx.eq_type = 'Both';
        elseif contains(eqText, 'Zero')
            cfg.rx.eq_type = 'ZF';
        elseif contains(eqText, 'None')
            cfg.rx.eq_type = 'None';
        else
            cfg.rx.eq_type = 'Wiener';
        end

        cfg.fxp.wordLength      = spWL.Value;
        cfg.fxp.fracLengthFft   = spFrac.Value;
        cfg.fxp.fracLengthEq    = spFrac.Value;
        cfg.fxp.viterbiSoftBits = spViterbi.Value;

        switch ddChannel.Value
            case 'Flat Fading (1-Tap)'
                h = 1;
            case 'ISI Stress Test (20 Taps > CP)'
                h = exp(-linspace(0, 2.5, 20).') .* exp(1j * linspace(0, pi, 20).');
                h = h / sqrt(sum(abs(h).^2));
            case 'Custom FIR Vector'
                h = parseFir(edFir.Value);
            otherwise
                h = [0.8208 + 0.2052j; 0.4104 + 0.1026j; ...
                     0.2052 + 0.2052j; 0.1026 + 0.1026j];
        end
        cfg.channel.h = h(:);

        cfg.channel.snrMetric = ternary(contains(ddSnrMetric.Value, 'Eb/N0'), 'EbN0', 'SNR');
        switch ddNoiseModel.Value
            case 'Impulsive Noise (Burst)'
                cfg.channel.noiseType = 'impulsive';
                cfg.channel.impProb = spNoiseParam.Value / 100;
            case 'AWGN + Phase Noise'
                cfg.channel.noiseType = 'phase_noise';
                cfg.channel.phaseNoiseDeg = spNoiseParam.Value;
            case 'AWGN + CFO (ICI)'
                cfg.channel.noiseType = 'cfo';
                cfg.channel.cfoHz = spNoiseParam.Value;
            case 'AWGN + Narrowband Jammer'
                cfg.channel.noiseType = 'jammer';
                cfg.channel.jammerSirDb = spNoiseParam.Value;
            otherwise
                cfg.channel.noiseType = 'awgn';
        end

        if strcmp(ddNoise.Value, 'Noiseless Verification')
            cfg.channel.snrDb = Inf;
            cfg.channel.addNoise = false;
        elseif strcmp(ddNoise.Value, 'Single SNR / EbN0')
            cfg.channel.snrDb = spSnr.Value;
            cfg.channel.addNoise = true;
        else
            cfg.channel.addNoise = true;
        end
    end

    function h = parseFir(textValue)
        textValue = strrep(char(textValue), 'j', '*1i');
        h = str2num(textValue); %#ok<ST2NM>
        if isempty(h)
            error('Enter comma-separated FIR coefficients, e.g., 0.8, 0.4+0.1j.');
        end
        h = h(:);
    end

    function snrVec = evalSweep(textValue)
        try
            snrVec = eval(char(textValue)); %#ok<EVAL>
            snrVec = double(snrVec(:).');
            if isempty(snrVec)
                error('Sweep is empty.');
            end
        catch
            error('Sweep must be a valid MATLAB vector such as 0:4:24.');
        end
    end

    function runLab(~, ~)
        btnRun.Enable = 'off';
        btnLab.Enable = 'off';
        lblStatus.Text = 'Running all Phase 2 lab deliverables (please wait)...';
        drawnow;
        try
            summary = run_lab_deliverables(true, false);
            cla(axBer);
            semilogy(axBer, summary.snrVec, maskGuiBer(summary.berW64), 'b-s', ...
                'LineWidth', 1.8, 'DisplayName', 'Wiener (64QAM 3/4)');
            hold(axBer, 'on');
            semilogy(axBer, summary.snrVec, maskGuiBer(summary.berZF64), 'r-o', ...
                'LineWidth', 1.8, 'DisplayName', 'ZF (64QAM 3/4)');
            hold(axBer, 'off');
            grid(axBer, 'on');
            axBer.YScale = 'log';
            xlabel(axBer, 'SNR (dB)');
            ylabel(axBer, 'Bit Error Rate (BER)');
            title(axBer, 'Lab Deliverables: 64-QAM (r = 3/4) ZF vs. Wiener');
            legend(axBer, 'Location', 'southwest');
            lblSummary.Text = sprintf('Lab Deliverables: %d/%d file checks passed — 6 PNGs saved to results/', ...
                summary.totalChecks - summary.totalFailures, summary.totalChecks);
            lblStatus.Text = sprintf('Lab deliverables complete (%d/%d passed).', ...
                summary.totalChecks - summary.totalFailures, summary.totalChecks);
        catch ME
            lblStatus.Text = ['Lab run error: ', ME.message];
            uialert(fig, ME.message, 'Lab Deliverables Error');
        end
        btnRun.Enable = 'on';
        btnLab.Enable = 'on';
    end

    function saveFigure(~, ~)
        [fileName, pathName] = uiputfile({'*.png','PNG image'; '*.pdf','PDF file'}, ...
            'Save BER Figure', 'wifi_80211a_ber.png');
        if isequal(fileName, 0)
            return;
        end
        try
            exportgraphics(axBer, fullfile(pathName, fileName), 'Resolution', 180);
            lblStatus.Text = ['Figure saved: ', fileName];
        catch ME
            uialert(fig, ME.message, 'Save Figure Error');
        end
    end

    function updateChannelPlot()
        try
            cfg = buildBaseConfig();
            ch = apply_wireless_channel([1; zeros(63,1)], cfg);
            stem(axChan, 0:length(ch.h)-1, abs(ch.h), 'filled');
            hold(axChan, 'on');
            xline(axChan, 16, '--r', 'CP Guard (16 samples)');
            hold(axChan, 'off');
            grid(axChan, 'on');
            title(axChan, sprintf('Channel Impulse Response |h[n]| (Delay Spread = %.2f us)', ch.delaySpreadUs));
            xlabel(axChan, 'Tap Index n (samples @ 20 MHz)');
            ylabel(axChan, '|h[n]|');

            bins = -26:26;
            idx = mod(bins, cfg.phy.N_FFT) + 1;
            plot(axFreq, bins, 20*log10(abs(ch.H_true(idx))+eps), '-b', 'LineWidth', 1.5);
            grid(axFreq, 'on');
            xlabel(axFreq, 'Subcarrier Offset Index k (-26 to +26)');
            ylabel(axFreq, '|H_k| (dB)');
            title(axFreq, 'Channel Frequency Magnitude |H_k|');
        catch
        end
    end

    function updateInspector(cfg)
        ch = apply_wireless_channel([1; zeros(63,1)], cfg);
        stem(axChan, 0:length(ch.h)-1, abs(ch.h), 'filled');
        hold(axChan, 'on');
        xline(axChan, 16, '--r', 'CP Guard (16 samples)');
        hold(axChan, 'off');
        grid(axChan, 'on');
        title(axChan, sprintf('Channel Impulse Response |h[n]| (Delay Spread = %.2f us)', ch.delaySpreadUs));
        xlabel(axChan, 'Tap Index n (samples @ 20 MHz)');
        ylabel(axChan, '|h[n]|');

        bins = -26:26;
        idx = mod(bins, cfg.phy.N_FFT) + 1;
        plot(axFreq, bins, 20*log10(abs(ch.H_true(idx))+eps), '-b', 'LineWidth', 1.5, 'DisplayName', 'True H_k');
        grid(axFreq, 'on');
        if isfield(fig.UserData, 'lastHest') && ~isempty(fig.UserData.lastHest)
            hold(axFreq, 'on');
            Hest = fig.UserData.lastHest;
            plot(axFreq, bins, 20*log10(abs(Hest(idx))+eps), '--r', 'LineWidth', 1.2, 'DisplayName', 'LTS Estimate');
            hold(axFreq, 'off');
        end
        title(axFreq, 'Channel Frequency Magnitude |H_k|');
        xlabel(axFreq, 'Subcarrier Offset Index k (-26 to +26)');
        ylabel(axFreq, '|H_k| (dB)');
        legend(axFreq, 'Location', 'best');
    end

    function plotConstellations(unequalized, zf, wiener, floatSyms, fixedSyms, modType, precision, eqLabel, noiseDesc, snrDesc)
        cla(axConst);
        hold(axConst, 'on');
        if strcmp(precision, 'Compare Float vs. Fixed') && ~isempty(floatSyms) && ~isempty(fixedSyms)
            plot(axConst, real(floatSyms), imag(floatSyms), '.', 'MarkerSize', 6, 'DisplayName', 'Floating-Point');
            plot(axConst, real(fixedSyms), imag(fixedSyms), '.', 'MarkerSize', 6, 'DisplayName', 'Fixed-Point');
        elseif contains(eqLabel, 'Zero') && ~isempty(zf)
            plot(axConst, real(zf), imag(zf), '.', 'MarkerSize', 6, 'DisplayName', 'ZF Equalized');
        elseif contains(eqLabel, 'Wiener') && ~isempty(wiener)
            plot(axConst, real(wiener), imag(wiener), '.', 'MarkerSize', 6, 'DisplayName', 'Wiener Equalized');
        elseif contains(eqLabel, 'Compare')
            if ~isempty(zf), plot(axConst, real(zf), imag(zf), '.', 'MarkerSize', 6, 'DisplayName', 'ZF Equalized'); end
            if ~isempty(wiener), plot(axConst, real(wiener), imag(wiener), '.', 'MarkerSize', 6, 'DisplayName', 'Wiener Equalized'); end
        elseif ~isempty(unequalized)
            plot(axConst, real(unequalized), imag(unequalized), '.', 'MarkerSize', 6, 'DisplayName', 'Unequalized');
        end
        ideal = idealConstellation(modType);
        plot(axConst, real(ideal), imag(ideal), 'ko', 'MarkerSize', 6, 'LineWidth', 1.2, 'DisplayName', 'Ideal Reference');
        hold(axConst, 'off');
        grid(axConst, 'on');
        axis(axConst, 'equal');
        xlabel(axConst, 'In-Phase (I)');
        ylabel(axConst, 'Quadrature (Q)');
        title(axConst, sprintf('%s Constellation — %s (%s, %s, %s)', modType, eqLabel, precision, noiseDesc, snrDesc));
        legend(axConst, 'Location', 'northeast');
    end

    function ideal = idealConstellation(modType)
        switch modType
            case 'BPSK'
                ideal = [-1+0j, 1+0j];
            case 'QPSK'
                ideal = ([-1 -1; -1 1; 1 -1; 1 1] * 1/sqrt(2));
                ideal = ideal(:,1) + 1j*ideal(:,2);
            case '16QAM'
                vals = [-3 -1 1 3];
                [I,Q] = meshgrid(vals, vals);
                ideal = (I(:) + 1j*Q(:))/sqrt(10);
            case '64QAM'
                vals = [-7 -5 -3 -1 1 3 5 7];
                [I,Q] = meshgrid(vals, vals);
                ideal = (I(:) + 1j*Q(:))/sqrt(42);
        end
    end

    function plotBer(snrVec, berFloatMat, berFixedMat, berZfMat, berWienerMat, rateLabels, precision, eqLabel)
        cla(axBer);
        K = numel(rateLabels);
        xLabelStr = ddSnrMetric.Value;
        noiseStr  = ddNoiseModel.Value;

        if strcmp(ddNoise.Value, 'Noiseless Verification')
            axBer.YScale = 'linear';
            axis(axBer, [0 1 0 1]);
            text(axBer, 0.5, 0.5, sprintf('Noiseless Verification Run (%d rate(s))\nSelect "Single SNR / EbN0" or "SNR / EbN0 Sweep" to plot BER curves.', K), ...
                'HorizontalAlignment', 'center', 'FontSize', 12, 'Color', [0.25 0.30 0.38]);
            title(axBer, 'BER Performance (Noiseless Mode)');
            return;
        end

        if K > 1 && strcmp(ddNoise.Value, 'Single SNR / EbN0')
            activeMat = selectPrimaryBerMat(berFloatMat, berFixedMat, berZfMat, berWienerMat, precision, eqLabel);
            vals = activeMat(:, 1);
            axBer.YScale = 'linear';
            bar(axBer, vals);
            axBer.XTick = 1:K;
            axBer.XTickLabel = rateLabels;
            axBer.XTickLabelRotation = 18;
            xlabel(axBer, 'Modulation & Coding Rate');
            ylabel(axBer, 'Bit Error Rate (BER)');
            title(axBer, sprintf('Multi-Rate BER @ %s = %g dB (%s, %s)', xLabelStr, snrVec(1), noiseStr, eqLabel));
            grid(axBer, 'on');
            return;
        end

        axBer.YScale = 'log';
        hold(axBer, 'on');
        markers = {'-o', '-s', '-^', '-d', '-p', '-h', '-v', '-*'};
        markersDash = {'--o', '--s', '--^', '--d', '--p', '--h', '--v', '--*'};
        colors = lines(max(K, 2));

        if K == 1
            if contains(precision, 'Compare')
                semilogy(axBer, snrVec, maskGuiBer(berFloatMat(1, :)), 'b-o', 'LineWidth', 1.7, 'DisplayName', [rateLabels{1}, ' (Float)']);
                semilogy(axBer, snrVec, maskGuiBer(berFixedMat(1, :)), 'r--^', 'LineWidth', 1.7, 'DisplayName', [rateLabels{1}, ' (Fixed)']);
            elseif contains(eqLabel, 'Compare')
                semilogy(axBer, snrVec, maskGuiBer(berZfMat(1, :)), 'r-o', 'LineWidth', 1.7, 'DisplayName', [rateLabels{1}, ' (ZF)']);
                semilogy(axBer, snrVec, maskGuiBer(berWienerMat(1, :)), 'b-s', 'LineWidth', 1.7, 'DisplayName', [rateLabels{1}, ' (Wiener)']);
            elseif strcmp(precision, 'Fixed-Point')
                semilogy(axBer, snrVec, maskGuiBer(berFixedMat(1, :)), 'r-s', 'LineWidth', 1.7, 'DisplayName', [rateLabels{1}, ' (Fixed)']);
            else
                semilogy(axBer, snrVec, maskGuiBer(berFloatMat(1, :)), 'b-o', 'LineWidth', 1.7, 'DisplayName', [rateLabels{1}, ' (Float)']);
            end
        else
            for k = 1:K
                mk = markers{mod(k - 1, numel(markers)) + 1};
                mkD = markersDash{mod(k - 1, numel(markersDash)) + 1};
                if contains(precision, 'Compare')
                    semilogy(axBer, snrVec, maskGuiBer(berFloatMat(k, :)), mk, 'Color', colors(k, :), ...
                        'LineWidth', 1.6, 'DisplayName', [rateLabels{k}, ' Float']);
                    semilogy(axBer, snrVec, maskGuiBer(berFixedMat(k, :)), mkD, 'Color', colors(k, :), ...
                        'LineWidth', 1.4, 'DisplayName', [rateLabels{k}, ' Fixed']);
                elseif contains(eqLabel, 'Compare')
                    semilogy(axBer, snrVec, maskGuiBer(berWienerMat(k, :)), mk, 'Color', colors(k, :), ...
                        'LineWidth', 1.6, 'DisplayName', [rateLabels{k}, ' Wiener']);
                    semilogy(axBer, snrVec, maskGuiBer(berZfMat(k, :)), mkD, 'Color', colors(k, :), ...
                        'LineWidth', 1.4, 'DisplayName', [rateLabels{k}, ' ZF']);
                else
                    activeMat = selectPrimaryBerMat(berFloatMat, berFixedMat, berZfMat, berWienerMat, precision, eqLabel);
                    semilogy(axBer, snrVec, maskGuiBer(activeMat(k, :)), mk, 'Color', colors(k, :), ...
                        'LineWidth', 1.7, 'DisplayName', rateLabels{k});
                end
            end
        end

        hold(axBer, 'off');
        grid(axBer, 'on');
        xlabel(axBer, xLabelStr);
        ylabel(axBer, 'Bit Error Rate (BER)');
        title(axBer, sprintf('BER vs. %s — %s (%s, %s)', xLabelStr, noiseStr, precision, eqLabel));
        legend(axBer, 'Location', 'southwest');
    end

    function y = maskGuiBer(x)
        y = x(:).';
        y(y <= 0) = NaN;
    end

    function txtLines = charLines(txt)
        txt = char(txt);
        txt = strrep(txt, newline, char(10));
        txtLines = splitlines(txt);
    end

    function txt = generateSampleTextSafe(n)
        try
            txt = generate_sample_text(n, 42);
        catch
            templates = 'CIE 478 IEEE 802.11a OFDM Physical Layer Verification Payload.';
            txt = repmat(templates, 1, ceil(n/length(templates)));
            txt = txt(1:n);
        end
    end

    function value = ternary(condition, a, b)
        if condition
            value = a;
        else
            value = b;
        end
    end
end

function [pan, valLbl, titleLbl] = makeKpiCard(gridLayout, column, titleText, valueText)
pan = uipanel(gridLayout, 'BackgroundColor', [0.98 0.99 1.00]);
pan.Layout.Row = 1;
pan.Layout.Column = column;

g = uigridlayout(pan, [2 1]);
g.RowHeight = {22, '1x'};
g.Padding = [6 4 6 4];
g.RowSpacing = 2;
g.BackgroundColor = pan.BackgroundColor;

titleLbl = uilabel(g, 'Text', titleText, ...
    'HorizontalAlignment', 'center', ...
    'FontSize', 10.5, ...
    'FontColor', [0.40 0.45 0.52]);
titleLbl.Layout.Row = 1;

valLbl = uilabel(g, 'Text', valueText, ...
    'HorizontalAlignment', 'center', ...
    'FontSize', 15, ...
    'FontWeight', 'bold', ...
    'FontColor', [0.10 0.14 0.20]);
valLbl.Layout.Row = 2;
end
