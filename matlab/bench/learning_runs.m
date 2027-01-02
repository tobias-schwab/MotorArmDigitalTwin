function runs = learning_runs(nano, cfg, motor, speed)
%LEARNING_RUNS  Normal swings, then learning ones, at one speed [deg/s].
%
%  THIS POWERS THE MOTOR. Stops at the first swing that isn't clean.

    cfg.move.speed = deg2rad(speed);

    send_model(nano, cfg, motor, cfg.weight.bolted)
    run_on_nano(nano, cfg, "forget");

    folder = fullfile(cfg.root, 'data', 'real', 'swings', 'learning', compose("%03d_degs", speed));
    modes  = [repmat("selfcorrect", 1, 3) repmat("learn", 1, 6)];
    runs   = table();

    for k = 1:numel(modes)
        [data, info] = record_swing(nano, cfg, modes(k), folder);

        score = score_swing(cfg, data);
        clean = info.result == "ok" && score.picked_up && max(abs(data.i_A)) < 0.42;
        above = 100*max(speed_of(cfg, data))/speed - 100;

        row = table(speed, modes(k), k, score.dip_pct, score.back_ms, above, score.carry_pct, ...
            score.top_deg, 1e3*max(abs(data.i_A)), max(abs(data.V_cmd)), info.learned_peak, ...
            info.press_ohm, weigh_pickup(cfg, motor, data), info.result, 'VariableNames', ...
            {'speed', 'controller', 'swing', 'dip_pct', 'back_ms', 'above_pct', 'carry_pct', ...
             'top_deg', 'peak_mA', 'peak_V', 'learned_mV', 'press_ohm', 'weighed_g', 'result'});

        runs = [runs; row]; %#ok<AGROW>
        writetable(runs, fullfile(folder, "summary.csv"))

        fprintf('   %-11s dip %4.0f%%  above %+3.0f%%  carry %+5.1f%%  top %.1f  peak %.0f mA %.1f V  learned %4d mV  %.1f g\n', ...
            modes(k), row.dip_pct, above, row.carry_pct, row.top_deg, row.peak_mA, row.peak_V, ...
            row.learned_mV, row.weighed_g)

        if ~clean
            fprintf('STOPPED: this swing was not clean\n')
            return
        end
    end
end


function speed = speed_of(cfg, data)
% Speed around and after the pickup, before the planned slow-down [deg/s]

    angle = 10 + data.enc_count*360/cfg.encoder_counts;
    speed = gradient(smoothdata(angle, 'movmean', 7), cfg.time_step);
    speed = speed(data.phase == "lift" & angle > 55 & angle < 118);

    if isempty(speed)
        speed = 0;
    end
end
