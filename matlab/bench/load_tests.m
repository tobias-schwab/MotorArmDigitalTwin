function tests = load_tests(cfg, folder)
%LOAD_TESTS  Read every bench test listed in <folder>/manifest.csv.
%
%  Simulated and real tests use the same format. Each CSV needs the columns
%  t_s, V_cmd, i_A and enc_count (counts from the lower hard stop).

    manifest = readtable(fullfile(folder, 'manifest.csv'), ...
        'TextType', 'string', 'Delimiter', ',');

    for k = height(manifest):-1:1
        tests(k,1) = load_one(cfg, folder, manifest(k,:));
    end

    for test = tests'
        warn_if_clipped(cfg, test)
    end
end


function test = load_one(cfg, folder, info)

    data   = readtable(fullfile(folder, info.file));
    needed = {'t_s', 'V_cmd', 'i_A', 'enc_count'};

    assert(all(ismember(needed, data.Properties.VariableNames)), ...
        '%s must have the columns %s', info.file, strjoin(needed, ', '))

    test.file       = info.file;
    test.type       = info.type;
    test.use        = info.use;                 % "fit" or "check"
    test.bolted     = info.m_fixed_kg;
    test.hooked     = info.m_hook_kg;
    test.start_temp = info.T_start_C;

    test.time    = data.t_s;
    test.voltage = data.V_cmd;
    test.current = data.i_A;
    test.angle   = cfg.angle.stops(1) + data.enc_count*2*pi/cfg.encoder_counts;
    test.speed   = sliding_slope(test.time, test.angle, 9);

    % Finer than one count, and moved to when the Nano reads the current, which
    % is 0.65 ms before the encoder
    test.fine_angle = smoothdata(test.angle, 'sgolay', 15) - test.speed*0.65e-3;
end


function slope = sliding_slope(t, x, n)
% Slope of a straight line fitted to a sliding window of 2n+1 samples.

    offsets = (-n:n)';
    dt      = median(diff(t));

    padded = [x(1)*ones(n,1); x; x(end)*ones(n,1)];

    slope = conv(padded, flipud(offsets), 'valid')/(sum(offsets.^2)*dt);
    slope = slope(1:numel(x));
end


function warn_if_clipped(cfg, test)
% Warn when the current sensor hit its limit during a steady sweep.

    limit   = cfg.sensor.current_range(2);
    moving  = abs(test.speed) > 0.3 & abs(test.speed) < 3;
    clipped = mean(test.current(moving) > limit - 0.003);

    if test.type == "sweep" && clipped > 0.02
        warning('%s: current sensor at its %.2f A limit. Use less weight.', ...
            test.file, limit)
    end
end
