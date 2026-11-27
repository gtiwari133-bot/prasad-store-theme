function cfg = default_config()
%DEFAULT_CONFIG  All simulation, baseline (TS 38.304) and AI parameters.
cfg.dt      = 0.5;      % simulation step = one idle measurement occasion [s]
cfg.T       = 1200;     % steps per episode (600 s)
cfg.area    = 800;      % half width of the square area [m]
cfg.isd     = 600;      % macro inter-site distance [m]
cfg.gridRes = 10;       % shadow-map resolution [m]
cfg.shadowDcorr = 50;   % shadowing decorrelation distance [m]
cfg.nSmall  = 6;        % small cells on the capacity layer

% ---- frequency layers: 1 = coverage (2.1 GHz), 2 = capacity (3.5 GHz) ----
cfg.layer(1).fcGHz = 2.1;  cfg.layer(1).bwMHz = 20;  cfg.layer(1).nRE = 1272;
cfg.layer(1).scsHz = 15e3; cfg.layer(1).txdBm = 46;  cfg.layer(1).extraLoss = 0;
cfg.layer(1).shadowStd = 6; cfg.layer(1).qrxlevmin = -120; cfg.layer(1).prio = 3;
cfg.layer(2).fcGHz = 3.5;  cfg.layer(2).bwMHz = 100; cfg.layer(2).nRE = 3276;
cfg.layer(2).scsHz = 30e3; cfg.layer(2).txdBm = 49;  cfg.layer(2).extraLoss = 6;
cfg.layer(2).shadowStd = 7; cfg.layer(2).qrxlevmin = -118; cfg.layer(2).prio = 5;
cfg.macroGain = 8;  cfg.smallGain = 5;  cfg.smallTxdBm = 30;
cfg.noiseFigure = 7;

% ---- UE measurement model ----
cfg.measNoiseRsrp = 1.5;   % dB, per-sample error before L3 filtering
cfg.measNoiseSinr = 1.0;   % dB
cfg.l3alpha = 0.5;         % L3 filter coefficient
cfg.slopeLag = 4;          % samples used for the RSRP slope feature

% ---- service model ----
cfg.minSinrService = -8;   % dB, below this paging cannot be decoded
cfg.specEffMax = 7.4;      % bit/s/Hz cap (256QAM)
cfg.overhead = 0.6;
cfg.tputRef = 5;           % Mbps, reference in the log utility
cfg.connMeanInterval = 20; % s, mean time between connection set-ups
cfg.loadSwing = 0.15;      % amplitude of slow load variation
cfg.loadPeriod = 600;      % s

% ---- protocol guards applied to every policy ----
cfg.minCampSteps = 2;      % >= 1 s on the serving cell before reselecting
cfg.ppSteps = 20;          % ping-pong window: back to previous cell within 10 s
cfg.oosRecoverySteps = 4;  % unusable for 2 s -> forced cell selection

% ---- 3GPP TS 38.304 baseline parameters ----
cfg.r.qHyst = 3;                 % dB
cfg.r.tReselSteps = 2;           % Treselection = 1 s
cfg.r.sIntraSearchP = 40;        % dB
cfg.r.sNonIntraSearchP = 14;     % dB
cfg.r.threshXHigh = 12;          % dB
cfg.r.threshServingLow = 6;      % dB
cfg.r.threshXLow = 8;            % dB
cfg.r.higherPrioSearchSteps = 120; % 60 s x Nlayers(=1)
cfg.r.tCRmaxSteps = 120;         % 60 s mobility-state window
cfg.r.nCRM = 5;  cfg.r.nCRH = 10;
cfg.r.sfMedHyst = -2; cfg.r.sfHighHyst = -4;
cfg.r.sfMedT = 0.75;  cfg.r.sfHighT = 0.5;

% ---- AI: RSRP forecaster ----
cfg.fc.W = 8;            % history window [samples]
cfg.fc.H = 10;           % prediction horizon [samples] = 5 s
cfg.fc.hidden = [32 32];
cfg.fc.epochs = 12;
cfg.fc.batch = 256;
cfg.fc.lr = 1e-3;
cfg.fc.maxSamples = 300000;

% ---- AI: DQN reselection agent ----
cfg.ai.sMargin = 3;      % candidate must exceed Qrxlevmin by this [dB]
cfg.ai.minSinr = -6;     % candidate must exceed this SS-SINR [dB]
cfg.ai.relaxRsrp = -100; % relaxed measurements above this predicted RSRP
cfg.ai.relaxSinr = 3;
cfg.ai.relaxEvery = 6;   % in relaxed mode measure every 6th occasion (3 s)
cfg.ai.histAlpha = 0.2;  % EMA factor of the experience memory
cfg.ai.histPrior = 0.3;
cfg.stateDim = 47;  cfg.nActions = 5;
cfg.dqn.hidden = [64 64];
cfg.dqn.steps = 300000;
cfg.dqn.gamma = 0.97;
cfg.dqn.lr = 5e-4;
cfg.dqn.batch = 64;
cfg.dqn.buffer = 100000;
cfg.dqn.warmup = 2000;
cfg.dqn.trainEvery = 2;
cfg.dqn.targetEvery = 1000;
cfg.dqn.epsEnd = 0.05;
cfg.dqn.epsDecayFrac = 0.6;
cfg.rew.resel = 1.0;  cfg.rew.pp = 3.0;  cfg.rew.oos = 1.0;

% ---- experiment size ----
cfg.types = {'pedestrian','vehicular','highway','commuter'};
cfg.nTrainPerType = 12;
cfg.nTestPerType = 8;
end
