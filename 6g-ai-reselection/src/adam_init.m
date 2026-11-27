function opt = adam_init(net, lr)
opt.lr = lr; opt.b1 = 0.9; opt.b2 = 0.999; opt.t = 0;
for l = 1:numel(net.W)
    opt.mW{l} = zeros(size(net.W{l})); opt.vW{l} = opt.mW{l};
    opt.mb{l} = zeros(size(net.b{l})); opt.vb{l} = opt.mb{l};
end
end
