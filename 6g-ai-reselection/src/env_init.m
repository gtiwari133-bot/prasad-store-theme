function u = env_init(ep, net)
%ENV_INIT  Initial cell selection: strongest measured suitable cell.
r = ep.rsrp(1,:);  r(r < net.qrxlevmin) = -Inf;
[~, c] = max(r);
u.serving = c;  u.prev = 0;  u.tSince = 40;  u.oosCnt = 0;
end
