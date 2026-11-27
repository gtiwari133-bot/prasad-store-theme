function [qnet, hist, log] = train_dqn(trainEps, cfg, net)
%TRAIN_DQN  Double-DQN with experience replay, written from scratch.
D = cfg.stateDim;  nA = cfg.nActions;  p = cfg.dqn;
qnet = mlp_init([D p.hidden nA]);  qtar = qnet;
opt = adam_init(qnet, p.lr);
N = p.buffer;
bS = zeros(N,D); bS2 = zeros(N,D); bA = zeros(N,1); bR = zeros(N,1); bV = false(N,nA);
n = 0;  ptr = 0;  step = 0;
hist = hist_init(net.C, cfg);
log.epReward = [];  log.epResel = [];  log.epScore = [];  log.step = [];
tic;
while step < p.steps
    ep = trainEps{randi(numel(trainEps))};
    u = env_init(ep, net);
    [s, cand, valid] = build_state(ep, 1, u, hist, cfg, net);
    R = 0;  nRes = 0;  sc = 0;
    for t = 1:ep.T-1
        step = step + 1;
        epsg = max(p.epsEnd, 1 - (1-p.epsEnd)*step/(p.epsDecayFrac*p.steps));
        if rand < epsg
            va = find(valid);
            if rand < 0.5, a = 1; else, a = va(randi(numel(va))); end
        else
            q = mlp_forward(qnet, s);  q(~valid) = -Inf;
            [~, a] = max(q);
        end
        target = u.serving;
        if a > 1, target = cand(a-1); end
        [u, o] = env_step(ep, t, u, target, cfg, net);
        if ep.conn(t+1) && ~o.oos
            hist = hist_update(hist, u.serving, o.score, cfg);
        end
        [s2, cand, valid2] = build_state(ep, t+1, u, hist, cfg, net);
        ptr = mod(ptr, N) + 1;  n = min(n+1, N);
        bS(ptr,:) = s; bS2(ptr,:) = s2; bA(ptr) = a; bR(ptr) = o.reward; bV(ptr,:) = valid2;
        s = s2;  valid = valid2;
        R = R + o.reward;  nRes = nRes + (o.switched || o.recovery);  sc = sc + o.score;

        if n >= p.warmup && mod(step, p.trainEvery) == 0
            b = randi(n, p.batch, 1);
            qn = mlp_forward(qnet, bS2(b,:));  qn(~bV(b,:)) = -Inf;
            [~, an] = max(qn, [], 2);
            qt = mlp_forward(qtar, bS2(b,:));
            rows = (1:p.batch)';
            y = bR(b) + p.gamma * qt(sub2ind(size(qt), rows, an));
            [qo, cache] = mlp_forward(qnet, bS(b,:));
            ia = sub2ind(size(qo), rows, bA(b));
            dY = zeros(size(qo));
            dY(ia) = max(min(qo(ia) - y, 1), -1) / p.batch;     % Huber gradient
            g = mlp_backward(qnet, cache, dY);
            [qnet, opt] = adam_step(qnet, opt, g);
        end
        if mod(step, p.targetEvery) == 0, qtar = qnet; end
        if step >= p.steps, break; end
    end
    log.epReward(end+1) = R/t;  log.epResel(end+1) = nRes/(t*cfg.dt/60);
    log.epScore(end+1) = sc/t;  log.step(end+1) = step;
    if mod(numel(log.step), 10) == 0
        fprintf('  dqn step %6d  eps %.2f  reward/step %.3f  resel/min %.1f  (%.0f s)\n', ...
            step, epsg, mean(log.epReward(end-9:end)), mean(log.epResel(end-9:end)), toc);
    end
end
end
