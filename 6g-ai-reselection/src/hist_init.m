function hist = hist_init(C, cfg)
%HIST_INIT  UE experience memory: per-cell average quality seen at connection set-up.
hist.val = cfg.ai.histPrior * ones(1, C);
hist.n = zeros(1, C);
end
