function rxOut = ofdm_rx_float(chOutOrSignal, txOut, cfg)
%OFDM_RX_FLOAT Floating-point IEEE 802.11a OFDM receiver with ZF/Wiener EQ and block toggles.
%   rxOut = ofdm_rx_float(chOut, txOut, cfg)

    if nargin < 3 || isempty(cfg)
        cfg = txOut.cfg;
    end

    if isstruct(chOutOrSignal)
        rxSignal = double(chOutOrSignal.rxSignal(:));
        H_true = chOutOrSignal.H_true(:);
        noiseVarFreq = chOutOrSignal.noiseVarFreq;
    else
        rxSignal = double(chOutOrSignal(:));
        H_true = fft(cfg.channel.h(:), cfg.phy.N_FFT);
        noiseVarFreq = 0;
    end

    % Mirror TX block toggles to RX if requested
    rxFlags = cfg.rx;
    if isfield(cfg, 'mirror_tx_rx') && cfg.mirror_tx_rx
        rxFlags.scrambler   = cfg.tx.scrambler;
        rxFlags.fec         = cfg.tx.fec;
        rxFlags.interleaver = cfg.tx.interleaver;
        rxFlags.pilots      = cfg.tx.pilots;
        rxFlags.cp          = cfg.tx.cp;
    end

    frame = txOut.frame;
    N_FFT = cfg.phy.N_FFT;
    N_cp  = cfg.phy.N_cp;
    symLen = N_FFT + N_cp * rxFlags.cp;

    % 1. Synchronization & Channel Estimation
    timingOffset = 0;
    hasPreamble = cfg.tx.preamble && (txOut.preambleLen > 0);

    if hasPreamble && ~strcmpi(rxFlags.sync_mode, 'ideal')
        stsLen = 2 * N_FFT + (rxFlags.cp * 32);
        ltsLen = 2 * N_FFT + (rxFlags.cp * 32);
        gi2Len = rxFlags.cp * 32;

        if strcmpi(rxFlags.sync_mode, 'sts_lts')
            timingOffset = detectFrameStartSTS_LTS(rxSignal, frame.preamble, stsLen, gi2Len, N_FFT);
        end

        % Extract the two 64-sample LTS symbols
        ltsStart = timingOffset + stsLen + gi2Len + 1;
        if ltsStart + 2 * N_FFT - 1 <= length(rxSignal)
            lts1 = rxSignal(ltsStart : ltsStart + N_FFT - 1);
            lts2 = rxSignal(ltsStart + N_FFT : ltsStart + 2 * N_FFT - 1);
            L1_freq = fft(lts1, N_FFT);
            L2_freq = fft(lts2, N_FFT);
            L_avg = 0.5 * (L1_freq + L2_freq);

            H_est = ones(N_FFT, 1);
            actIdx = frame.preamble.activeIdx;
            L_ref = frame.preamble.L_seq;
            nz = (L_ref ~= 0);
            H_est(actIdx(nz)) = L_avg(actIdx(nz)) ./ L_ref(nz);
        else
            H_est = H_true;
        end
        sigStart = timingOffset + stsLen + ltsLen + 1;
    else
        H_est = H_true;
        sigStart = txOut.preambleLen + 1;
    end

    % 2. Extract Signal & Data OFDM Symbols
    sigEnd = sigStart + symLen - 1;
    dataStart = sigEnd + 1;
    numDataSym = txOut.numDataSym;
    dataEnd = dataStart + numDataSym * symLen - 1;

    if dataEnd > length(rxSignal)
        rxSignal(end + 1 : dataEnd) = 0;
    end

    sigTimeCP = rxSignal(sigStart:sigEnd);
    if rxFlags.cp
        sigTime = sigTimeCP(N_cp + 1:end);
    else
        sigTime = sigTimeCP;
    end
    sigGrid = fft(sigTime, N_FFT);

    dataTimeVec = rxSignal(dataStart:dataEnd);
    dataTimeCP = reshape(dataTimeVec, symLen, numDataSym);
    if rxFlags.cp
        dataTime = dataTimeCP(N_cp + 1:end, :);
    else
        dataTime = dataTimeCP;
    end
    dataGrid = fft(dataTime, N_FFT);

    % 3. Frequency-Domain Equalization
    eqType = lower(strtrim(char(rxFlags.eq_type)));
    W_zf     = conj(H_est) ./ (abs(H_est).^2 + 1e-12);
    W_wiener = conj(H_est) ./ (abs(H_est).^2 + noiseVarFreq);

    % Decode Signal Field (using Wiener when available for robustness)
    if strcmp(eqType, 'none')
        sigEqGrid = sigGrid;
    elseif strcmp(eqType, 'zf')
        sigEqGrid = sigGrid .* W_zf;
    else
        sigEqGrid = sigGrid .* W_wiener;
    end
    [sigDataSyms, ~] = subcarrier_map_demap(sigEqGrid, 'demap', rxFlags.pilots);
    sigLLR = qam_mapper_demapper(sigDataSyms(:), 'BPSK', 'demap_soft');
    if rxFlags.interleaver
        sigDeint = interleaver_80211a(sigLLR, 48, 1, 'deinterleave');
    else
        sigDeint = sigLLR;
    end
    sigDecoded = fec_depuncture_viterbi(sigDeint, '1/2', cfg.phy.trellis, 'unquant');
    [sigMode, rxLengthBytes, signalFieldOk] = parseSignalField(sigDecoded, cfg);
    if ~signalFieldOk
        sigMode = frame.mode;
        rxLengthBytes = frame.numBytes;
    end

    % 4. Equalize & Decode Data Field
    [rxBeforeEqMat, ~] = subcarrier_map_demap(dataGrid, 'demap', rxFlags.pilots);
    rxBeforeEq = rxBeforeEqMat(:);

    rxAfterEqZF     = [];
    rxAfterEqWiener = [];
    outZF     = [];
    outWiener = [];

    if strcmp(eqType, 'zf') || strcmp(eqType, 'both')
        eqGridZF = dataGrid .* W_zf;
        [eqMatZF, ~] = subcarrier_map_demap(eqGridZF, 'demap', rxFlags.pilots);
        rxAfterEqZF = eqMatZF(:);
        outZF = decodeDataPath(rxAfterEqZF, [], [], frame, rxFlags, cfg);
    end

    if strcmp(eqType, 'wiener') || strcmp(eqType, 'both')
        eqGridW = dataGrid .* W_wiener;
        [eqMatW, ~] = subcarrier_map_demap(eqGridW, 'demap', rxFlags.pilots);
        rxAfterEqWiener = eqMatW(:);
        mu_k = real(W_wiener .* H_est);
        [muMat, ~] = subcarrier_map_demap(repmat(mu_k, 1, numDataSym), 'demap', rxFlags.pilots);
        [h2Mat, ~] = subcarrier_map_demap(repmat(abs(H_est).^2, 1, numDataSym), 'demap', rxFlags.pilots);
        outWiener = decodeDataPath(rxAfterEqWiener, muMat(:), h2Mat(:), frame, rxFlags, cfg);
    end

    if strcmp(eqType, 'none')
        rxAfterEq = rxBeforeEq;
        primaryOut = decodeDataPath(rxAfterEq, [], [], frame, rxFlags, cfg);
    elseif strcmp(eqType, 'zf')
        rxAfterEq = rxAfterEqZF;
        primaryOut = outZF;
    else
        % Default primary output for 'wiener' or 'both' is Wiener
        rxAfterEq = rxAfterEqWiener;
        primaryOut = outWiener;
    end

    rxOut = struct( ...
        'rxBits',          primaryOut.rxBits, ...
        'rxBytes',         primaryOut.rxBytes, ...
        'rxText',          primaryOut.rxText, ...
        'ber',             primaryOut.ber, ...
        'numErr',          primaryOut.numErr, ...
        'rxBeforeEq',      rxBeforeEq, ...
        'rxAfterEq',       rxAfterEq, ...
        'rxAfterEqZF',     rxAfterEqZF, ...
        'rxAfterEqWiener', rxAfterEqWiener, ...
        'zfResult',        outZF, ...
        'wienerResult',    outWiener, ...
        'H_est',           H_est, ...
        'H_true',          H_true, ...
        'signalFieldOk',   signalFieldOk, ...
        'rxMode',          sigMode, ...
        'rxLengthBytes',   rxLengthBytes, ...
        'timingOffset',    timingOffset);
