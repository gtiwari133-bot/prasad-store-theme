function set_seed(seed)
%SET_SEED  Seed the random generators (works in MATLAB and GNU Octave).
try
    rng(seed);
catch
    rand('seed', seed); randn('seed', seed); %#ok<RAND>
end
end
