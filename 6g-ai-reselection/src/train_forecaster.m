function [fnet, log] = train_forecaster(trainEps, cfg)
%TRAIN_FORECASTER  MLP that predicts the RSRP change 5 s ahead.
[X, y] = forecast_dataset(trainEps, cfg);
n = size(X,1);  p = randperm(n);
n = min(n, cfg.fc.maxSamples);  p = p(1:n);
X = X(p,:);  y = y(p);
nv = round(0.1*n);
Xv = X(1:nv,:);  yv = y(1:nv);  X = X(nv+1:end,:);  y = y(nv+1:end);
n = size(X,1);
fnet = mlp_init([size(X,2) cfg.fc.hidden 1]);
opt = adam_init(fnet, cfg.fc.lr);
B = cfg.fc.batch;  log.valRmse = zeros(1, cfg.fc.epochs);
for e = 1:cfg.fc.epochs
    p = randperm(n);
    for i = 1:B:n-B+1
        b = p(i:i+B-1);
        [out, cache] = mlp_forward(fnet, X(b,:));
        g = mlp_backward(fnet, cache, 2*(out - y(b))/B);
        [fnet, opt] = adam_step(fnet, opt, g);
    end
    log.valRmse(e) = 10*sqrt(mean((mlp_forward(fnet, Xv) - yv).^2));
    fprintf('  forecaster epoch %2d  val RMSE %.3f dB\n', e, log.valRmse(e));
end
end
