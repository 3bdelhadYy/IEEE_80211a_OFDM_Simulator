function chOut = apply_wireless_channel(txSignal, cfg)
%APPLY_WIRELESS_CHANNEL Passes OFDM waveform through FIR multipath channel and noise/impairments.
%   chOut = apply_wireless_channel(txSignal, cfg)

    if nargin < 2 || isempty(cfg)
        cfg = get_default_config();
    end

    h = cfg.channel.h(:);
    x = double(txSignal(:));

    noiseType     = getChanOpt(cfg.channel, 'noiseType', 'awgn');
    snrMetric     = getChanOpt(cfg.channel, 'snrMetric', 'SNR');
    impProb       = getChanOpt(cfg.channel, 'impProb', 0.01);
    impRatioDb    = getChanOpt(cfg.channel, 'impRatioDb', 15);
    phaseNoiseDeg = getChanOpt(cfg.channel, 'phaseNoiseDeg', 2.0);
    cfoHz         = getChanOpt(cfg.channel, 'cfoHz', 1000);
    jammerSirDb   = getChanOpt(cfg.channel, 'jammerSirDb', 10);

    % Time-invariant multipath FIR filter
    rxFaded = filter(h, 1, x);

    % SNR or Eb/N0 conversion
    snrDb = cfg.channel.snrDb;
    addNoise = cfg.channel.addNoise && ~isinf(snrDb);
    if addNoise && strcmpi(snrMetric, 'EbN0')
        isCoded = (~isfield(cfg, 'tx') || cfg.tx.fec) && ~strcmpi(cfg.mode.codeRate, 'uncoded');
        if isCoded
            codeRateVal = cfg.mode.N_DBPS / cfg.mode.N_CBPS;
        else
            codeRateVal = 1.0;
        end
        snrDbEff = snrDb + 10 * log10((cfg.phy.N_data * cfg.mode.N_BPSC * codeRateVal) / cfg.phy.N_FFT);
    else
        snrDbEff = snrDb;
    end

    if addNoise
        if isfield(cfg, 'seed') && ~isempty(cfg.seed)
            rngState = rng;
            cleanupObj = onCleanup(@() rng(rngState));
            rng(cfg.seed);
        end
        sigPower = mean(abs(rxFaded).^2);
        noiseVarTime = sigPower / (10^(snrDbEff / 10));
        awgn = sqrt(noiseVarTime / 2) * (randn(size(rxFaded)) + 1j * randn(size(rxFaded)));

        switch lower(strtrim(char(noiseType)))
            case 'awgn'
                rxSignal = rxFaded + awgn;

            case 'impulsive'
                impMask = rand(size(rxFaded)) < impProb;
                impVar = noiseVarTime * (10^(impRatioDb / 10));
                impNoise = impMask .* sqrt(impVar / 2) .* (randn(size(rxFaded)) + 1j * randn(size(rxFaded)));
                rxSignal = rxFaded + awgn + impNoise;

            case 'phase_noise'
                phi = deg2rad(phaseNoiseDeg) * randn(size(rxFaded));
                rxSignal = rxFaded .* exp(1j * phi) + awgn;

            case 'cfo'
                nIdx = (0:length(rxFaded) - 1).';
                rxSignal = rxFaded .* exp(1j * 2 * pi * cfoHz * nIdx / cfg.phy.Fs) + awgn;

            case 'jammer'
                nIdx = (0:length(rxFaded) - 1).';
                jamFreq = 5 * (cfg.phy.Fs / cfg.phy.N_FFT);
                jamPower = sigPower / (10^(jammerSirDb / 10));
                jamTone = sqrt(jamPower) * exp(1j * (2 * pi * jamFreq * nIdx / cfg.phy.Fs + 2 * pi * rand()));
                rxSignal = rxFaded + jamTone + awgn;

            otherwise
                error('Unsupported noiseType: %s', char(noiseType));
        end
        noiseVarFreq = cfg.phy.N_FFT * noiseVarTime;
    else
        rxSignal = rxFaded;
        noiseVarTime = 0;
        noiseVarFreq = 0;
    end

    H_true = fft(h, cfg.phy.N_FFT);
    H_true = H_true(:);

    maxTapDelay = length(h) - 1;
    delaySpreadUs = (maxTapDelay / cfg.phy.Fs) * 1e6;
    cpGuardOk = maxTapDelay <= cfg.phy.N_cp;

    chOut = struct( ...
        'rxSignal',      rxSignal, ...
        'H_true',        H_true, ...
        'h',             h, ...
        'snrDb',         snrDb, ...
        'snrDbEff',      snrDbEff, ...
        'snrMetric',     snrMetric, ...
        'noiseType',     noiseType, ...
        'noiseVarTime',  noiseVarTime, ...
        'noiseVarFreq',  noiseVarFreq, ...
        'delaySpreadUs', delaySpreadUs, ...
        'cpGuardOk',     cpGuardOk);
end

function val = getChanOpt(chStruct, fieldName, defaultVal)
    if isfield(chStruct, fieldName) && ~isempty(chStruct.(fieldName))
        val = chStruct.(fieldName);
    else
        val = defaultVal;
    end
end