end

function dec = decodeDataPath(rxDataSyms, muVec, snrWeightVec, frame, rxFlags, cfg)
    mode = frame.mode;
    isCoded = rxFlags.fec && ~strcmpi(mode.codeRate, 'uncoded');

    if ~isempty(muVec)
        symsForDemap = rxDataSyms ./ max(muVec(:), 1e-6);
    else
        symsForDemap = rxDataSyms;
    end

    rxLLR = qam_mapper_demapper(symsForDemap, mode.modType, 'demap_soft');
    if ~isempty(snrWeightVec)
        rxLLR = rxLLR .* repelem(snrWeightVec(:), mode.N_BPSC);
    end

    if rxFlags.interleaver
        rxDeint = interleaver_80211a(rxLLR, mode.N_CBPS, mode.N_BPSC, 'deinterleave');
    else
        rxDeint = rxLLR;
    end

    if isCoded
        rxUncoded = fec_depuncture_viterbi(rxDeint, mode.codeRate, cfg.phy.trellis, 'unquant');
    else
        rxUncoded = double(rxDeint < 0);
    end

    if rxFlags.scrambler
        rxDescrambled = scrambler_80211a(rxUncoded(1:length(rxUncoded)), cfg.scrambler_seed);
    else
        rxDescrambled = rxUncoded;
    end

    rxBits = rxDescrambled(1:frame.numSegBits);
    numErr = sum(rxBits ~= frame.segBits);
    ber    = numErr / frame.numSegBits;
    rxBytes = bitsToBytes(rxBits);
    rxText  = char(rxBytes);

    dec = struct('rxBits', rxBits, 'rxBytes', rxBytes, 'rxText', rxText, ...
        'numErr', numErr, 'ber', ber);
