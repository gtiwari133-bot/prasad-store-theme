function g = mlp_backward(net, cache, dY)
%MLP_BACKWARD  Back-propagation. dY = dLoss/dOutput, [batch x outputs].
L = numel(net.W);  d = dY;
for l = L:-1:1
    g.W{l} = cache.a{l}' * d;
    g.b{l} = sum(d, 1);
    if l > 1
        d = (d * net.W{l}') .* (cache.a{l} > 0);
    end
end
end
