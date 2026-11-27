function [R, hist] = evaluate_policy(policy, eps, hist, cfg, net)
%EVALUATE_POLICY  KPIs of one policy over a set of episodes.
% R.kpi columns: reselections/min, ping-pongs/min, out-of-service %,
% mean quality score, mean throughput at set-up [Mbps], 5th-percentile
% throughput [Mbps], measurement effort [units/s].
n = numel(eps);
R.kpi = zeros(n, 7);  R.tput = [];  R.traces = cell(1,n);
for i = 1:n
    [k, hist, tr] = run_episode(eps{i}, policy, hist, cfg, net);
    mins = (eps{i}.T-1)*cfg.dt/60;  steps = eps{i}.T-1;
    st = sort(tr.tput);
    R.kpi(i,:) = [k.resel/mins, k.pp/mins, 100*k.oos/steps, k.score/steps, ...
                  mean(tr.tput), st(max(1, round(0.05*numel(st)))), k.meas/(steps*cfg.dt)];
    R.tput = [R.tput; tr.tput(1:4:end)]; %#ok<AGROW>
    R.traces{i} = tr;
end
R.mean = mean(R.kpi, 1);
R.name = policy.name;
end
