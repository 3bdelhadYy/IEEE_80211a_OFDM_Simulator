function out = qam_mapper_demapper(in, modType, action)
%QAM_MAPPER_DEMAPPER Gray-coded IEEE 802.11a mapper and hard/soft demapper.
%   syms = qam_mapper_demapper(bits, modType, 'map')
%   bits = qam_mapper_demapper(syms, modType, 'demap_hard')
%   llr  = qam_mapper_demapper(syms, modType, 'demap_soft')
%
%   Soft LLR convention: positive for bit 0, negative for bit 1 (MATLAB vitdec 'unquant').

    if nargin < 3 || isempty(action)
        action = 'map';
    end

    [N_BPSC, K_mod, pamLevels] = getModTable(modType);

    switch lower(action)
        case 'map'
            bits = double(in(:));
            if mod(length(bits), N_BPSC) ~= 0
                error('Input bit length (%d) must be a multiple of %d for %s.', ...
                    length(bits), N_BPSC, modType);
            end
            bitMat = reshape(bits, N_BPSC, []).';
            if strcmpi(strrep(modType, '-', ''), 'BPSK')
                I = pamLevels(bitMat(:, 1) + 1).';
                Q = zeros(size(I));
            else
                halfBits = N_BPSC / 2;
                weights = 2.^(halfBits - 1 : -1 : 0).';
                idxI = bitMat(:, 1:halfBits) * weights + 1;
                idxQ = bitMat(:, halfBits + 1:end) * weights + 1;
                I = pamLevels(idxI).';
                Q = pamLevels(idxQ).';
            end
            out = K_mod * (I + 1j * Q);

        case {'demap_soft', 'demap_hard'}
            syms = double(in(:));
            unscaled = syms / K_mod;
            numSyms = length(unscaled);

            if strcmpi(strrep(modType, '-', ''), 'BPSK')
                % 0 -> -1, 1 -> +1 => d1 - d0 = (I - 1)^2 - (I + 1)^2 = -4*I
                llr = (K_mod^2) * ((real(unscaled) - 1).^2 - (real(unscaled) + 1).^2);
            else
                halfBits = N_BPSC / 2;
                I_rx = real(unscaled);
                Q_rx = imag(unscaled);
                vals = 0:(2^halfBits - 1);

                llrI = zeros(numSyms, halfBits);
                llrQ = zeros(numSyms, halfBits);
                scale = K_mod^2;

                for b = 1:halfBits
                    bitPos = halfBits - b + 1;
                    isOne = logical(bitget(vals, bitPos));
                    d0_I = min((I_rx - pamLevels(~isOne)).^2, [], 2);
                    d1_I = min((I_rx - pamLevels(isOne)).^2, [], 2);
                    d0_Q = min((Q_rx - pamLevels(~isOne)).^2, [], 2);
                    d1_Q = min((Q_rx - pamLevels(isOne)).^2, [], 2);

                    llrI(:, b) = scale * (d1_I - d0_I);
                    llrQ(:, b) = scale * (d1_Q - d0_Q);
                end
                llr = reshape([llrI, llrQ].', numSyms * N_BPSC, 1);
            end

            if strcmpi(action, 'demap_hard')
                out = double(llr < 0);
            else
                out = llr;
            end

        otherwise
            error('Unknown action: %s. Use ''map'', ''demap_hard'', or ''demap_soft''.', action);
    end
end

function [N_BPSC, K_mod, pamLevels] = getModTable(modType)
    modNorm = upper(strrep(strtrim(char(modType)), '-', ''));
    switch modNorm
        case 'BPSK'
            N_BPSC = 1;
            K_mod  = 1;
            pamLevels = [-1, 1];
        case 'QPSK'
            N_BPSC = 2;
            K_mod  = 1 / sqrt(2);
            pamLevels = [-1, 1];
        case '16QAM'
            N_BPSC = 4;
            K_mod  = 1 / sqrt(10);
            % Figure 3 Gray mapping: 00->-3, 01->-1, 10->+3, 11->+1
            pamLevels = [-3, -1, 3, 1];
        case '64QAM'
            N_BPSC = 6;
            K_mod  = 1 / sqrt(42);
            % IEEE 802.11a Table 17-8 Gray mapping:
            % 000->-7, 001->-5, 010->-1, 011->-3, 100->+7, 101->+5, 110->+1, 111->+3
            pamLevels = [-7, -5, -1, -3, 7, 5, 1, 3];
        otherwise
            error('Unsupported modulation type: %s', char(modType));
    end
end
