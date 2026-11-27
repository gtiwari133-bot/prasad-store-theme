function [X, y, lin] = forecast_dataset(eps, cfg)
%FORECAST_DATASET  Supervised pairs for the forecaster (self-supervised:
% the label is the UE's own measurement H samples later).
% lin = linear-extrapolation prediction for the same rows (reference).
W = cfg.fc.W;  H = cfg.fc.H;
X = [];  y = [];  lin = [];
for i = 1:numel(eps)
    ep = eps{i};  [T, C] = size(ep.rsrp);
    Xi = forecast_features(ep, cfg);
    tgt = nan(T, C);
    tgt(1:T-H,:) = ep.rsrp(1+H:T,:) - ep.rsrp(1:T-H,:);
    li = zeros(T, C);
    li(W:T,:) = (ep.rsrp(W:T,:) - ep.rsrp(1:T-W+1,:)) / (W-1) * H;
    keep = false(T, C);
    keep(W:T-H,:) = ep.rsrp(W:T-H,:) > -118;
    X = [X; Xi(keep(:),:)];  y = [y; tgt(keep(:))/10];  lin = [lin; li(keep(:))/10]; %#ok<AGROW>
end
end
