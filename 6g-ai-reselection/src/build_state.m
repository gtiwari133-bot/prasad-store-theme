function [s, cand, valid] = build_state(ep, t, u, hist, cfg, net)
%BUILD_STATE  Observation of the AI agent.
% Slots: serving cell + two strongest neighbours on each frequency layer.
% Action 1 = stay, action k+1 = reselect to cand(k).
sv = u.serving;
cand = zeros(1,4);
for l = 1:2
    tl = reshape(ep.top(t,l,:), 1, 3);
    tl = tl(tl ~= sv);
    cand(2*l-1:2*l) = tl(1:2);
end
cells = [sv cand];
r = ep.rsrp(t,cells);  q = ep.sinr(t,cells);
suit = (r >= net.qrxlevmin(cells) + cfg.ai.sMargin) & (q >= cfg.ai.minSinr);
suit(1) = true;
valid = suit;
if u.tSince < cfg.minCampSteps, valid(2:end) = false; end
f = [(r + 100)/20; ...
     max(min(q/20, 1.5), -1); ...
     max(min(ep.slope(t,cells)/5, 1), -1); ...
     ep.fc(t,cells)/10; ...
     net.layer(cells) - 1; ...
     hist.val(cells); ...
     double(hist.n(cells) > 0); ...
     double(cells == u.prev); ...
     double(valid)];
f(:, ~suit) = 0;
s = [f(:)', ep.speed(t)/40, min(u.tSince, 40)/40];
end