end

function [mode, lengthBytes, ok] = parseSignalField(sigBits, cfg)
    ok = false;
    mode = cfg.mode;
    lengthBytes = 0;
    if length(sigBits) < 18
        return;
    end
    rBits = sigBits(1:4).';
    parityRx = sigBits(18);
    parityCalc = mod(sum(sigBits(1:17)), 2);
    if parityRx ~= parityCalc
        return;
    end
    lenWeights = 2.^(0:11);
    lengthBytes = sum(double(sigBits(6:17).') .* lenWeights);

    rateTable = cfg.phy.rateTable;
    for idx = 1:size(rateTable, 1)
        if isequal(rateTable{idx, 2}, rBits)
            mode = resolve_mode_params(rateTable{idx, 1}, '', cfg);
            ok = true;
            return;
        end
    end
end

function offset = detectFrameStartSTS_LTS(rxSignal, preamble, stsLen, gi2Len, N_FFT)
    % Coarse timing via delayed autocorrelation (lag 16) over STS, refined by LTS cross-correlation
    L_corr = 16;
    win = 48;
    nSamp = min(length(rxSignal), stsLen + gi2Len + 2 * N_FFT + 40);
    r = rxSignal(1:nSamp);

    if length(r) < win + L_corr
        offset = 0;
        return;
    end

    P = zeros(length(r) - L_corr - win + 1, 1);
    R = zeros(size(P));
    for n = 1:length(P)
        seg1 = r(n : n + win - 1);
        seg2 = r(n + L_corr : n + L_corr + win - 1);
        P(n) = sum(conj(seg1) .* seg2);
        R(n) = sum(abs(seg2).^2) + 1e-12;
    end
    M = abs(P).^2 ./ (R.^2);
    [~, coarseIdx] = max(M);
    coarseOffset = max(0, coarseIdx - 1);

    % Fine timing using LTS time-domain template
    ltsRef = ifft(preamble.L_grid, N_FFT);
    searchStart = max(1, coarseOffset + stsLen + gi2Len - 16);
    searchEnd   = min(length(rxSignal) - N_FFT + 1, coarseOffset + stsLen + gi2Len + 24);
    if searchEnd >= searchStart
        bestVal = -1;
        bestIdx = searchStart;
        for idx = searchStart:searchEnd
            c = abs(sum(rxSignal(idx : idx + N_FFT - 1) .* conj(ltsRef)));
            if c > bestVal
                bestVal = c;
                bestIdx = idx;
            end
        end
        offset = max(0, bestIdx - 1 - stsLen - gi2Len);
    else
        offset = coarseOffset;
    end
end

function bytes = bitsToBytes(bits)
    b = double(bits(:));
    numPad = mod(-length(b), 8);
    b = [b; zeros(numPad, 1)];
    mat = reshape(b, 8, []).';
    weights = 2.^(0:7).';
    bytes = uint8(mat * weights).';
end
