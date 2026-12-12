function varargout = subcarrier_map_demap(in, action, usePilots, pilotPolarity)
%SUBCARRIER_MAP_DEMAP IEEE 802.11a 64-FFT subcarrier mapper and demapper.
%   grid64 = subcarrier_map_demap(data48xN, 'map', usePilots, pilotPolarity)
%   [data48xN, pilots4xN] = subcarrier_map_demap(grid64xN, 'demap', usePilots)
%
%   Implements M(k) mapping (PDF p. 6):
%     48 data subcarriers, 4 pilots at offsets {-21, -7, 7, 21},
%     12 nulls (DC at offset 0 and guard bands |offset| > 26).

    if nargin < 2 || isempty(action)
        action = 'map';
    end
    if nargin < 3 || isempty(usePilots)
        usePilots = true;
    end
    if nargin < 4 || isempty(pilotPolarity)
        pilotPolarity = 1;
    end

    N_FFT = 64;
    k = (0:47).';
    M_k = zeros(48, 1);
    M_k(k <= 4)            = k(k <= 4) - 26;
    M_k(k >= 5  & k <= 17) = k(k >= 5  & k <= 17) - 25;
    M_k(k >= 18 & k <= 23) = k(k >= 18 & k <= 23) - 24;
    M_k(k >= 24 & k <= 29) = k(k >= 24 & k <= 29) - 23;
    M_k(k >= 30 & k <= 42) = k(k >= 30 & k <= 42) - 22;
    M_k(k >= 43)           = k(k >= 43) - 21;

    dataIdx = mod(M_k, N_FFT) + 1;
    pilotOffsets = [-21; -7; 7; 21];
    pilotIdx = mod(pilotOffsets, N_FFT) + 1;
    basePilots = [1; 1; 1; -1];

    switch lower(action)
        case 'map'
            if isvector(in)
                numSym = length(in) / 48;
                if mod(length(in), 48) ~= 0
                    error('Input length (%d) must be a multiple of 48.', length(in));
                end
                dataMat = reshape(in, 48, numSym);
            else
                if size(in, 1) ~= 48
                    error('Input matrix must have 48 rows.');
                end
                dataMat = in;
                numSym = size(dataMat, 2);
            end

            grid = zeros(N_FFT, numSym);
            grid(dataIdx, :) = dataMat;

            if usePilots
                if isscalar(pilotPolarity)
                    pol = repmat(pilotPolarity, 1, numSym);
                else
                    pol = reshape(pilotPolarity, 1, numSym);
                end
                grid(pilotIdx, :) = basePilots * pol;
            end
            varargout{1} = grid;

        case 'demap'
            if size(in, 1) ~= N_FFT
                error('Input FFT grid must have 64 rows.');
            end
            varargout{1} = in(dataIdx, :);
            if nargout >= 2
                varargout{2} = in(pilotIdx, :);
            end

        case 'indices'
            idxInfo.dataIdx = dataIdx;
            idxInfo.pilotIdx = pilotIdx;
            idxInfo.pilotOffsets = pilotOffsets;
            idxInfo.basePilots = basePilots;
            idxInfo.M_k = M_k;
            idxInfo.activeIdx = mod([(-26:-1)'; (1:26)'], N_FFT) + 1;
            varargout{1} = idxInfo;

        otherwise
            error('Unknown action: %s. Use ''map'', ''demap'', or ''indices''.', action);
    end
end
