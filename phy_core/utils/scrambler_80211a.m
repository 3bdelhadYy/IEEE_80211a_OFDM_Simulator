function outBits = scrambler_80211a(inBits, seed)
%SCRAMBLER_80211A IEEE 802.11a Section 17.3.5.4 data scrambler/descrambler.
%   Polynomial: S(x) = x^7 + x^4 + 1. Self-inverse XOR operation.
%   seed: 7-element binary vector (default [1 0 1 1 1 0 1]).

    if nargin < 2 || isempty(seed)
        seed = [1 0 1 1 1 0 1];
    end
    reg = double(seed(:).' ~= 0);
    if length(reg) ~= 7 || ~any(reg)
        error('Scrambler seed must be a non-zero 7-bit vector.');
    end

    bits = double(inBits(:));
    n = length(bits);
    prbs = zeros(n, 1);

    for idx = 1:n
        % Feedback bit: reg(7) XOR reg(4)
        fb = xor(reg(7), reg(4));
        prbs(idx) = fb;
        reg = [fb, reg(1:6)];
    end

    outBits = double(xor(bits ~= 0, prbs ~= 0));
end
