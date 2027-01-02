function results = repeat_sweeps(nano, cfg, name, speeds, repeats, bolted)
%REPEAT_SWEEPS  Run the same sweeps many times to see what repeats.
%
%  THIS POWERS THE MOTOR.
%
%     repeat_sweeps(nano, cfg, "as_built", [30 60 90], 5, 0.0216)
%
%  Speeds are in deg/s and take turns, so warming up affects them all equally.
%  Files go in data/real/repeats/<name>, away from the tests used in the fit.

    folder = fullfile(cfg.root, 'data', 'real', 'repeats', name);

    assert(~isfolder(folder), '%s has already been recorded. Pick another name.', name)
    mkdir(folder)

    results = table();

    for n = 1:repeats
        for speed = speeds

            [data, info] = run_on_nano(nano, cfg, "sweep " + speed + " 100");

            if info.result ~= "ok"
                fprintf('Stopped early: %s\n', info.result)
                return
            end

            file = compose("%02d_%ddegs.csv", height(results) + 1, speed);
            writetable(data, fullfile(folder, file))

            found = find_catch(cfg, data, speed);
            row   = [table(file, speed, bolted, info.home_count) struct2table(found)];
            row.Properties.VariableNames(1:4) = {'file', 'speed', 'm_fixed_kg', 'home_count'};

            results = [results; row]; %#ok<AGROW>
            writetable(results, fullfile(folder, 'summary.csv'))

            pause(0.5)
        end
    end
end
