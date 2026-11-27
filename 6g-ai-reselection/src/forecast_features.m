function X = forecast_features(ep, cfg)
%FORECAST_FEATURES  One row per (time, cell): RSRP history relative to now,
% UE speed and current level. Rows are ordered column-major over [T x C].
[T, C] = size(ep.rsrp);  W = cfg.fc.W;
X = zeros(T*C, W+1);
for k = 1:W-1
    idx = max((1:T)' - k, 1);
    d = ep.rsrp(idx,:) - ep.rsrp;
    X(:,k) = d(:)/10;
end
sp = repmat(ep.speed/40, 1, C);
X(:,W) = sp(:);
X(:,W+1) = (ep.rsrp(:) + 100)/20;
end
