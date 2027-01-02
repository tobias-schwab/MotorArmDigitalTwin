function results = show_stands_test(cfg, motor, figures)
%SHOW_STANDS_TEST  Real pickups at all three stands against the twin.
%
%  The improved model learned from the 75 degree stand only. Its predictions
%  for the 45 and 105 degree stands were saved before those runs.

    swings  = fullfile(cfg.root, 'data', 'real', 'swings');
    color   = palette();
    time    = (-20:80)*1e3*cfg.time_step;
    stands  = [45 75 105];
    results = table();

    new_figure('Three stands', [1100 380]);

    for column = 1:3
        stand = stands(column);

        cfg.angle.pickup = deg2rad(stand);

        files = dir(fullfile(swings, compose("pickup_44g_%ddeg", stand), 'reflex_*.csv'));
        real  = arrayfun(@(f) measure(cfg, readtable(fullfile(f.folder, f.name), ...
            'TextType', 'string')), files);

        new_panel(1, 3, column)

        for version = ["first" "improved"]
            rig  = fitted_rig(motor, version);
            twin = arrayfun(@(seed) measure(cfg, simulated(cfg, motor, rig, seed)), (1:10)');

            results = [results; one_row(stand, version, twin)];         %#ok<AGROW>

            style = '-';
            shade = color.cardinal;
            label = "Pickup model";

            if version == "first"
                style = '--';
                shade = color.grey;
                label = "Bench model";
            end

            plot(time, mean(vertcat(twin.trace), 1), style, 'Color', shade, ...
                'LineWidth', 2, 'DisplayName', label)
        end

        results = [results; one_row(stand, "real", real)];              %#ok<AGROW>

        traces = plot(time, vertcat(real.trace), 'Color', [color.moonstone 0.45], ...
            'HandleVisibility', 'off');
        plot(nan, nan, 'Color', color.moonstone, 'LineWidth', 2, 'DisplayName', 'Measured')
        uistack(traces, 'bottom')

        title(sprintf('%d degree stand', stand))
        xlabel('Time from the pickup (ms)')
        xlim([-100 400])
        ylim([30 120])
    end

    subplot(1, 3, 1)
    ylabel('Speed (% of target)')
    legend('Location', 'southeast', 'Box', 'off')

    save_figure(figures, "three_stands")

    disp(results)
end


function score = measure(cfg, data)

    score = score_swing(cfg, data);
    angle = 10 + data.enc_count*360/cfg.encoder_counts;
    stand = rad2deg(cfg.angle.pickup);
    up    = data.phase == "lift" & angle > max(95, stand + 13) & angle < 125;

    score.volts = mean(data.V_cmd(up));
    score.mA    = 1e3*mean(data.i_A(up));
end


function row = one_row(stand, source, scores)

    row = table(stand, source, numel(scores), mean([scores.pickup_deg]), ...
        mean([scores.dip_pct]), mean([scores.back_ms]), mean([scores.volts]), mean([scores.mA]), ...
        'VariableNames', {'stand', 'source', 'runs', 'pickup_deg', 'dip_pct', 'back_ms', 'V_up', 'mA_up'});
end


function data = simulated(cfg, motor, rig, seed)
% One simulated swing, turned into what the Nano would have recorded.

    log = run_swings(cfg, motor, rig, mode="reflex", waiting=0.0436, ...
        stand=cfg.angle.pickup, seed=seed);

    data = table(log.voltage, log.current, ...
        round((log.angle - cfg.angle.stops(1))/(2*pi)*cfg.encoder_counts), log.phase, ...
        'VariableNames', {'V_cmd', 'i_A', 'enc_count', 'phase'});
end
