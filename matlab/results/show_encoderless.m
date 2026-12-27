function show_encoderless(cfg, motor, rig, figures)
%SHOW_ENCODERLESS  Unplug the encoder mid-swing and keep going.

    cycles    = 6;
    unplug_at = 1.4;                            % [s]

    options = {'cycles', cycles, 'seed', 5, 'unplug_at', unplug_at};

    run    = run_swings(cfg, motor, rig, options{:});
    drifts = run_swings(cfg, motor, rig, options{:}, rezero=false);

    angle_error = @(log) rad2deg(log.twin_angle - log.angle);
    in_motion   = run.phase == "lift" | run.phase == "lower";

    run_error   = angle_error(run);
    drift_error = angle_error(drifts);

    score = swing_metrics(cfg, run);

    fprintf('ALSO: %d swings, encoder unplugged at %.1f s\n', cycles, unplug_at)
    fprintf('  Angle estimate error: %.2f deg RMS, %.2f deg worst\n', ...
        rms(run_error(in_motion)), max(abs(run_error(in_motion))))
    fprintf('  Without touching the stop to re-zero: %.2f deg worst\n', ...
        max(abs(drift_error(in_motion))))
    fprintf('  Speed held within %.1f %% RMS lifting, %.1f %% RMS lowering\n\n', ...
        score.speed_lifting, score.speed_lowering)

    draw(run, run_error, drift_error, unplug_at)
    save_figure(figures, "3_encoder_unplugged")
end


function draw(run, run_error, drift_error, unplug_at)

    color = palette();
    start = run(run.time < 8, :);

    new_figure('Encoderless', [900 620]);


    new_panel(2, 1, 1)

    plot(start.time, rad2deg(start.angle), ...
        'Color', [0.75 0.75 0.75], 'LineWidth', 5, 'DisplayName', 'True angle')
    plot(start.time, rad2deg(start.twin_angle), ...
        'Color', color.cardinal, 'LineWidth', 1.6, ...
        'DisplayName', 'Twin estimate (voltage and current only)')
    plot(start.time, rad2deg(start.encoder), ...
        'Color', color.moonstone, 'LineWidth', 2.5, 'DisplayName', 'Encoder')
    mark_time(unplug_at, 'encoder unplugged')

    ylabel('Arm angle (deg)')
    ylim([0 175])
    legend('Location', 'northoutside', 'Orientation', 'horizontal', 'Box', 'off')


    new_panel(2, 1, 2)

    plot(run.time, drift_error, ...
        'Color', color.charcoal, 'LineWidth', 1.2, 'DisplayName', 'No re-zero')
    plot(run.time, run_error, ...
        'Color', color.cardinal, 'LineWidth', 1.6, ...
        'DisplayName', 'Re-zeroed on the lower stop each swing')

    ylabel('Angle error (deg)')
    xlabel('Time (s)')
    legend('Location', 'northoutside', 'Orientation', 'horizontal', 'Box', 'off')
end
