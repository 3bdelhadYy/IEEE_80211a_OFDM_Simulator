function txOut = ofdm_tx_float(frameOrData, cfgOrMod, codeRate, cfgOpt)
%OFDM_TX_FLOAT Floating-point IEEE 802.11a OFDM transmitter with toggleable blocks.
%   txOut = ofdm_tx_float(frame, cfg)
%   txOut = ofdm_tx_float(dataInput, modType, codeRate, cfg)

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

    mode = frame.mode;
    N_FFT = cfg.phy.N_FFT;
    N_cp  = cfg.phy.N_cp;

    % 1. Signal Field (1 OFDM symbol, fixed BPSK, rate 1/2, unscrambled)
    sigEncoded = fec_encode_puncture(frame.signalBits, '1/2', cfg.phy.trellis);
    if cfg.tx.interleaver
        sigBitsMap = interleaver_80211a(sigEncoded, 48, 1, 'interleave');
    else
        sigBitsMap = sigEncoded;
    end
    sigSyms = qam_mapper_demapper(sigBitsMap, 'BPSK', 'map');
    sigGrid = subcarrier_map_demap(sigSyms, 'map', cfg.tx.pilots, 1);
    sigTime = ifft(sigGrid, N_FFT);
    if cfg.tx.cp
        sigTimeOut = [sigTime(end - N_cp + 1:end, :); sigTime];
    else
        sigTimeOut = sigTime;
    end

    % 2. Data Field
    isCoded = cfg.tx.fec && ~strcmpi(mode.codeRate, 'uncoded');
    if isCoded
        bitsPerSym = mode.N_DBPS;
        tailLen = cfg.phy.tailLen;
    else
        bitsPerSym = mode.N_CBPS;
        tailLen = 0;
    end

    segBits = frame.segBits;
    numDataSym = ceil((length(segBits) + tailLen) / bitsPerSym);
    padLen = numDataSym * bitsPerSym - length(segBits) - tailLen;
    txUncoded = [segBits; zeros(padLen, 1); zeros(tailLen, 1)];

    % Scrambler (keep 6 tail bits at zero after scrambling when FEC is active)
    if cfg.tx.scrambler
        txScrambled = scrambler_80211a(txUncoded, cfg.scrambler_seed);
        if isCoded
            txScrambled(end - tailLen + 1:end) = 0;
        end
    else
        txScrambled = txUncoded;
    end

    % FEC Encoder + Puncturing
    if isCoded
        codedBits = fec_encode_puncture(txScrambled, mode.codeRate, cfg.phy.trellis);
    else
        codedBits = txScrambled;
    end

    % Interleaver
    if cfg.tx.interleaver
        bitsForMap = interleaver_80211a(codedBits, mode.N_CBPS, mode.N_BPSC, 'interleave');
    else
        bitsForMap = codedBits;
    end

    % QAM Constellation Mapping
    txDataSyms = qam_mapper_demapper(bitsForMap, mode.modType, 'map');

    % Subcarrier Mapping + Pilots + 64-pt IFFT + CP
    dataMat  = reshape(txDataSyms, cfg.phy.N_data, numDataSym);
    dataGrid = subcarrier_map_demap(dataMat, 'map', cfg.tx.pilots, 1);
    dataTime = ifft(dataGrid, N_FFT);
    if cfg.tx.cp
        dataTimeOut = [dataTime(end - N_cp + 1:end, :); dataTime];
    else
        dataTimeOut = dataTime;
    end

    % 3. Preamble + Signal + Data Assembly
    if cfg.tx.preamble
        if cfg.tx.cp
            preambleTime = [frame.preamble.sts_cp; frame.preamble.lts_cp];
        else
            preambleTime = [frame.preamble.sts_nocp; frame.preamble.lts_nocp];
        end
    else
        preambleTime = zeros(0, 1);
    end

    txSignal = [preambleTime; sigTimeOut(:); dataTimeOut(:)];

    txOut = struct( ...
        'txSignal',    txSignal, ...
        'txDataSyms',  txDataSyms, ...
        'txDataGrid',  dataGrid, ...
        'numDataSym',  numDataSym, ...
        'padLen',      padLen, ...
        'tailLen',     tailLen, ...
        'preambleLen', length(preambleTime), ...
        'signalLen',   numel(sigTimeOut), ...
        'frame',       frame, ...
        'cfg',         cfg);
end
