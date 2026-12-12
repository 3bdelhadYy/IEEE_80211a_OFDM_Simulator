function out = interleaver_80211a(in, N_CBPS, N_BPSC, action)
%INTERLEAVER_80211A IEEE 802.11a Section 17.3.5.6 two-stage block interleaver.
%   out = interleaver_80211a(in, N_CBPS, N_BPSC, 'interleave')
%   out = interleaver_80211a(in, N_CBPS, N_BPSC, 'deinterleave')

    if nargin < 4 || isempty(action)
        action = 'interleave';
    end

    vec = double(in(:));
    if mod(length(vec), N_CBPS) ~= 0
        error('Input length (%d) must be a multiple of N_CBPS (%d).', length(vec), N_CBPS);
    end

    s = max(N_BPSC / 2, 1);
    k = (0:N_CBPS - 1).';
    i = (N_CBPS / 16) * mod(k, 16) + floor(k / 16);
    j = s * floor(i / s) + mod(i + N_CBPS - floor(16 * i / N_CBPS), s);
    perm = j + 1;

    inMat = reshape(vec, N_CBPS, []);
    switch lower(action)
        case 'interleave'
            outMat = zeros(size(inMat));
            outMat(perm, :) = inMat;
        case 'deinterleave'
            outMat = inMat(perm, :);
        otherwise
            error('Unknown action: %s. Use ''interleave'' or ''deinterleave''.', action);
    end
    out = outMat(:);
end
