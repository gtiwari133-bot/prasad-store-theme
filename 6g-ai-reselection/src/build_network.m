function net = build_network(cfg, seed)
%BUILD_NETWORK  Two-layer network: 7 macro sites (2.1 GHz + 3.5 GHz co-sited)
% plus small cells on 3.5 GHz, with spatially correlated shadowing maps.
set_seed(seed);
ang = (0:5)' * pi/3;
sites = [0 0; cfg.isd*cos(ang) cfg.isd*sin(ang)];
nS = size(sites,1);

% small cells: away from macro sites (cell-edge hot spots)
small = zeros(cfg.nSmall,2); k = 0;
while k < cfg.nSmall
    p = (rand(1,2)*2-1) * (cfg.area-150);
    dS = sqrt(sum((sites - p).^2, 2));
    ok = min(dS) > 220;
    if k > 0
        ok = ok && min(sqrt(sum((small(1:k,:) - p).^2, 2))) > 200;
    end
    if ok, k = k+1; small(k,:) = p; end
end

C = 2*nS + cfg.nSmall;
net.C = C;
net.pos   = [sites; sites; small];
net.layer = [ones(1,nS), 2*ones(1,nS), 2*ones(1,cfg.nSmall)];
net.type  = [ones(1,2*nS), 2*ones(1,cfg.nSmall)];      % 1 macro, 2 small
net.site  = [1:nS, 1:nS, nS+(1:cfg.nSmall)];
net.hBS   = [25*ones(1,2*nS), 10*ones(1,cfg.nSmall)];
for c = 1:C
    L = cfg.layer(net.layer(c));
    if net.type(c) == 1
        net.txRE(c) = L.txdBm - 10*log10(L.nRE) + cfg.macroGain;
        net.extraLoss(c) = L.extraLoss;
    else
        net.txRE(c) = cfg.smallTxdBm - 10*log10(L.nRE) + cfg.smallGain;
        net.extraLoss(c) = 0;
    end
    net.fc(c) = L.fcGHz;  net.bw(c) = L.bwMHz;
    net.qrxlevmin(c) = L.qrxlevmin;  net.prio(c) = L.prio;
    net.noiseRE(c) = -174 + 10*log10(L.scsHz) + cfg.noiseFigure;
end
% cell load (hidden from the UE): slow sinusoid around a per-cell mean
net.load0 = [0.2+0.6*rand(1,nS), 0.1+0.8*rand(1,nS), 0.05+0.25*rand(1,cfg.nSmall)];
net.phase = 2*pi*rand(1,C);

% correlated shadowing: site-common part + cell-specific part
gx = -cfg.area-100 : cfg.gridRes : cfg.area+100;
net.gx = gx;
nSite = nS + cfg.nSmall;
siteMap = cell(1,nSite);
for s = 1:nSite, siteMap{s} = shadow_map(numel(gx), cfg); end
net.shadow = cell(1,C);
for c = 1:C
    own = shadow_map(numel(gx), cfg);
    net.shadow{c} = cfg.layer(net.layer(c)).shadowStd * ...
        (sqrt(0.5)*siteMap{net.site(c)} + sqrt(0.5)*own);
end

% fixed commuter route: closed loop through 6 way-points
a = sort(rand(6,1)*2*pi);  rad = 250 + 400*rand(6,1);
net.route = [rad.*cos(a), rad.*sin(a)];
end

function m = shadow_map(n, cfg)
% unit-variance Gaussian field with ~cfg.shadowDcorr decorrelation distance
k = ceil(3*cfg.shadowDcorr/cfg.gridRes);
[xx, yy] = meshgrid(-k:k, -k:k);
h = exp(-sqrt(xx.^2 + yy.^2) * cfg.gridRes / (cfg.shadowDcorr/2));
m = conv2(randn(n+2*k, n+2*k), h, 'valid');
m = m / std(m(:));
end
