function policy = policy_3gpp(cfg, net)
%POLICY_3GPP  Rule-based idle-mode reselection of 3GPP TS 38.304 (Strategy).
% Implements: measurement rules (SIntraSearchP / SnonIntraSearchP, periodic
% higher-priority search), priority-based inter-frequency reselection
% (ThreshX,High / ThreshServing,Low / ThreshX,Low), intra-frequency R-criterion
% ranking with Qhyst, Treselection, and speed-dependent scaling (mobility states).
policy.name = '3GPP TS 38.304';
policy.init = @() struct('cnt', zeros(1,net.C), 'reselTimes', [], 'interActive', false);
policy.step = @(ps, obs) step_3gpp(ps, obs, cfg, net);
end

function [ps, target, meas] = step_3gpp(ps, obs, cfg, net)
ep = obs.ep;  t = obs.t;  s = obs.u.serving;  p = cfg.r;
rs = ep.rsrp(t,:);
srx = rs - net.qrxlevmin;  srxS = srx(s);
ls = net.layer(s);

% mobility state (number of reselections during TCRmax)
ps.reselTimes = ps.reselTimes(ps.reselTimes > t - p.tCRmaxSteps);
nCR = numel(ps.reselTimes);
qh = p.qHyst;  tr = p.tReselSteps;
if nCR > p.nCRH
    qh = qh + p.sfHighHyst;  tr = max(1, round(tr*p.sfHighT));
elseif nCR > p.nCRM
    qh = qh + p.sfMedHyst;   tr = max(1, round(tr*p.sfMedT));
end

% measurement rules
intra = (net.layer == ls);  intra(s) = false;
inter = (net.layer ~= ls);
higher = cfg.layer(3-ls).prio > cfg.layer(ls).prio;
measIntra = srxS <= p.sIntraSearchP;
if higher
    measInter = (srxS <= p.sNonIntraSearchP) || ps.interActive || ...
                mod(t, p.higherPrioSearchSteps) == 0;
else
    measInter = srxS <= p.sNonIntraSearchP;
end
meas = measIntra*1 + measInter*2;

% reselection criteria
cond = false(1, net.C);
if measIntra
    cond(intra) = (rs(intra) > rs(s) + qh) & (srx(intra) > 0);
end
if measInter
    if higher
        cond(inter) = srx(inter) > p.threshXHigh;
    else
        cond(inter) = (srxS < p.threshServingLow) & (srx(inter) > p.threshXLow);
    end
end
ps.interActive = higher && any(cond(inter));
ps.cnt = (ps.cnt + 1) .* cond;

target = s;
ready = ps.cnt >= tr;
if any(ready) && obs.u.tSince >= cfg.minCampSteps
    rank = rs;  rank(~ready) = -Inf;
    if higher && any(ready & inter), rank(~inter) = -Inf; end   % priority first
    [~, target] = max(rank);
    ps.cnt(:) = 0;  ps.interActive = false;
    ps.reselTimes(end+1) = t;
end
end
