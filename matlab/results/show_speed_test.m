function results = show_speed_test(cfg, motor, figures)
%SHOW_SPEED_TEST  Real pickups at seven speeds against predictions made first.
%
%  The bench model's predictions were saved in predicted_speeds.csv before the
%  real runs. It was fitted at 60 and 120 deg/s, and never to a pickup.
%
%  The pickup model came later. Its hook was tuned on the runs at 30, 75 and
%  120 deg/s, so only the speeds in between test it.

    swings    = fullfile(cfg.root, 'data', 'real', 'swings');
    predicted = readtable(fullfile(swings, 'predicted_speeds.csv'), 'TextType', 'string');
    predicted = predicted(predicted.mode == "reflex", :);

    names  = {'speed', 'dip_pct', 'back_ms', 'V_up', 'mA_up', 'V_down', 'mA_down', ...
              'carry_up_pct', 'carry_down_pct'};
    runs   = [];

    for speed = [30 45 60 75 90 105 120]
        if speed == 90
            folder = fullfile(swings, 'pickup_44g_75deg');
        else
            folder = fullfile(swings, 'pickup_44g_speeds', compose("%03d_degs", speed));
        end

        cfg.move.speed = deg2rad(speed);

        for file = dir(fullfile(folder, 'reflex_*.csv'))'
            data  = readtable(fullfile(file.folder, file.name), 'TextType', 'string');
            score = score_swing(cfg, data);
            angle = 10 + data.enc_count*360/cfg.encoder_counts;
            up    = data.phase == "lift"  & angle > 95 & angle < 125;
            down  = data.phase == "lower" & angle > 85 & angle < 120;

            runs = [runs; speed score.dip_pct score.back_ms ...
                    mean(data.V_cmd(up))   1e3*mean(data.i_A(up)) ...
                    mean(data.V_cmd(down)) 1e3*mean(data.i_A(down)) ...
                    score.carry_pct score.carry_down_pct];              %#ok<AGROW>
        end
    end

    results = array2table(runs, 'VariableNames', names);


    %% Table: average of the real runs, then the prediction

    fprintf('speed runs |   dip %%      |  back ms    | volts up    |  mA up      | volts down    | speed down %%\n')

    for speed = unique(results.speed)'
        real = results(results.speed == speed, :);
        twin = predicted(predicted.speed == speed, :);

        fprintf('%4d  %3d  | %5.0f %5.0f  | %4.0f %4.0f   | %5.2f %5.2f | %5.0f %5.0f | %6.2f %6.2f | %+5.0f %+5.0f\n', ...
            speed, height(real), mean(real.dip_pct), twin.dip_pct, ...
            mean(real.back_ms), twin.back_ms, mean(real.V_up), twin.V_up, ...
            mean(real.mA_up), twin.mA_up, mean(real.V_down), twin.V_down, ...
            mean(real.carry_down_pct), twin.carry_down_pct)
    end


    %% Figure

    color = palette();

    new_figure('Speed test', [900 420]);

    panels = {"dip_pct", 'Speed lost at the pickup (%)', -1
              "V_up",    'Voltage while lifting the weight (V)', 1};

    shown = predicted(predicted.speed <= 120, :);
    later = pickup_model(cfg, motor, [30 45 60 75 90 105 120]);

    for column = 1:2
        [name, label, flip] = panels{column, :};

        new_panel(1, 2, column)
        plot(shown.speed, flip*shown.(name), '--', 'Color', color.grey, ...
            'LineWidth', 2, 'DisplayName', 'Bench model, predicted first')
        plot(later.speed, flip*later.(name), '-', 'Color', color.cardinal, ...
            'LineWidth', 2, 'DisplayName', 'Pickup model, made afterward')
        plot(results.speed, flip*results.(name), 'o', 'Color', color.moonstone, ...
            'MarkerSize', 6, 'LineWidth', 1.2, 'DisplayName', 'Measured, every run')

        ylim([0 inf])
        xlim([20 130])
        xlabel('Target speed (deg/s)')
        ylabel(label)
    end

    subplot(1, 2, 1)
    title('Picking up 43.6 g')
    legend('Location', 'northeast', 'Box', 'off')

    subplot(1, 2, 2)
    title('Carrying 43.6 g upward')

    save_figure(figures, "speed_test")
end


function later = pickup_model(cfg, motor, speeds)
% The same pickups on the simulated arm with the springy hook, three of each

    rig  = fitted_rig(motor, "improved");
    rows = [];

    for speed = speeds
        cfg.move.speed = deg2rad(speed);
        runs = [];

        for seed = 1:3
            log  = run_swings(cfg, motor, rig, mode="reflex", waiting=0.0436, seed=seed);
            data = table(log.voltage, log.current, ...
                round((log.angle - cfg.angle.stops(1))/(2*pi)*cfg.encoder_counts), log.phase, ...
                'VariableNames', {'V_cmd', 'i_A', 'enc_count', 'phase'});

            score = score_swing(cfg, data);
            angle = 10 + data.enc_count*360/cfg.encoder_counts;
            up    = data.phase == "lift" & angle > 95 & angle < 125;

            runs = [runs; score.dip_pct mean(data.V_cmd(up))];         %#ok<AGROW>
        end

        rows = [rows; speed mean(runs, 1)];                             %#ok<AGROW>
    end

    later = array2table(rows, 'VariableNames', {'speed', 'dip_pct', 'V_up'});
end
