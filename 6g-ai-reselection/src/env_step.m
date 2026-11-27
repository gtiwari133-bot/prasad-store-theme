function [u, o] = env_step(ep, t, u, target, cfg, net)
%ENV_STEP  Apply a reselection decision taken at time t, move to t+1.
% o: switched, pp (ping-pong), oos, recovery, score, tput, reward.
o.switched = false;  o.pp = false;  o.recovery = false;
if target ~= u.serving && u.tSince >= cfg.minCampSteps
    o.switched = true;
    o.pp = (target == u.prev) && (u.tSince <= cfg.ppSteps);
    u.prev = u.serving;  u.serving = target;  u.tSince = 0;
else
    u.tSince = u.tSince + 1;
end
t2 = t + 1;
o.oos = ~ep.usable(t2, u.serving);
o.score = ep.score(t2, u.serving);
o.tput = ep.tput(t2, u.serving);
if o.oos
    u.oosCnt = u.oosCnt + 1;
    if u.oosCnt >= cfg.oosRecoverySteps      % forced cell selection
        r = ep.rsrp(t2,:);
        r(r < net.qrxlevmin + cfg.ai.sMargin | ep.sinr(t2,:) < cfg.ai.minSinr) = -Inf;
        [m, c] = max(r);
        if isfinite(m) && c ~= u.serving
            u.prev = u.serving;  u.serving = c;  u.tSince = 0;
            o.recovery = true;
        end
        u.oosCnt = 0;
    end
else
    u.oosCnt = 0;
end
o.reward = o.score - cfg.rew.resel*(o.switched || o.recovery) ...
           - cfg.rew.pp*o.pp - cfg.rew.oos*o.oos;
end
