function summary = run_lab_deliverables(saveFigures, showFigures)
%RUN_LAB_DELIVERABLES Executes Phase 1 & Phase 2 lab verifications and exports report figures.
%   summary = run_lab_deliverables(saveFigures, showFigures)

    if nargin < 1 || isempty(saveFigures)
        saveFigures = true;
    end
    if nargin < 2 || isempty(showFigures)
        showFigures = usejava('desktop');
    end

    rootDir = fileparts(mfilename('fullpath'));
    addpath(genpath(rootDir));
    resultsDir = fullfile(rootDir, 'results');
    if saveFigures && ~exist(resultsDir, 'dir')
        mkdir(resultsDir);
    end

    figVis = 'off';
    if showFigures
        figVis = 'on';
    end

    rates = [6, 9, 12, 18, 24, 36, 48, 54];
    snrVec = 0:2:26;
    numBitsSim = 16000; % 2000 bytes -> 2 x 1000-byte 802.11a frames per SNR point

    %% 1. Deliverable 4a: Noiseless Text File Verification (All 8 Rates, Float & Fixed)
    fprintf('=== Deliverable 4a: Noiseless Text File Recovery (Float & Fixed) ===\n');
    files = {fullfile(rootDir, 'data', 'test_file_1.txt'), ...
             fullfile(rootDir, 'data', 'test_file_2.txt')};
    fileNames = {'test_file_1.txt', 'test_file_2.txt'};

    fprintf('%-16s | %-6s | %-10s | %-10s | %-8s\n', 'File', 'Rate', 'Float Err', 'Fixed Err', 'Status');
    fprintf('%s\n', repmat('-', 1, 62));

    totalChecks = 0;
    totalFailures = 0;
    for fIdx = 1:numel(files)
        txt = fileread(files{fIdx});
        for r = rates
            cfg = get_default_config(r);
            cfg.channel.addNoise = false;
            cfg.rx.eq_type = 'Wiener';
            frames = build_80211a_frame(txt, cfg.mode.modType, cfg.mode.codeRate, cfg);

            errFloat = 0;
            errFixed = 0;
            recFloat = uint8([]);
            recFixed = uint8([]);

            for s = 1:numel(frames)
                txF = ofdm_tx_float(frames(s), cfg);
                chF = apply_wireless_channel(txF.txSignal, cfg);
                rxF = ofdm_rx_float(chF, txF, cfg);
                errFloat = errFloat + rxF.numErr;
                recFloat = [recFloat, rxF.rxBytes]; %#ok<AGROW>

                txX = ofdm_tx_fixed(frames(s), cfg);
                chX = apply_wireless_channel(txX.txSignal, cfg);
                rxX = ofdm_rx_fixed(chX, txX, cfg);
                errFixed = errFixed + rxX.numErr;
                recFixed = [recFixed, rxX.rxBytes]; %#ok<AGROW>
            end

            ok = (errFloat == 0) && (errFixed == 0) && strcmp(char(recFloat), txt) && strcmp(char(recFixed), txt);
            totalChecks = totalChecks + 1;
            if ~ok
                totalFailures = totalFailures + 1;
                statusStr = 'FAIL';
            else
                statusStr = 'PASS';
            end
            fprintf('%-16s | %2d Mbps| %-10d | %-10d | %-8s\n', ...
                fileNames{fIdx}, r, errFloat, errFixed, statusStr);
        end
    end
    fprintf('File Verification Summary: %d/%d checks passed.\n\n', totalChecks - totalFailures, totalChecks);

    %% 2. Deliverable 4b: ZF vs. Wiener BER (64-QAM, r = 3/4, Floating-Point)
    fprintf('=== Deliverable 4b & 4c: 64-QAM r=3/4 ZF vs. Wiener ===\n');
    cfg64 = get_default_config(54);
    cfg64.channel.addNoise = true;
    cfg64.rx.eq_type = 'Both';
    rng(0);
    bits64 = randi([0 1], numBitsSim, 1);
    frames64 = build_80211a_frame(bits64, '64QAM', '3/4', cfg64);

    berZF64 = zeros(size(snrVec));
    berW64  = zeros(size(snrVec));
    constZF20 = [];
    constW20  = [];

    for i = 1:numel(snrVec)
        cfg64.channel.snrDb = snrVec(i);
        eZF = 0; eW = 0; tot = 0;
        for s = 1:numel(frames64)
            cfg64.seed = 1000 + snrVec(i) * 10 + s;
            tx = ofdm_tx_float(frames64(s), cfg64);
            ch = apply_wireless_channel(tx.txSignal, cfg64);
            rx = ofdm_rx_float(ch, tx, cfg64);
            eZF = eZF + rx.zfResult.numErr;
            eW  = eW  + rx.wienerResult.numErr;
            tot = tot + frames64(s).numSegBits;
            if snrVec(i) == 20 && s == 1
                constZF20 = rx.rxAfterEqZF;
                constW20  = rx.rxAfterEqWiener;
            end
        end
        berZF64(i) = eZF / tot;
        berW64(i)  = eW  / tot;
    end

    fig1 = figure('Name', 'ZF vs Wiener BER (64-QAM r=3/4)', 'Visible', figVis, 'Position', [100 100 820 540]);
    semilogy(snrVec, maskZeroBer(berZF64), 'r-o', 'LineWidth', 1.8, 'MarkerSize', 6, 'DisplayName', 'Zero-Forcing (ZF)');
    hold on;
    semilogy(snrVec, maskZeroBer(berW64), 'b-s', 'LineWidth', 1.8, 'MarkerSize', 6, 'DisplayName', 'Wiener (LMMSE)');
    hold off;
    grid on; ylim([1e-4, 1]); xlim([snrVec(1), snrVec(end)]);
    xlabel('SNR (dB)'); ylabel('Bit Error Rate (BER)');
    title('IEEE 802.11a 64-QAM (r = 3/4): ZF vs. Wiener Equalizer (Floating-Point)');
    legend('Location', 'southwest');
    if saveFigures
        exportgraphics(fig1, fullfile(resultsDir, 'fig1_zf_vs_wiener_64qam_34.png'), 'Resolution', 180);
    end
    if ~showFigures, close(fig1); end

    %% 3. Deliverable 4c: Post-EQ Constellations at SNR = 20 dB (64-QAM r=3/4)
    ideal64 = unique(qam_mapper_demapper(de2biVec(0:63, 6), '64QAM', 'map'));

    fig2a = figure('Name', '64-QAM Constellation (ZF)', 'Visible', figVis, 'Position', [120 120 620 560]);
    plot(real(constZF20), imag(constZF20), '.', 'Color', [0.85 0.33 0.10], 'MarkerSize', 6, 'DisplayName', 'ZF Equalized');
    hold on;
    plot(real(ideal64), imag(ideal64), 'ko', 'MarkerSize', 6, 'LineWidth', 1.2, 'DisplayName', 'Ideal 64-QAM');
    hold off;
    grid on; axis equal; xlim([-1.6 1.6]); ylim([-1.6 1.6]);
    xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
    title('Post-Equalization 64-QAM Constellation — ZF Equalizer (SNR = 20 dB)');
    legend('Location', 'northeast');
    if saveFigures
        exportgraphics(fig2a, fullfile(resultsDir, 'fig2a_constellation_zf_64qam.png'), 'Resolution', 180);
    end
    if ~showFigures, close(fig2a); end

    fig2b = figure('Name', '64-QAM Constellation (Wiener)', 'Visible', figVis, 'Position', [140 140 620 560]);
    plot(real(constW20), imag(constW20), '.', 'Color', [0.00 0.45 0.74], 'MarkerSize', 6, 'DisplayName', 'Wiener Equalized');
    hold on;
    plot(real(ideal64), imag(ideal64), 'ko', 'MarkerSize', 6, 'LineWidth', 1.2, 'DisplayName', 'Ideal 64-QAM');
    hold off;
    grid on; axis equal; xlim([-1.6 1.6]); ylim([-1.6 1.6]);
    xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
    title('Post-Equalization 64-QAM Constellation — Wiener Equalizer (SNR = 20 dB)');
    legend('Location', 'northeast');
    if saveFigures
        exportgraphics(fig2b, fullfile(resultsDir, 'fig2b_constellation_wiener_64qam.png'), 'Resolution', 180);
    end
    if ~showFigures, close(fig2b); end

    %% 4. Deliverable 4d, 4e, 4f: All 8 Rates (Float & Fixed) + 16-QAM 3/4 Float vs. Fixed
    fprintf('=== Deliverable 4d, 4e, 4f: Sweeping All 8 Rates (Float & Fixed) ===\n');
    berFloatAll = zeros(numel(rates), numel(snrVec));
    berFixedAll = zeros(numel(rates), numel(snrVec));

    rng(0);
    bitsBase = randi([0 1], numBitsSim, 1);

    for rIdx = 1:numel(rates)
        rMbps = rates(rIdx);
        cfg = get_default_config(rMbps);
        cfg.channel.addNoise = true;
        cfg.rx.eq_type = 'Wiener';
        frames = build_80211a_frame(bitsBase, cfg.mode.modType, cfg.mode.codeRate, cfg);

        for i = 1:numel(snrVec)
            cfg.channel.snrDb = snrVec(i);
            ef = 0; ex = 0; tot = 0;
            for s = 1:numel(frames)
                cfg.seed = 2000 + rIdx * 100 + snrVec(i) * 10 + s;
                txF = ofdm_tx_float(frames(s), cfg);
                chF = apply_wireless_channel(txF.txSignal, cfg);
                rxF = ofdm_rx_float(chF, txF, cfg);
                ef = ef + rxF.numErr;

                txX = ofdm_tx_fixed(frames(s), cfg);
                chX = apply_wireless_channel(txX.txSignal, cfg);
                rxX = ofdm_rx_fixed(chX, txX, cfg);
                ex = ex + rxX.numErr;

                tot = tot + frames(s).numSegBits;
            end
            berFloatAll(rIdx, i) = ef / tot;
            berFixedAll(rIdx, i) = ex / tot;
        end
        fprintf('  Completed %2d Mbps (%s, r=%s)\n', rMbps, cfg.mode.modType, cfg.mode.codeRate);
    end

    % Deliverable 4d: 16-QAM r=3/4 (36 Mbps) Float vs Fixed
    idx36 = find(rates == 36, 1);
    fig3 = figure('Name', 'Float vs Fixed (16-QAM r=3/4)', 'Visible', figVis, 'Position', [160 160 820 540]);
    semilogy(snrVec, maskZeroBer(berFloatAll(idx36, :)), 'b-o', 'LineWidth', 1.8, 'MarkerSize', 6, 'DisplayName', 'Floating-Point');
    hold on;
    semilogy(snrVec, maskZeroBer(berFixedAll(idx36, :)), 'r--^', 'LineWidth', 1.8, 'MarkerSize', 6, 'DisplayName', 'Fixed-Point (sfix16)');
    hold off;
    grid on; ylim([1e-4, 1]); xlim([snrVec(1), snrVec(end)]);
    xlabel('SNR (dB)'); ylabel('Bit Error Rate (BER)');
    title('IEEE 802.11a 16-QAM (r = 3/4, 36 Mbps): Floating-Point vs. Fixed-Point');
    legend('Location', 'southwest');
    if saveFigures
        exportgraphics(fig3, fullfile(resultsDir, 'fig3_float_vs_fixed_16qam_34.png'), 'Resolution', 180);
    end
    if ~showFigures, close(fig3); end

    % Deliverable 4e: All 8 Rates (Floating-Point)
    rateLabels = {'6 Mbps (BPSK 1/2)', '9 Mbps (BPSK 3/4)', '12 Mbps (QPSK 1/2)', '18 Mbps (QPSK 3/4)', ...
                  '24 Mbps (16QAM 1/2)', '36 Mbps (16QAM 3/4)', '48 Mbps (64QAM 2/3)', '54 Mbps (64QAM 3/4)'};
    markers = {'-o', '--o', '-s', '--s', '-^', '--^', '-d', '-p'};

    fig4 = figure('Name', 'All Rates (Floating-Point)', 'Visible', figVis, 'Position', [180 180 880 580]);
    for rIdx = 1:numel(rates)
        semilogy(snrVec, maskZeroBer(berFloatAll(rIdx, :)), markers{rIdx}, 'LineWidth', 1.6, 'MarkerSize', 5, 'DisplayName', rateLabels{rIdx});
        hold on;
    end
    hold off;
    grid on; ylim([1e-4, 1]); xlim([snrVec(1), snrVec(end)]);
    xlabel('SNR (dB)'); ylabel('Bit Error Rate (BER)');
    title('IEEE 802.11a BER Across All 8 Supported Data Rates — Floating-Point (Wiener EQ)');
    legend('Location', 'southwest');
    if saveFigures
        exportgraphics(fig4, fullfile(resultsDir, 'fig4_all_rates_float.png'), 'Resolution', 180);
    end
    if ~showFigures, close(fig4); end

    % Deliverable 4f: All 8 Rates (Fixed-Point)
    fig5 = figure('Name', 'All Rates (Fixed-Point)', 'Visible', figVis, 'Position', [200 200 880 580]);
    for rIdx = 1:numel(rates)
        semilogy(snrVec, maskZeroBer(berFixedAll(rIdx, :)), markers{rIdx}, 'LineWidth', 1.6, 'MarkerSize', 5, 'DisplayName', rateLabels{rIdx});
        hold on;
    end
    hold off;
    grid on; ylim([1e-4, 1]); xlim([snrVec(1), snrVec(end)]);
    xlabel('SNR (dB)'); ylabel('Bit Error Rate (BER)');
    title('IEEE 802.11a BER Across All 8 Supported Data Rates — Fixed-Point (sfix16, Wiener EQ)');
    legend('Location', 'southwest');
    if saveFigures
        exportgraphics(fig5, fullfile(resultsDir, 'fig5_all_rates_fixed.png'), 'Resolution', 180);
    end
    if ~showFigures, close(fig5); end

    summary = struct( ...
        'totalChecks',   totalChecks, ...
        'totalFailures', totalFailures, ...
        'snrVec',        snrVec, ...
        'rates',         rates, ...
        'berZF64',       berZF64, ...
        'berW64',        berW64, ...
        'berFloatAll',   berFloatAll, ...
        'berFixedAll',   berFixedAll, ...
        'resultsDir',    resultsDir);
    fprintf('All lab deliverables completed! Figures saved to: %s\n', resultsDir);
end

function y = maskZeroBer(x)
    y = x;
    y(y <= 0) = NaN;
end

function bits = de2biVec(vals, nBits)
    vals = vals(:);
    mat = zeros(numel(vals), nBits);
    for b = 1:nBits
        mat(:, b) = bitget(vals, nBits - b + 1);
    end
    bits = reshape(mat.', [], 1);
end
