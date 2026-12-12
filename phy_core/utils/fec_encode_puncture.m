function codedBits = fec_encode_puncture(inputBits, codeRate, trellis)
%FEC_ENCODE_PUNCTURE Convolutional encoder (K=7, g0=133, g1=171) + puncturing.
%   codedBits = fec_encode_puncture(inputBits, codeRate, trellis)
%   Supports codeRate: 'uncoded', '1/2', '2/3', '3/4'.

    if nargin < 3 || isempty(trellis)
        trellis = poly2trellis(7, [133 171]);
    end

    bits = double(inputBits(:));
    rateNorm = lower(strtrim(char(codeRate)));

    switch rateNorm
        case 'uncoded'
            codedBits = bits;
        case '1/2'
            codedBits = convenc(bits, trellis);
        case '2/3'
            % Keep A0, B0, A1; omit B1
            puncPat = [1; 1; 1; 0];
            codedBits = convenc(bits, trellis, puncPat);
        case '3/4'
            % Keep A0, B0, A1, B2; omit B1, A2
            puncPat = [1; 1; 1; 0; 0; 1];
            codedBits = convenc(bits, trellis, puncPat);
        otherwise
            error('Unsupported code rate: %s', char(codeRate));
    end
end
