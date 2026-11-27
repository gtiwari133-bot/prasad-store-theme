function ep = add_forecast(ep, fnet, cfg)
%ADD_FORECAST  Predicted RSRP change over the next cfg.fc.H samples [dB].
y = mlp_forward(fnet, forecast_features(ep, cfg)) * 10;
ep.fc = reshape(max(min(y, 15), -15), size(ep.rsrp));
end
