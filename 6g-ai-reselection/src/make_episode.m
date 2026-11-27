function ep = make_episode(net, type, seed, cfg)
%MAKE_EPISODE  Trajectory + everything the radio environment produces along it:
% true and measured RSRP, SS-SINR, hidden load-aware throughput, candidates.
[pos, speed] = gen_mobility(type, cfg, seed, net);
T = cfg.T; C = net.C;
ep.type = type; ep.seed = seed; ep.T = T; ep.pos = pos; ep.speed = speed;

dx = pos(:,1) - net.pos(:,1)';  dy = pos(:,2) - net.pos(:,2)';
d2 = max(sqrt(dx.^2 + dy.^2), 10);
d3 = sqrt(d2.^2 + (net.hBS - 1.5).^2);
rs = zeros(T,C);
for c = 1:C
    if net.type(c) == 1   % 3GPP TR 38.901 UMa NLOS
        pl = 13.54 + 39.08*log10(d3(:,c)) + 20*log10(net.fc(c));
    else                  % 3GPP TR 38.901 UMi street-canyon NLOS
        pl = 22.4 + 35.3*log10(d3(:,c)) + 21.3*log10(net.fc(c));
    end
    sh = interp2(net.gx, net.gx, net.shadow{c}, pos(:,1), pos(:,2), 'linear');
    rs(:,c) = net.txRE(c) - pl - net.extraLoss(c) + sh;
end
ep.rsrpTrue = rs;

tt = (1:T)'*cfg.dt;
load = net.load0 + cfg.loadSwing*sin(2*pi*tt/cfg.loadPeriod + net.phase);
load = min(max(load, 0.02), 0.95);
P = 10.^(rs/10);  N = 10.^(net.noiseRE/10);
sinrLoad = zeros(T,C);  sinrFull = zeros(T,C);
for l = 1:2
    idx = find(net.layer == l);
    PL = P(:,idx).*load(:,idx);
    sinrLoad(:,idx) = P(:,idx) ./ (sum(PL,2) - PL + N(idx));
    sinrFull(:,idx) = P(:,idx) ./ (sum(P(:,idx),2) - P(:,idx) + N(idx));
end
sinrLoadDb = 10*log10(sinrLoad);
ep.usable = (rs >= net.qrxlevmin) & (sinrLoadDb >= cfg.minSinrService);
se = min(log2(1 + sinrLoad), cfg.specEffMax);
ep.tput = net.bw .* (1 - load) .* cfg.overhead .* se .* ep.usable;   % Mbps
tmax = max(net.bw) * cfg.overhead * cfg.specEffMax;
ep.score = log2(1 + ep.tput/cfg.tputRef) / log2(1 + tmax/cfg.tputRef);

% what the UE sees: noisy, L3-filtered SS-RSRP and SS-SINR
a = cfg.l3alpha;
m = rs + cfg.measNoiseRsrp*randn(T,C);
ep.rsrp = filter(a, [1 -(1-a)], m, (1-a)*m(1,:));
m = 10*log10(sinrFull) + cfg.measNoiseSinr*randn(T,C);
ep.sinr = filter(a, [1 -(1-a)], m, (1-a)*m(1,:));
k = cfg.slopeLag;
ep.slope = zeros(T,C);
ep.slope(k+1:end,:) = (ep.rsrp(k+1:end,:) - ep.rsrp(1:end-k,:)) / (k*cfg.dt);
ep.fc = zeros(T,C);          % filled by add_forecast

ep.top = zeros(T,2,3);       % three strongest measured cells per layer
for l = 1:2
    idx = find(net.layer == l);
    [~, ix] = sort(ep.rsrp(:,idx), 2, 'descend');
    ep.top(:,l,:) = reshape(idx(ix(:,1:3)), T, 1, 3);
end
ep.conn = rand(T,1) < cfg.dt/cfg.connMeanInterval;   % connection set-up events
end
