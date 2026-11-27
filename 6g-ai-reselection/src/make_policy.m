function policy = make_policy(name, cfg, net, qnet)
%MAKE_POLICY  Factory for reselection strategies.
switch name
    case '3gpp',      policy = policy_3gpp(cfg, net);
    case 'strongest', policy = policy_strongest(cfg, net);
    case 'genie',     policy = policy_genie(cfg, net);
    case 'ai',        policy = policy_ai(cfg, net, qnet);
    otherwise,        error('unknown policy %s', name);
end
end
