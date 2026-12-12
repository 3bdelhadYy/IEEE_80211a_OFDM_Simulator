function rxOut = ofdm_rx_fixed(chOutOrSignal, txOut, cfg)
%OFDM_RX_FIXED Fixed-point IEEE 802.11a OFDM receiver.

    if nargin < 3 || isempty(cfg)
        cfg = txOut.cfg;
    end
    [WL, ~, FL_fft, FL_eq, fm] = fxpParams(cfg);

    if isstruct(chOutOrSignal)
        rxDouble = double(chOutOrSignal.rxSignal(:));
        H_true = chOutOrSignal.H_true(:);
        noiseVarFreq = chOutOrSignal.noiseVarFreq;
    else
        rxDouble = double(chOutOrSignal(:));
        H_true = fft(cfg.channel.h(:), cfg.phy.N_FFT);
        noiseVarFreq = 0;
    end
    rxSignalFi = quantComplex(rxDouble, WL, FL_fft, fm);
    rxSignal = double(rxSignalFi);

    rxFlags = cfg.rx;
    if isfield(cfg, 'mirror_tx_rx') && cfg.mirror_tx_rx
        rxFlags.scrambler = cfg.tx.scrambler;
        rxFlags.fec = cfg.tx.fec;
        rxFlags.interleaver = cfg.tx.interleaver;
        rxFlags.pilots = cfg.tx.pilots;
        rxFlags.cp = cfg.tx.cp;
    end

    frame = txOut.frame;
    N_FFT = cfg.phy.N_FFT;
    N_cp = cfg.phy.N_cp;
    symLen = N_FFT + N_cp * rxFlags.cp;

    timingOffset = 0;
    hasPreamble = cfg.tx.preamble && (txOut.preambleLen > 0);
    if hasPreamble && ~strcmpi(rxFlags.sync_mode, 'ideal')
        stsLen = 2 * N_FFT + (rxFlags.cp * 32);
        ltsLen = 2 * N_FFT + (rxFlags.cp * 32);
        gi2Len = rxFlags.cp * 32;
        if strcmpi(rxFlags.sync_mode, 'sts_lts')
            timingOffset = detectFrameStartSTS_LTS(rxSignal, frame.preamble, stsLen, gi2Len, N_FFT);
        end

        ltsStart = timingOffset + stsLen + gi2Len + 1;
        if ltsStart + 2 * N_FFT - 1 <= length(rxSignal)
            lts1 = quantComplex(rxSignal(ltsStart:ltsStart + N_FFT - 1), WL, FL_fft, fm);
            lts2 = quantComplex(rxSignal(ltsStart + N_FFT:ltsStart + 2 * N_FFT - 1), WL, FL_fft, fm);
            L1_freq = quantComplex(fft(double(lts1), N_FFT), WL, FL_fft, fm);
            L2_freq = quantComplex(fft(double(lts2), N_FFT), WL, FL_fft, fm);
            L_avg = quantComplex(0.5 * (double(L1_freq) + double(L2_freq)), WL, FL_fft, fm);

            actIdx = frame.preamble.activeIdx;
            L_ref = frame.preamble.L_seq;
            nz = (L_ref ~= 0);
            H_est_double = ones(N_FFT, 1);
            H_est_double(actIdx(nz)) = double(L_avg(actIdx(nz))) ./ L_ref(nz);
            H_estFi = quantComplex(H_est_double, WL, FL_eq, fm);
        else
            H_estFi = quantComplex(H_true, WL, FL_eq, fm);
        end
        sigStart = timingOffset + stsLen + ltsLen + 1;
    else
        H_estFi = quantComplex(H_true, WL, FL_eq, fm);
        sigStart = txOut.preambleLen + 1;
    end
    H_est = double(H_estFi);

    sigEnd = sigStart + symLen - 1;
    dataStart = sigEnd + 1;
    numDataSym = txOut.numDataSym;
    dataEnd = dataStart + numDataSym * symLen - 1;
    if dataEnd > length(rxSignal)
        rxSignal(end + 1:dataEnd) = 0;
    end

    sigTimeCP = quantComplex(rxSignal(sigStart:sigEnd), WL, FL_fft, fm);
    if rxFlags.cp
        sigTime = sigTimeCP(N_cp + 1:end);
    else
        sigTime = sigTimeCP;
    end
    sigGridFi = quantComplex(fft(double(sigTime), N_FFT), WL, FL_fft, fm);

    dataTimeVec = quantComplex(rxSignal(dataStart:dataEnd), WL, FL_fft, fm);
    dataTimeCP = reshape(double(dataTimeVec), symLen, numDataSym);
    if rxFlags.cp
        dataTime = quantComplex(dataTimeCP(N_cp + 1:end, :), WL, FL_fft, fm);
    else
        dataTime = quantComplex(dataTimeCP, WL, FL_fft, fm);
    end
    dataGridFi = quantComplex(fft(double(dataTime), N_FFT), WL, FL_fft, fm);

    H_double = double(H_estFi);
    denomZf = max(abs(H_double).^2 + 1e-12, 1e-4);
    denomW = max(abs(H_double).^2 + max(noiseVarFreq, 0), 1e-4);
    W_zfFi = quantComplex(conj(H_double) ./ denomZf, WL, FL_eq, fm);
    W_wienerFi = quantComplex(conj(H_double) ./ denomW, WL, FL_eq, fm);

    eqType = lower(strtrim(char(rxFlags.eq_type)));
    if strcmp(eqType, 'none')
        sigEqFi = sigGridFi;
    elseif strcmp(eqType, 'zf')
        sigEqFi = quantComplex(double(sigGridFi) .* double(W_zfFi), WL, FL_eq, fm);
    else
        sigEqFi = quantComplex(double(sigGridFi) .* double(W_wienerFi), WL, FL_eq, fm);
    end
    [sigDataSyms, ~] = subcarrier_map_demap(double(sigEqFi), 'demap', rxFlags.pilots);
    sigLLR = qam_mapper_demapper(sigDataSyms(:), 'BPSK', 'demap_soft');
    sigLLR = double(quantComplex(sigLLR, WL, FL_eq, fm));
    if rxFlags.interleaver
        sigDeint = interleaver_80211a(sigLLR, 48, 1, 'deinterleave');
    else
        sigDeint = sigLLR;
    end
    sigDecoded = fec_depuncture_viterbi(sigDeint, '1/2', cfg.phy.trellis, 'soft', cfg.fxp.viterbiSoftBits);
    [sigMode, rxLengthBytes, signalFieldOk] = parseSignalField(sigDecoded, cfg);
    if ~signalFieldOk
        sigMode = frame.mode;
        rxLengthBytes = frame.numBytes;
    end

    [rxBeforeEqMat, ~] = subcarrier_map_demap(double(dataGridFi), 'demap', rxFlags.pilots);
    rxBeforeEq = double(rxBeforeEqMat(:));

    rxAfterEqZF = [];
    rxAfterEqWiener = [];
    outZF = [];
    outWiener = [];

    if strcmp(eqType, 'zf') || strcmp(eqType, 'both')
        eqGrid = quantComplex(double(dataGridFi) .* double(W_zfFi), WL, FL_eq, fm);
        [eqMat, ~] = subcarrier_map_demap(double(eqGrid), 'demap', rxFlags.pilots);
        rxAfterEqZF = double(eqMat(:));
        outZF = decodeDataPath(rxAfterEqZF, [], [], frame, rxFlags, cfg);
    end

    if strcmp(eqType, 'wiener') || strcmp(eqType, 'both')
        eqGrid = quantComplex(double(dataGridFi) .* double(W_wienerFi), WL, FL_eq, fm);
        [eqMat, ~] = subcarrier_map_demap(double(eqGrid), 'demap', rxFlags.pilots);
        rxAfterEqWiener = double(eqMat(:));

        muK = real(double(W_wienerFi) .* H_est);
        muFi = quantComplex(muK, WL, FL_eq, fm);
        h2Fi = quantComplex(abs(H_est).^2, WL, FL_eq, fm);
        [muMat, ~] = subcarrier_map_demap(repmat(double(muFi), 1, numDataSym), 'demap', rxFlags.pilots);
        [h2Mat, ~] = subcarrier_map_demap(repmat(double(h2Fi), 1, numDataSym), 'demap', rxFlags.pilots);
        outWiener = decodeDataPath(rxAfterEqWiener, muMat(:), h2Mat(:), frame, rxFlags, cfg);
    end

    if strcmp(eqType, 'none')
        rxAfterEq = rxBeforeEq;
        primaryOut = decodeDataPath(rxAfterEq, [], [], frame, rxFlags, cfg);
    elseif strcmp(eqType, 'zf')
        rxAfterEq = rxAfterEqZF;
        primaryOut = outZF;
    else
        rxAfterEq = rxAfterEqWiener;
        primaryOut = outWiener;
    end

    rxOut = struct( ...
        'rxBits', primaryOut.rxBits, 'rxBytes', primaryOut.rxBytes, 'rxText', primaryOut.rxText, ...
        'ber', primaryOut.ber, 'numErr', primaryOut.numErr, ...
        'rxBeforeEq', rxBeforeEq, 'rxAfterEq', rxAfterEq, ...
        'rxAfterEqZF', rxAfterEqZF, 'rxAfterEqWiener', rxAfterEqWiener, ...
        'zfResult', outZF, 'wienerResult', outWiener, ...
        'H_est', H_est, 'H_true', double(H_true), 'signalFieldOk', signalFieldOk, ...
        'rxMode', sigMode, 'rxLengthBytes', rxLengthBytes, 'timingOffset', timingOffset);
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
    fxp = cfg.fxp;
    rxLLR = double(quantComplex(rxLLR, fxp.wordLength, fxp.fracLengthEq, ...
        fimath('RoundingMethod', fxp.roundingMethod, 'OverflowAction', fxp.overflowAction, ...
        'ProductMode', 'FullPrecision', 'SumMode', 'FullPrecision')));

    if rxFlags.interleaver
        rxDeint = interleaver_80211a(rxLLR, mode.N_CBPS, mode.N_BPSC, 'deinterleave');
    else
        rxDeint = rxLLR;
    end

    if isCoded
        rxUncoded = fec_depuncture_viterbi(rxDeint, mode.codeRate, cfg.phy.trellis, 'soft', fxp.viterbiSoftBits);
    else
        rxUncoded = double(rxDeint < 0);
    end
    if rxFlags.scrambler
        rxDescrambled = scrambler_80211a(rxUncoded, cfg.scrambler_seed);
    else
        rxDescrambled = rxUncoded;
    end
    rxBits = rxDescrambled(1:frame.numSegBits);
    numErr = sum(rxBits ~= frame.segBits);
    ber = numErr / frame.numSegBits;
    rxBytes = bitsToBytes(rxBits);
    rxText = char(rxBytes);
    dec = struct('rxBits', rxBits, 'rxBytes', rxBytes, 'rxText', rxText, 'numErr', numErr, 'ber', ber);
