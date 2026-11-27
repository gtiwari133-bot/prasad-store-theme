function policy = policy_ai(cfg, net, qnet)
%POLICY_AI  Learned reselection: DQN agent + forecast-driven measurement relaxation.
policy.name = 'AI (DQN + forecast)';
policy.init = @() struct();
policy.step = @(ps, obs) step_ai(ps, obs, cfg, net, qnet);
end

function [ps, target, meas] = step_ai(ps, obs, cfg, net, qnet)
ep = obs.ep;  t = obs.t;  s = obs.u.serving;
target = s;
% measurement relaxation: serving cell predicted to stay good -> sparse search
pred = ep.rsrp(t,s) + min(0, ep.fc(t,s));
relaxed = pred > cfg.ai.relaxRsrp && ep.sinr(t,s) > cfg.ai.relaxSinr;
if relaxed && mod(t, cfg.ai.relaxEvery) ~= 0
    meas = 0;
    return;
end
meas = 3;
[st, cand, valid] = build_state(ep, t, obs.u, obs.hist, cfg, net);
q = mlp_forward(qnet, st);
q(~valid) = -Inf;
[~, a] = max(q);
if a > 1, target = cand(a-1); end
end
