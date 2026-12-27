function show_pickup(cfg, motor, rig, figures)
%SHOW_PICKUP  Abilities 2 and 3: sense a weight picked up mid-swing and respond.

    modes = ["constant" "ignore" "twin"];
    names = ["Constant voltage" "Twin voltage, added weight ignored" "Full twin"];

    fprintf('ABILITIES 2 AND 3: %.0f g picked up at %.0f deg\n', ...
        1e3*cfg.weight.pickup, rad2deg(cfg.angle.pickup))
    fprintf('  %-36s speed error after pickup   highest angle\n', '')

    for k = 1:3
        runs.(modes(k)) = run_swings(cfg, motor, rig, mode=modes(k), seed=11);

        score = swing_metrics(cfg, runs.(modes(k)));

        fprintf('  %-36s %8.1f %%               %6.1f deg\n', ...
            names(k), score.speed_lifting, score.highest_angle)
    end

    % The last run is the full twin
    fprintf('  Weight noticed after %.0f ms, estimated %.1f g off\n\n', ...
        score.noticed_after, score.weight_error)

    draw(cfg, runs, modes, names)
    save_figure(figures, "2_sense_and_respond")
end


function draw(cfg, runs, modes, names)
% Speed, sensed weight and voltage during the lift.

    color  = palette();
    shades = [color.grey; color.charcoal; color.cardinal];

    lift   = @(run) run(run.phase == "lift", :);
    twin   = lift(runs.twin);
    ignore = lift(runs.ignore);

    pickup_time = twin.time(find(twin.hooked > 0, 1));

    new_figure('Response', [900 780]);


    new_panel(3, 1, 1)

    for k = 1:3
        run = lift(runs.(modes(k)));
        plot(run.time, rad2deg(run.speed), ...
            'Color', shades(k,:), 'LineWidth', 1.8, 'DisplayName', names(k))
    end

    plot(twin.time, rad2deg(twin.target_speed), 'k--', 'LineWidth', 1, 'DisplayName', 'Target')
    mark_time(pickup_time, 'weight picked up')

    title(sprintf('Picking up %.0f g mid-swing', 1e3*cfg.weight.pickup))
    ylabel('Speed (deg/s)')
    ylim([-20 140])
    legend('Location', 'southwest', 'Box', 'off')


    new_panel(3, 1, 2)

    plot(twin.time, 1e3*twin.hooked, 'k--', 'DisplayName', 'True added weight')
    plot(twin.time, 1e3*twin.twin_hooked, ...
        'Color', color.cardinal, 'LineWidth', 2, 'DisplayName', 'Weight sensed from current')
    mark_time(pickup_time)

    ylabel('Weight (g)')
    legend('Location', 'northwest', 'Box', 'off')


    new_panel(3, 1, 3)

    plot(twin.time, twin.voltage, ...
        'Color', color.cardinal, 'LineWidth', 2, 'DisplayName', 'Full twin')
    plot(ignore.time, ignore.voltage, ...
        'Color', color.charcoal, 'LineWidth', 1.5, 'DisplayName', 'Added weight ignored')
    mark_time(pickup_time)

    ylabel('Voltage (V)')
    xlabel('Time (s)')
    legend('Location', 'northwest', 'Box', 'off')
end
