function [y, cache] = mlp_forward(net, X)
%MLP_FORWARD  X is [batch x inputs]. Linear output layer.
L = numel(net.W);
a = X;  cache.a = cell(1, L+1);  cache.a{1} = X;
for l = 1:L
    a = a*net.W{l} + net.b{l};
    if l < L, a = max(a, 0); end
    cache.a{l+1} = a;
end
y = a;
end