end

function [WL, FL_map, FL_fft, FL_eq, fm] = fxpParams(cfg)
    fxp = cfg.fxp;
    WL = getFxp(fxp, 'wordLength', 16);
    FL_map = getFxp(fxp, 'fracLengthMap', 14);
    FL_fft = getFxp(fxp, 'fracLengthFft', 13);
    FL_eq = getFxp(fxp, 'fracLengthEq', 13);
    fm = fimath('RoundingMethod', getFxp(fxp, 'roundingMethod', 'Nearest'), ...
        'OverflowAction', getFxp(fxp, 'overflowAction', 'Saturate'), ...
        'ProductMode', 'FullPrecision', 'SumMode', 'FullPrecision');
end

function value = getFxp(fxp, name, defaultValue)
    if isfield(fxp, name) && ~isempty(fxp.(name))
        value = fxp.(name);
    else
        value = defaultValue;
    end
end

function zFi = quantComplex(x, WL, FL, fm)
    originalSize = size(x);
    r = fi(real(double(x)), 1, WL, FL, fm);
    i = fi(imag(double(x)), 1, WL, FL, fm);
    zFi = fi(double(r) + 1j * double(i), 1, WL, FL, fm);
    zFi = reshape(zFi, originalSize);
end

function [mode, lengthBytes, ok] = parseSignalField(sigBits, cfg)
    ok = false;
    mode = cfg.mode;
    lengthBytes = 0;
    if length(sigBits) < 18
        return;
    end
    rBits = sigBits(1:4).';
    if sigBits(18) ~= mod(sum(sigBits(1:17)), 2)
        return;
    end
    lengthBytes = sum(double(sigBits(6:17).') .* 2.^(0:11));
    for idx = 1:size(cfg.phy.rateTable, 1)
        if isequal(cfg.phy.rateTable{idx, 2}, rBits)
            mode = resolve_mode_params(cfg.phy.rateTable{idx, 1}, '', cfg);
            ok = true;
            return;
        end
    end
end

function offset = detectFrameStartSTS_LTS(rxSignal, preamble, stsLen, gi2Len, N_FFT)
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
        seg1 = r(n:n + win - 1);
        seg2 = r(n + L_corr:n + L_corr + win - 1);
        P(n) = sum(conj(seg1) .* seg2);
        R(n) = sum(abs(seg2).^2) + 1e-12;
    end
    [~, coarseIdx] = max(abs(P).^2 ./ R.^2);
    coarseOffset = max(0, coarseIdx - 1);
    ltsRef = ifft(preamble.L_grid, N_FFT);
    searchStart = max(1, coarseOffset + stsLen + gi2Len - 16);
    searchEnd = min(length(rxSignal) - N_FFT + 1, coarseOffset + stsLen + gi2Len + 24);
    if searchEnd >= searchStart
        bestVal = -1;
        bestIdx = searchStart;
        for idx = searchStart:searchEnd
            c = abs(sum(rxSignal(idx:idx + N_FFT - 1) .* conj(ltsRef)));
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
    bytes = uint8(mat * 2.^(0:7).').';
end
