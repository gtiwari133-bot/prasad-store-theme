function [k, hist, trace] = run_episode(ep, policy, hist, cfg, net)
%RUN_EPISODE  Run one policy over one episode and collect KPIs.
T = ep.T;
u = env_init(ep, net);
ps = policy.init();
k.resel = 0; k.pp = 0; k.oos = 0; k.meas = 0; k.score = 0;
trace.serving = zeros(T,1); trace.tput = zeros(T,1); trace.resel = false(T,1);
trace.serving(1) = u.serving; trace.tput(1) = ep.tput(1,u.serving);
obs.ep = ep;
for t = 1:T-1
    obs.t = t;  obs.u = u;  obs.hist = hist;
    [ps, target, meas] = policy.step(ps, obs);
    [u, o] = env_step(ep, t, u, target, cfg, net);
    if ep.conn(t+1) && ~o.oos
        hist = hist_update(hist, u.serving, o.score, cfg);
    end
    k.resel = k.resel + (o.switched || o.recovery);
    k.pp = k.pp + o.pp;  k.oos = k.oos + o.oos;
    k.meas = k.meas + meas;  k.score = k.score + o.score;
    trace.serving(t+1) = u.serving;  trace.tput(t+1) = o.tput;
    trace.resel(t+1) = o.switched || o.recovery;
end
end
