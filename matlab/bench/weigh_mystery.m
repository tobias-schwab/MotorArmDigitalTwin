function grams = weigh_mystery(nano, cfg, motor, number)
%WEIGH_MYSTERY  Pick an unknown weight up three times and say what it weighs.
%
%  THIS POWERS THE MOTOR. The answer goes straight into a file with the time,
%  so it can't be changed once the real weight is known.

    folder = fullfile(cfg.root, 'data', 'real', 'swings', 'blind_test', compose("weight_%d", number));
    grams  = zeros(1, 3);

    for k = 1:3
        [data, info] = record_swing(nano, cfg, "selfcorrect", folder);
        assert(info.result == "ok", 'The swing stopped: %s', info.result)

        grams(k) = weigh_pickup(cfg, motor, data);
        pause(0.5)
    end

    row = table(number, mean(grams), grams(1), grams(2), grams(3), string(datetime('now')), ...
        'VariableNames', {'weight', 'answer_g', 'lift_1', 'lift_2', 'lift_3', 'answered'});

    file = fullfile(cfg.root, 'data', 'real', 'swings', 'blind_test', 'answers.csv');

    if isfile(file)
        writetable(row, file, 'WriteMode', 'append')
    else
        writetable(row, file)
    end
end
