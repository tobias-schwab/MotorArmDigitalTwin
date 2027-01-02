function show_real_swings(cfg, motor, figures)
%SHOW_REAL_SWINGS  Real pickups against what the twin predicted for them.
%
%  Every real run is drawn. The prediction is a simulated swing with the
%  fitted motor, scored by the same code as the real ones.

    rig     = fitted_rig(motor, "first");  % as it was before these runs
    color   = palette();
    time    = (-20:80)*1e3*cfg.time_step;
    folders = ["pickup_44g_75deg" "pickup_60g_75deg"];
    weights = [0.0436 0.0603];

    fprintf('REAL PICKUPS against the prediction\n')
    fprintf('                          runs      dip (%%)         back (ms)       highest angle (deg)\n')
    fprintf('                                 real  predicted   real  predicted   real  predicted\n')

    new_figure('Real pickups', [900 420]);

    for column = 1:2
        new_panel(1, 2, column)

        for mode = ["ignore" "ir" "reflex"]
            files = dir(fullfile(cfg.root, 'data', 'real', 'swings', folders(column), mode + "_*.csv"));

            if isempty(files)
                continue
            end

            real = arrayfun(@(f) score_swing(cfg, ...
                readtable(fullfile(f.folder, f.name), 'TextType', 'string')), files);

            twin = arrayfun(@(seed) score_swing(cfg, simulated(cfg, motor, rig, mode, ...
                weights(column), seed)), (1:10)');

            fprintf('  %4.1f g  %-7s        %3d   %5.1f   %5.1f     %5.0f   %5.0f       %5.1f   %5.1f\n', ...
                1e3*weights(column), mode, numel(real), ...
                mean([real.dip_pct]), mean([twin.dip_pct]), ...
                mean([real.back_ms]), mean([twin.back_ms]), ...
                mean([real.top_deg]), mean([twin.top_deg]))

            if mode == "ir"
                continue                        % lies on top of "reflex"
            end

            shade = color.moonstone;

            if mode == "ignore"
                shade = color.grey;
            end

            plot(time, vertcat(real.trace), 'Color', [shade 0.45], 'HandleVisibility', 'off')
            plot(nan, nan, 'Color', shade, 'LineWidth', 2, 'DisplayName', "Measured, " + name_of(mode))

            style = '-';

            if mode == "ignore"
                style = '--';
            end

            plot(time, mean(vertcat(twin.trace), 1), style, 'Color', color.cardinal, ...
                'LineWidth', 2, 'DisplayName', "Predicted, " + name_of(mode))
        end

        title(sprintf('Real rig picking up %.1f g', 1e3*weights(column)))
        xlabel('Time from the pickup (ms)')
        xlim([-100 400])
        ylim([-10 120])
        legend('Location', 'southeast', 'Box', 'off')
    end

    subplot(1, 2, 1)
    ylabel('Speed (% of target)')

    save_figure(figures, "real_pickups")
end


function data = simulated(cfg, motor, rig, mode, weight, seed)
% One simulated swing, turned into what the Nano would have recorded.

    log = run_swings(cfg, motor, rig, mode=mode, waiting=weight, seed=seed);

    data = table(log.current, round((log.angle - cfg.angle.stops(1))/(2*pi)*cfg.encoder_counts), ...
        log.phase, 'VariableNames', {'i_A', 'enc_count', 'phase'});
end


function name = name_of(mode)

    if mode == "ignore"
        name = "no correction";
    else
        name = "current only";
    end
end
