function policy = policy_strongest(cfg, net) %#ok<INUSL>
%POLICY_STRONGEST  Naive reference: always camp on the strongest measured cell.
policy.name = 'Strongest RSRP';
policy.init = @() struct();
policy.step = @(ps, obs) step_strongest(ps, obs, net);
end

function [ps, target, meas] = step_strongest(ps, obs, net)
r = obs.ep.rsrp(obs.t,:);
r(r < net.qrxlevmin) = -Inf;
[m, target] = max(r);
if ~isfinite(m), target = obs.u.serving; end
meas = 3;
end
