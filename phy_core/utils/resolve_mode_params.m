function mode = resolve_mode_params(rateOrMod, codeRate, cfg)
%RESOLVE_MODE_PARAMS Resolves IEEE 802.11a mode parameters from rate (Mbps) or (modType, codeRate).
    if nargin < 3 || isempty(cfg)
        rateTable = { ...
             6, [1 1 0 1], 'BPSK',  '1/2', 1, 1,           24; ...
             9, [1 1 1 1], 'BPSK',  '3/4', 1, 1,           36; ...
            12, [0 1 0 1], 'QPSK',  '1/2', 2, 1/sqrt(2),   48; ...
            18, [0 1 1 1], 'QPSK',  '3/4', 2, 1/sqrt(2),   72; ...
            24, [1 0 0 1], '16QAM', '1/2', 4, 1/sqrt(10),  96; ...
            36, [1 0 1 1], '16QAM', '3/4', 4, 1/sqrt(10), 144; ...
            48, [0 0 0 1], '64QAM', '2/3', 6, 1/sqrt(42), 192; ...
            54, [0 0 1 1], '64QAM', '3/4', 6, 1/sqrt(42), 216  ...
        };
        N_data = 48;
    else
        rateTable = cfg.phy.rateTable;
        N_data = cfg.phy.N_data;
    end

    if isnumeric(rateOrMod)
        rates = cell2mat(rateTable(:, 1));
        idx = find(rates == rateOrMod, 1);
        if isempty(idx)
            error('Unsupported IEEE 802.11a rate: %g Mbps.', rateOrMod);
        end
        row = rateTable(idx, :);
        mode = struct( ...
            'rateMbps', row{1}, ...
            'modType',  row{3}, ...
            'codeRate', row{4}, ...
            'rateBits', row{2}, ...
            'N_BPSC',   row{5}, ...
            'K_mod',    row{6}, ...
            'N_CBPS',   N_data * row{5}, ...
            'N_DBPS',   row{7});
        return;
    end

    modNorm = upper(strrep(strtrim(char(rateOrMod)), '-', ''));
    rateNorm = lower(strtrim(char(codeRate)));

    switch modNorm
        case 'BPSK'
            N_BPSC = 1; K_mod = 1;
        case 'QPSK'
            N_BPSC = 2; K_mod = 1/sqrt(2);
        case '16QAM'
            N_BPSC = 4; K_mod = 1/sqrt(10);
        case '64QAM'
            N_BPSC = 6; K_mod = 1/sqrt(42);
        otherwise
            error('Unsupported modulation type: %s', char(rateOrMod));
    end

    switch rateNorm
        case 'uncoded'
            rNum = 1; rDen = 1;
        case '1/2'
            rNum = 1; rDen = 2;
        case '2/3'
            rNum = 2; rDen = 3;
        case '3/4'
            rNum = 3; rDen = 4;
        otherwise
            error('Unsupported code rate: %s', char(codeRate));
    end

    N_CBPS = N_data * N_BPSC;
    N_DBPS = N_CBPS * rNum / rDen;
    rateMbps = N_DBPS / 4;

    % Check if it matches a standard Signal-field R1-R4 entry
    rateBits = [1 1 0 1];
    for r = 1:size(rateTable, 1)
        if strcmpi(rateTable{r, 3}, modNorm) && strcmpi(rateTable{r, 4}, rateNorm)
            rateBits = rateTable{r, 2};
            rateMbps = rateTable{r, 1};
            break;
        end
    end

    mode = struct( ...
        'rateMbps', rateMbps, ...
        'modType',  modNorm, ...
        'codeRate', rateNorm, ...
        'rateBits', rateBits, ...
        'N_BPSC',   N_BPSC, ...
        'K_mod',    K_mod, ...
        'N_CBPS',   N_CBPS, ...
        'N_DBPS',   N_DBPS);
end
