function net = mlp_init(sizes)
%MLP_INIT  Fully connected ReLU network, He initialisation.
for l = 1:numel(sizes)-1
    net.W{l} = randn(sizes(l), sizes(l+1)) * sqrt(2/sizes(l));
    net.b{l} = zeros(1, sizes(l+1));
end
end
