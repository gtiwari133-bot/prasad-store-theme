function [net, opt] = adam_step(net, opt, g)
%ADAM_STEP  One Adam update.
opt.t = opt.t + 1;
c = opt.lr * sqrt(1 - opt.b2^opt.t) / (1 - opt.b1^opt.t);
for l = 1:numel(net.W)
    opt.mW{l} = opt.b1*opt.mW{l} + (1-opt.b1)*g.W{l};
    opt.vW{l} = opt.b2*opt.vW{l} + (1-opt.b2)*g.W{l}.^2;
    net.W{l} = net.W{l} - c*opt.mW{l}./(sqrt(opt.vW{l}) + 1e-8);
    opt.mb{l} = opt.b1*opt.mb{l} + (1-opt.b1)*g.b{l};
    opt.vb{l} = opt.b2*opt.vb{l} + (1-opt.b2)*g.b{l}.^2;
    net.b{l} = net.b{l} - c*opt.mb{l}./(sqrt(opt.vb{l}) + 1e-8);
end
end
