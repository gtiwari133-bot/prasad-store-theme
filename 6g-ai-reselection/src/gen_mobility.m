function [pos, speed] = gen_mobility(type, cfg, seed, net)
%GEN_MOBILITY  UE trajectory for one episode. pos [T x 2] in m, speed [T x 1] in m/s.
set_seed(seed);
T = cfg.T; dt = cfg.dt; A = cfg.area - 20;
pos = zeros(T,2); speed = zeros(T,1);
switch type
    case 'pedestrian'          % random way-point, 3.6 - 5.4 km/h
        p = (rand(1,2)*2-1)*A;  wp = p;  v = 1;
        for t = 1:T
            d = wp - p;  dist = norm(d);
            if dist < v*dt + 1e-9
                wp = min(max(p + (rand(1,2)*2-1)*300, -A), A);
                v = 1 + 0.5*rand;
                d = wp - p;  dist = max(norm(d), 1e-6);
            end
            p = p + d/dist*v*dt;
            pos(t,:) = p;  speed(t) = v;
        end
    case 'vehicular'           % Manhattan streets every 150 m, 30 - 60 km/h
        g = 150;  n = floor(A/g);
        p = g * round((rand(1,2)*2-1)*n);
        dirs = [1 0; 0 1; -1 0; 0 -1];
        d = dirs(randi(4),:);  rem = 0;  v = 8 + 9*rand;
        for t = 1:T
            move = v*dt;
            while move > 1e-9
                if rem <= 1e-9
                    left = [-d(2) d(1)];  right = [d(2) -d(1)];
                    opts = [d; left; right];  w = [0.6 0.2 0.2];
                    ok = all(abs(p + opts*g) <= n*g + 1e-6, 2)';
                    if any(ok)
                        w = w .* ok;  w = cumsum(w)/sum(w);
                        d = opts(find(rand <= w, 1), :);
                    else
                        d = -d;
                    end
                    rem = g;
                    if rand < 0.3, v = 8 + 9*rand; end
                end
                st = min(move, rem);
                p = p + d*st;  rem = rem - st;  move = move - st;
            end
            pos(t,:) = p;  speed(t) = v;
        end
    case 'highway'             % straight segments, 90 - 130 km/h
        p = (rand(1,2)*2-1)*A;  a = rand*2*pi;  d = [cos(a) sin(a)];
        v = 25 + 11*rand;
        for t = 1:T
            p = p + d*v*dt;
            for k = 1:2
                if abs(p(k)) > A
                    p(k) = sign(p(k))*(2*A - abs(p(k)));  d(k) = -d(k);
                end
            end
            pos(t,:) = p;  speed(t) = v;
        end
    case 'commuter'            % same route every day, 36 - 54 km/h
        R = [net.route; net.route(1,:)];
        seg = sqrt(sum(diff(R).^2, 2));  cum = [0; cumsum(seg)];  Ltot = cum(end);
        tt = (1:T)'*dt;
        v = 12.5 + 2.5*sin(2*pi*tt/90 + 2*pi*rand) + 0.3*randn(T,1);
        s = mod(rand*Ltot + cumsum(v*dt), Ltot);
        pos = [interp1(cum, R(:,1), s), interp1(cum, R(:,2), s)] + 3*randn(T,2);
        speed = v;
    otherwise
        error('unknown mobility type %s', type);
end
end
