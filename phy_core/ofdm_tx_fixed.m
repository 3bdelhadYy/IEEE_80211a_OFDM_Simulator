function txOut = ofdm_tx_fixed(frameOrData, cfgOrMod, codeRate, cfgOpt)
%OFDM_TX_FIXED Fixed-point IEEE 802.11a OFDM transmitter.

    if isstruct(frameOrData) && isfield(frameOrData, 'signalBits')
        frame = frameOrData;
        if nargin < 2 || isempty(cfgOrMod)
            cfg = get_default_config();
        else
            cfg = cfgOrMod;
        end
    else
        if nargin < 4 || isempty(cfgOpt)
            cfg = get_default_config();
        else
            cfg = cfgOpt;
        end
        if nargin < 2 || isempty(cfgOrMod)
            modType = cfg.mode.modType;
        else
            modType = cfgOrMod;
        end
        if nargin < 3 || isempty(codeRate)
            codeRate = cfg.mode.codeRate;
        end
        frames = build_80211a_frame(frameOrData, modType, codeRate, cfg);
        frame = frames(1);
    end

    [WL, FL_map, FL_fft, ~, fm] = fxpParams(cfg);
    mode = frame.mode;
    N_FFT = cfg.phy.N_FFT;
    N_cp = cfg.phy.N_cp;

    qMap = @(x) quantComplex(x, WL, FL_map, fm);
    qFft = @(x) quantComplex(x, WL, FL_fft, fm);

    sigEncoded = fec_encode_puncture(frame.signalBits, '1/2', cfg.phy.trellis);
    if cfg.tx.interleaver
        sigBitsMap = interleaver_80211a(sigEncoded, 48, 1, 'interleave');
    else
        sigBitsMap = sigEncoded;
    end
    sigSymsFi = qMap(qam_mapper_demapper(sigBitsMap, 'BPSK', 'map'));
    sigGridFi = qMap(subcarrier_map_demap(double(sigSymsFi), 'map', cfg.tx.pilots, 1));
    sigTimeFi = qFft(ifft(double(sigGridFi), N_FFT));
    if cfg.tx.cp
        sigTimeOutFi = qFft([sigTimeFi(end - N_cp + 1:end, :); sigTimeFi]);
    else
        sigTimeOutFi = sigTimeFi;
    end

    isCoded = cfg.tx.fec && ~strcmpi(mode.codeRate, 'uncoded');
    if isCoded
        bitsPerSym = mode.N_DBPS;
        tailLen = cfg.phy.tailLen;
    else
        bitsPerSym = mode.N_CBPS;
        tailLen = 0;
    end

    numDataSym = ceil((length(frame.segBits) + tailLen) / bitsPerSym);
    padLen = numDataSym * bitsPerSym - length(frame.segBits) - tailLen;
    txUncoded = [frame.segBits; zeros(padLen, 1); zeros(tailLen, 1)];

    if cfg.tx.scrambler
        txScrambled = scrambler_80211a(txUncoded, cfg.scrambler_seed);
        if isCoded
            txScrambled(end - tailLen + 1:end) = 0;
        end
    else
        txScrambled = txUncoded;
    end

    if isCoded
        codedBits = fec_encode_puncture(txScrambled, mode.codeRate, cfg.phy.trellis);
    else
        codedBits = txScrambled;
    end
    if cfg.tx.interleaver
        bitsForMap = interleaver_80211a(codedBits, mode.N_CBPS, mode.N_BPSC, 'interleave');
    else
        bitsForMap = codedBits;
    end

    txDataSymsFi = qMap(qam_mapper_demapper(bitsForMap, mode.modType, 'map'));
    dataMatFi = reshape(txDataSymsFi, cfg.phy.N_data, numDataSym);
    dataGridFi = qMap(subcarrier_map_demap(double(dataMatFi), 'map', cfg.tx.pilots, 1));
    dataTimeFi = qFft(ifft(double(dataGridFi), N_FFT));
    if cfg.tx.cp
        dataTimeOutFi = qFft([dataTimeFi(end - N_cp + 1:end, :); dataTimeFi]);
    else
        dataTimeOutFi = dataTimeFi;
    end

    if cfg.tx.preamble
        if cfg.tx.cp
            preambleFi = qFft([frame.preamble.sts_cp; frame.preamble.lts_cp]);
        else
            preambleFi = qFft([frame.preamble.sts_nocp; frame.preamble.lts_nocp]);
        end
    else
        preambleFi = fi(complex(zeros(0, 1)), 1, WL, FL_fft, fm);
    end

    txSignalFi = qFft([preambleFi; sigTimeOutFi(:); dataTimeOutFi(:)]);
    txSignal = double(txSignalFi);

    txOut = struct( ...
        'txSignal',    txSignal, ...
        'txSignalFi',  txSignalFi, ...
        'txDataSyms',  double(txDataSymsFi), ...
        'txDataGrid',  double(dataGridFi), ...
        'numDataSym',  numDataSym, ...
        'padLen',      padLen, ...
        'tailLen',     tailLen, ...
        'preambleLen', length(preambleFi), ...
        'signalLen',   numel(sigTimeOutFi), ...
        'frame',       frame, ...
        'cfg',         cfg);
end

function [WL, FL_map, FL_fft, FL_eq, fm] = fxpParams(cfg)
    if isfield(cfg, 'fxp')
        fxp = cfg.fxp;
    else
        fxp = struct();
    end
    WL = getFxp(fxp, 'wordLength', 16);
    FL_map = getFxp(fxp, 'fracLengthMap', 14);
    FL_fft = getFxp(fxp, 'fracLengthFft', 13);
    FL_eq = getFxp(fxp, 'fracLengthEq', 13);
    roundingMethod = getFxp(fxp, 'roundingMethod', 'Nearest');
    overflowAction = getFxp(fxp, 'overflowAction', 'Saturate');
    fm = fimath('RoundingMethod', roundingMethod, 'OverflowAction', overflowAction, ...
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
    z = double(r) + 1j * double(i);
    zFi = fi(z, 1, WL, FL, fm);
    zFi = reshape(zFi, originalSize);
end
