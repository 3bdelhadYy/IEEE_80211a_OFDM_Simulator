function txt = generate_sample_text(numBytes, seed, outPath)
%GENERATE_SAMPLE_TEXT Generates deterministic printable ASCII sample text of exact byte length.
%   txt = generate_sample_text(numBytes, seed, outPath)

    if nargin < 1 || isempty(numBytes)
        numBytes = 1000;
    end
    if nargin < 2 || isempty(seed)
        seed = 42;
    end

    rngState = rng;
    cleanupObj = onCleanup(@() rng(rngState));
    rng(seed);

    templates = { ...
        'CIE 478 IEEE 802.11a OFDM Physical Layer Verification Payload. '; ...
        'Subcarriers: 64 total (48 data, 4 pilots at +/-7,+/-21, 12 null). '; ...
        'Cyclic prefix: 16 samples (0.8 us) eliminates indoor multipath ISI. '; ...
        'FEC: K=7 convolutional code (g0=133, g1=171), rates 1/2, 2/3, 3/4. '; ...
        'Equalization: Zero-Forcing (ZF) vs Wiener (LMMSE) across 6..54 Mbps. '; ...
        'Packet segment integrity check with ASCII text and numbers 0123456789! ' ...
    };

    buf = '';
    idx = 1;
    while length(buf) < numBytes
        lineStr = sprintf('[SEG-%03d] %s\n', idx, templates{mod(idx - 1, numel(templates)) + 1});
        buf = [buf, lineStr]; %#ok<AGROW>
        idx = idx + 1;
    end
    txt = buf(1:numBytes);

    if nargin >= 3 && ~isempty(outPath)
        fid = fopen(outPath, 'wb');
        if fid == -1
            error('Could not open file for writing: %s', outPath);
        end
        fwrite(fid, uint8(txt), 'uint8');
        fclose(fid);
    end
end
