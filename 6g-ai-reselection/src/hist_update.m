function hist = hist_update(hist, c, score, cfg)
if hist.n(c) == 0
    hist.val(c) = score;
else
    hist.val(c) = hist.val(c) + cfg.ai.histAlpha*(score - hist.val(c));
end
hist.n(c) = hist.n(c) + 1;
end
