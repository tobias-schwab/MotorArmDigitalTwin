function show_stands(cfg, motor, rig, figures)
%SHOW_STANDS  The same pickup from each printed stand.

    n_runs = 10;
    color  = palette();
    weight = 1e3*cfg.weight.pickup;

    fprintf('  Pickup from each stand (%.0f g, average of %d noisy runs)\n', weight, n_runs)
    fprintf('    stand    noticed after   weight error   speed error   speed error if ignored\n')

    new_figure('Stands', [900 380]);
    new_panel(1, 1, 1)

    for k = 1:numel(cfg.angle.stands)
        stand  = cfg.angle.stands(k);
        scores = zeros(n_runs, 4);

        for seed = 1:n_runs
            twin_run   = run_swings(cfg, motor, rig, stand=stand, seed=seed);
            ignore_run = run_swings(cfg, motor, rig, stand=stand, seed=seed, mode="ignore");

            twin   = swing_metrics(cfg, twin_run);
            ignore = swing_metrics(cfg, ignore_run);

            scores(seed,:) = [twin.noticed_after abs(twin.weight_error) ...
                              twin.speed_lifting ignore.speed_lifting];

            if seed == 1
                lift = twin_run(twin_run.phase == "lift", :);
                plot(rad2deg(lift.angle), rad2deg(lift.speed), ...
                    'Color', color.series(k,:), 'LineWidth', 2, ...
                    'DisplayName', sprintf('%.0f deg stand', rad2deg(stand)))
            end
        end

        fprintf('    %3.0f deg %9.0f ms %11.1f g %12.1f %% %14.0f %%\n', ...
            rad2deg(stand), mean(scores, 1))
    end

    fprintf('\n')

    yline(rad2deg(cfg.move.speed), 'k--', 'DisplayName', 'Target')

    title(sprintf('Picking up %.0f g from each stand', weight))
    xlabel('Arm angle from straight down (deg)')
    ylabel('Speed (deg/s)')
    xlim([10 140])
    ylim([0 110])
    legend('Location', 'south', 'Orientation', 'horizontal', 'Box', 'off')

    save_figure(figures, "6_pickup_from_each_stand")
end
