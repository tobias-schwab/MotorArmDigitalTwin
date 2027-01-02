function data = record_test(nano, cfg, command, options)
%RECORD_TEST  Run a bench test on the real rig and save it in data/real.
%
%  THIS POWERS THE MOTOR.
%
%     record_test(nano, cfg, "stall")
%     record_test(nano, cfg, "sweep 60 100 2", Bolted=0.0216)
%     record_test(nano, cfg, "sweep 90 100 2", Bolted=0.0325, Use="check")
%
%  Only tests that finish are saved. Repeating a stall, noload, step or warm
%  test marks the earlier one "old", because the fit expects one of each.

    arguments
        nano
        cfg
        command        (1,1) string
        options.Bolted (1,1) double = 0         % everything bolted at 100 mm [kg]
        options.Use    (1,1) string = "fit"     % "fit" or "check"
        options.Temp   (1,1) double = 25        % room temperature [C]
    end

    [data, info] = run_on_nano(nano, cfg, command);

    if info.result ~= "ok"
        fprintf('Not saved.\n')
        return
    end

    % "sweep 60 100 2" lifts twice. Only the last lift is kept: see last_lift.

    words = split(command);

    if words(1) == "sweep" && numel(words) == 4
        data = last_lift(data, double(words(4)));
    end

    folder   = fullfile(cfg.root, 'data', 'real');
    list     = fullfile(folder, 'manifest.csv');
    type     = extractBefore(command + " ", " ");
    manifest = read_manifest(list);


    %% Save the measurements

    file = compose("%02d_%s.csv", height(manifest) + 1, type);

    assert(~isfile(fullfile(folder, file)), '%s already exists.', file)
    writetable(data, fullfile(folder, file))


    %% List it for load_tests

    if type ~= "sweep"
        manifest.use(manifest.type == type) = "old";
    end

    manifest(end+1,:) = {file, type, options.Bolted, 0, options.Temp, options.Use};
    writetable(manifest, list)


    %% Keep the conditions, because they can't be measured later

    if ~isfield(info, 'home_count')
        info.home_count = NaN;
    end

    zero_volts = info.zero/cfg.sensor.readings/1023*cfg.bench.usb_volts;

    conditions = table(file, command, string(datetime('now')), cfg.bench.supply_volts, ...
        cfg.bench.usb_volts, zero_volts, info.home_count, info.late, 'VariableNames', ...
        {'file', 'command', 'recorded', 'supply_V', 'usb_V', 'sensor_zero_V', ...
         'home_count', 'late_steps'});

    notes = fullfile(folder, 'conditions.csv');

    if isfile(notes)
        writetable(conditions, notes, 'WriteMode', 'append')
    else
        writetable(conditions, notes)
    end

    fprintf('Saved %s: %d rows, peak current %.3f A\n', file, height(data), max(abs(data.i_A)))
end


function manifest = read_manifest(file)

    if isfile(file)
        manifest = readtable(file, 'TextType', 'string', 'Delimiter', ',');
        return
    end

    manifest = table('Size', [0 6], ...
        'VariableTypes', {'string', 'string', 'double', 'double', 'double', 'string'}, ...
        'VariableNames', {'file', 'type', 'm_fixed_kg', 'm_hook_kg', 'T_start_C', 'use'});
end
