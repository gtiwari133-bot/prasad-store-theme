%RUN_ALL  End-to-end experiment: build network, generate mobility traces,
% train the RSRP forecaster and the DQN agent, evaluate against the 3GPP
% TS 38.304 baseline and save everything to results/.
% Runs in MATLAB (no toolboxes) and GNU Octave.  Set QUICK = true beforehand
% for a 1-minute smoke test.
more off;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'src'));
outDir = fullfile(here, 'results');
if ~exist(outDir, 'dir'), mkdir(outDir); end
if ~exist('QUICK', 'var'), QUICK = false; end

cfg = default_config();
if QUICK
    cfg.nTrainPerType = 3; cfg.nTestPerType = 2; cfg.dqn.steps = 12000; cfg.fc.epochs = 2;
end
nT = numel(cfg.types);

fprintf('1/6 building network and traces\n');
net = build_network(cfg, 1);
trainEps = {};  testEps = cell(1, nT);
for i = 1:nT
    for j = 1:cfg.nTrainPerType
        trainEps{end+1} = make_episode(net, cfg.types{i}, 1000*i + j, cfg); %#ok<SAGROW>
    end
    for j = 1:cfg.nTestPerType
        testEps{i}{j} = make_episode(net, cfg.types{i}, 500000 + 1000*i + j, cfg);
    end
end
% a second network the agent has never seen (new shadowing, loads, small cells)
net2 = build_network(cfg, 2);
newEps = {};
for j = 1:cfg.nTestPerType
    for i = 1:nT
        newEps{end+1} = make_episode(net2, cfg.types{i}, 900000 + 1000*i + j, cfg); %#ok<SAGROW>
    end
end

fprintf('2/6 training RSRP forecaster\n');
set_seed(11);
[fnet, fcLog] = train_forecaster(trainEps, cfg);
fcEval = zeros(nT, 3);       % RMSE [dB]: MLP, persistence, linear extrapolation
for i = 1:nT
    [X, y, lin] = forecast_dataset(testEps{i}, cfg);
    fcEval(i,:) = 10*[sqrt(mean((mlp_forward(fnet, X) - y).^2)), sqrt(mean(y.^2)), sqrt(mean((lin - y).^2))];
    fprintf('  %-10s  MLP %.2f  persistence %.2f  linear %.2f dB\n', cfg.types{i}, fcEval(i,:));
end
for i = 1:numel(trainEps), trainEps{i} = add_forecast(trainEps{i}, fnet, cfg); end
for i = 1:nT
    for j = 1:numel(testEps{i}), testEps{i}{j} = add_forecast(testEps{i}{j}, fnet, cfg); end
end
for i = 1:numel(newEps), newEps{i} = add_forecast(newEps{i}, fnet, cfg); end

fprintf('3/6 training DQN agent (%d steps)\n', cfg.dqn.steps);
set_seed(12);
[qnet, histTrained, dqnLog] = train_dqn(trainEps, cfg, net);

fprintf('4/6 evaluating policies on unseen trajectories\n');
names = {'3gpp', 'strongest', 'ai', 'genie'};
res = cell(numel(names), nT);
for pI = 1:numel(names)
    pol = make_policy(names{pI}, cfg, net, qnet);
    h = histTrained;
    for i = 1:nT
        [res{pI,i}, h] = evaluate_policy(pol, testEps{i}, h, cfg, net);
        fprintf('  %-20s %-10s resel/min %5.2f  pp/min %5.2f  oos %5.2f%%  score %.3f  tput %6.1f  p5 %5.1f  meas %.2f\n', ...
            pol.name, cfg.types{i}, res{pI,i}.mean([1 2 3 4 5 6 7]));
    end
end

fprintf('5/6 unseen network (cold experience memory) and baseline tuning sweep\n');
resNew = cell(1, numel(names));
for pI = 1:numel(names)
    pol = make_policy(names{pI}, cfg, net2, qnet);
    resNew{pI} = evaluate_policy(pol, newEps, hist_init(net2.C, cfg), cfg, net2);
    fprintf('  %-20s resel/min %5.2f  pp/min %5.2f  oos %5.2f%%  score %.3f  tput %6.1f  p5 %5.1f  meas %.2f\n', ...
        pol.name, resNew{pI}.mean);
end
allTest = [testEps{:}];
sweep = [];                  % [Qhyst, Tresel_s, resel/min, pp/min, oos, score, tput]
hystList = [1 2 3 4 6];  tList = [1 2 4 8];
if QUICK, hystList = 3; tList = [2 4]; end
for qh = hystList
    for ts = tList
        c2 = cfg;  c2.r.qHyst = qh;  c2.r.tReselSteps = ts;
        r = evaluate_policy(make_policy('3gpp', c2, net, []), allTest, histTrained, c2, net);
        sweep(end+1,:) = [qh, ts*cfg.dt, r.mean(1:5)]; %#ok<SAGROW>
    end
end

fprintf('6/6 saving\n');
save(fullfile(outDir, 'trained_models.mat'), '-v7', 'fnet', 'qnet', 'histTrained');
summary.types = cfg.types;  summary.policies = names;
summary.kpiNames = {'resel_per_min','pingpong_per_min','oos_percent','score','tput_mbps','tput_p5_mbps','meas_units_per_s'};
summary.kpi = zeros(numel(names), nT, 7);  summary.kpiStd = summary.kpi;
for pI = 1:numel(names)
    for i = 1:nT
        summary.kpi(pI,i,:) = res{pI,i}.mean;
        summary.kpiStd(pI,i,:) = std(res{pI,i}.kpi, 0, 1);
    end
    summary.newNet(pI,:) = resNew{pI}.mean;
end
summary.fcRmse = fcEval;  summary.sweep = sweep;
save(fullfile(outDir, 'results.mat'), '-v7', 'summary', 'res', 'resNew', 'fcLog', 'dqnLog', 'cfg', 'sweep');
fid = fopen(fullfile(outDir, 'summary.json'), 'w');  fprintf(fid, '%s', jsonencode(summary));  fclose(fid);
fprintf('done. Now run make_figures.\n');
