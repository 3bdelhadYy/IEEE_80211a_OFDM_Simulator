function decodedBits = fec_depuncture_viterbi(rxMetrics, codeRate, trellis, decisionMode, nsdec)
%FEC_DEPUNCTURE_VITERBI De-puncturing and Viterbi decoding for IEEE 802.11a.
%   decodedBits = fec_depuncture_viterbi(rxMetrics, codeRate, trellis, decisionMode, nsdec)
%   decisionMode: 'unquant' (default), 'soft' (quantized 0..2^nsdec-1), or 'hard'.

    if nargin < 3 || isempty(trellis)
        trellis = poly2trellis(7, [133 171]);
    end
    if nargin < 4 || isempty(decisionMode)
        decisionMode = 'unquant';
    end
    if nargin < 5 || isempty(nsdec)
        nsdec = 4;
    end

    rateNorm = lower(strtrim(char(codeRate)));
    metrics = double(rxMetrics(:));

    switch rateNorm
        case 'uncoded'
            if strcmpi(decisionMode, 'hard')
                decodedBits = double(metrics > 0.5);
            else
                decodedBits = double(metrics < 0);
            end
            return;
        case '1/2'
            puncPat = [];
            unpuncLen = length(metrics);
        case '2/3'
            puncPat = [1; 1; 1; 0];
            unpuncLen = length(metrics) * 4 / 3;
        case '3/4'
            puncPat = [1; 1; 1; 0; 0; 1];
            unpuncLen = length(metrics) * 3 / 2;
        otherwise
            error('Unsupported code rate: %s', char(codeRate));
    end

    numInfoEst = floor(unpuncLen / 2);
    tblen = max(1, min(35, numInfoEst));

    switch lower(decisionMode)
        case 'unquant'
            if isempty(puncPat)
                decodedBits = vitdec(metrics, trellis, tblen, 'term', 'unquant');
            else
                decodedBits = vitdec(metrics, trellis, tblen, 'term', 'unquant', puncPat);
            end

        case 'soft'
            % Map positive LLR (bit 0) -> 0 and negative LLR (bit 1) -> 2^nsdec - 1
            maxLevel = 2^nsdec - 1;
            clipLim = max(2.5 * mean(abs(metrics)), 1e-6);
            normVal = max(-clipLim, min(clipLim, metrics)) / clipLim; % +1 => bit 0, -1 => bit 1
            qMetrics = round((1 - normVal) * 0.5 * maxLevel);
            qMetrics = max(0, min(maxLevel, qMetrics));
            if isempty(puncPat)
                decodedBits = vitdec(qMetrics, trellis, tblen, 'term', 'soft', nsdec);
            else
                decodedBits = vitdec(qMetrics, trellis, tblen, 'term', 'soft', nsdec, puncPat);
            end

        case 'hard'
            if all(ismember(unique(metrics), [0, 1]))
                hardBits = metrics;
            else
                hardBits = double(metrics < 0);
            end
            if isempty(puncPat)
                decodedBits = vitdec(hardBits, trellis, tblen, 'term', 'hard');
            else
                decodedBits = vitdec(hardBits, trellis, tblen, 'term', 'hard', puncPat);
            end

        otherwise
            error('Unknown decisionMode: %s', decisionMode);
    end
end
