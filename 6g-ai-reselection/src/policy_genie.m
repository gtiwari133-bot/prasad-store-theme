function policy = policy_genie(cfg, net) %#ok<INUSD>
%POLICY_GENIE  Upper bound: knows the true (load-aware) quality of every cell
% and jumps to the best one at every step. Not realisable in a UE.
policy.name = 'Genie (upper bound)';
policy.init = @() struct();
policy.step = @(ps, obs) step_genie(ps, obs);
end

function [ps, target, meas] = step_genie(ps, obs)
[~, target] = max(obs.ep.score(min(obs.t+1, obs.ep.T),:));
meas = 3;
end
