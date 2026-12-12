function [frames, meta] = build_80211a_frame(dataInput, modType, codeRate, cfg)
%BUILD_80211A_FRAME Segments payload into 1000-byte chunks and builds 802.11a PPDU frames.
%   [frames, meta] = build_80211a_frame(dataInput, modType, codeRate, cfg)
%   dataInput can be char/string, uint8 byte vector, or binary vector (0/1).

    if nargin < 4 || isempty(cfg)
        cfg = get_default_config();
    end
    if nargin < 2 || isempty(modType)
        modType = cfg.mode.modType;
    end
    if nargin < 3 || isempty(codeRate)
        codeRate = cfg.mode.codeRate;
    end

    mode = resolve_mode_params(modType, codeRate, cfg);

    % Convert input into byte and bit representations
    if ischar(dataInput) || isstring(dataInput)
        rawBytes = uint8(char(dataInput));
        rawBytes = rawBytes(:).';
        rawBits = bytesToBits(rawBytes);
        isByteInput = true;
    elseif isa(dataInput, 'uint8')
        rawBytes = dataInput(:).';
        rawBits = bytesToBits(rawBytes);
        isByteInput = true;
    elseif isnumeric(dataInput) || islogical(dataInput)
        rawBits = double(dataInput(:));
        numPadByte = mod(-length(rawBits), 8);
        padded = [rawBits; zeros(numPadByte, 1)];
        rawBytes = bitsToBytes(padded);
        isByteInput = false;
    else
        error('Unsupported dataInput type: %s', class(dataInput));
    end

    segBitsMax = cfg.segmentBytes * 8;
    totalBits = length(rawBits);
    if totalBits == 0
        error('dataInput must not be empty.');
    end

    numSegments = ceil(totalBits / segBitsMax);
    preambleStruct = buildPreamble(cfg);

    frames = repmat(struct( ...
        'segmentIndex', 0, ...
        'numSegments',  0, ...
        'mode',         mode, ...
        'preamble',     preambleStruct, ...
        'signalBits',   [], ...
        'segBits',      [], ...
        'numSegBits',   0, ...
        'numBytes',     0, ...
        'dataBits',     [], ...
        'isByteInput',  isByteInput), numSegments, 1);

    for s = 1:numSegments
        iStart = (s - 1) * segBitsMax + 1;
        iEnd   = min(s * segBitsMax, totalBits);
        segBits = rawBits(iStart:iEnd);
        segByteLen = ceil(length(segBits) / 8);

        % Signal field (24 bits): Rate (4), Reserved (1), Length (12), Parity (1), Tail (6)
        lenBits = double(bitget(segByteLen, 1:12));
        sig17   = [mode.rateBits(:); 0; lenBits(:)];
        parity  = mod(sum(sig17), 2);
        signalBits = [sig17; parity; zeros(6, 1)];

        % Pre-compute standard coded-mode padded dataBits (tail + pad to integer N_DBPS)
        tailLen = cfg.phy.tailLen * (~strcmpi(mode.codeRate, 'uncoded'));
        numSym = ceil((length(segBits) + tailLen) / mode.N_DBPS);
        padLen = numSym * mode.N_DBPS - length(segBits) - tailLen;
        dataBits = [segBits; zeros(padLen, 1); zeros(tailLen, 1)];

        frames(s).segmentIndex = s;
        frames(s).numSegments  = numSegments;
        frames(s).mode         = mode;
        frames(s).preamble     = preambleStruct;
        frames(s).signalBits   = signalBits;
        frames(s).segBits      = segBits;
        frames(s).numSegBits   = length(segBits);
        frames(s).numBytes     = segByteLen;
        frames(s).dataBits     = dataBits;
        frames(s).isByteInput  = isByteInput;
    end

    meta = struct( ...
        'numSegments', numSegments, ...
        'totalBytes',  length(rawBytes), ...
        'totalBits',   totalBits, ...
        'rawBytes',    rawBytes, ...
        'rawBits',     rawBits, ...
        'mode',        mode, ...
        'isByteInput', isByteInput);
end

function pre = buildPreamble(cfg)
    N_FFT = cfg.phy.N_FFT;
    offsets53 = (-26:26).';
    activeIdx = mod(offsets53, N_FFT) + 1;

    % Short Training Sequence S_{-26,26} (PDF p. 7)
    S_seq = sqrt(13/6) * [ ...
        0, 0, 1+1j, 0, 0, 0, -1-1j, 0, 0, 0, 1+1j, 0, 0, 0, -1-1j, 0, 0, 0, -1-1j, 0, 0, 0, 1+1j, 0, 0, 0, 0, ...
        0, 0, 0, -1-1j, 0, 0, 0, -1-1j, 0, 0, 0, 1+1j, 0, 0, 0, 1+1j, 0, 0, 0, 1+1j, 0, 0, 0, 1+1j, 0, 0].';
    S_grid = zeros(N_FFT, 1);
    S_grid(activeIdx) = S_seq;
    s_time = ifft(S_grid, N_FFT);
    sts_cp   = [s_time(33:64); s_time; s_time]; % 160 samples (10 x 16)
    sts_nocp = [s_time; s_time];               % 128 samples

    % Long Training Sequence L_{-26,26} (PDF p. 7)
    L_seq = [ ...
        1, 1, -1, -1, 1, 1, -1, 1, -1, 1, 1, 1, 1, 1, 1, -1, -1, 1, 1, -1, 1, -1, 1, 1, 1, 1, 0, ...
        1, -1, -1, 1, 1, -1, 1, -1, 1, -1, -1, -1, -1, -1, 1, 1, -1, -1, 1, -1, 1, -1, 1, 1, 1, 1].';
    L_grid = zeros(N_FFT, 1);
    L_grid(activeIdx) = L_seq;
    l_time = ifft(L_grid, N_FFT);
    lts_cp   = [l_time(33:64); l_time; l_time]; % 160 samples (GI2=32 + 2x64)
    lts_nocp = [l_time; l_time];               % 128 samples

    pre = struct( ...
        'S_grid',    S_grid, ...
        'L_grid',    L_grid, ...
        'L_seq',     L_seq, ...
        'activeIdx', activeIdx, ...
        'sts_cp',    sts_cp, ...
        'sts_nocp',  sts_nocp, ...
        'lts_cp',    lts_cp, ...
        'lts_nocp',  lts_nocp);
end

function bits = bytesToBits(bytes)
    b = uint8(bytes(:));
    n = length(b);
    mat = zeros(n, 8);
    for k = 1:8
        mat(:, k) = double(bitget(b, k));
    end
    bits = reshape(mat.', [], 1);
end

function bytes = bitsToBytes(bits)
    b = double(bits(:));
    numPad = mod(-length(b), 8);
    b = [b; zeros(numPad, 1)];
    mat = reshape(b, 8, []).';
    weights = 2.^(0:7).';
    bytes = uint8(mat * weights).';
end
