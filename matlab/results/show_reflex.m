function show_reflex(cfg, motor, rig, figures)
%SHOW_REFLEX  Set the voltage from the change in current, without the weight.
%
%  Compares two ways to hold the speed at pickup and drop-off:
%
%    "twin"    works out the weight first, then the voltage it needs
%    "reflex"  turns the change in current straight into voltage

    n_runs  = 10;
    weights = [0.010 0.024 0.046 0.060];

    fprintf('ABILITY 4: voltage from the change in current, weight never worked out\n')
    fprintf('  Largest speed change, then time until back within 5%%\n')
    fprintf('  (average of %d noisy runs)\n', n_runs)
    fprintf('              pickup                            drop-off\n')
    fprintf('  weight      weight sensed    current only     weight sensed    current only\n')

    for weight = weights
        twin   = average(cfg, motor, rig, weight, "twin", n_runs);
        reflex = average(cfg, motor, rig, weight, "reflex", n_runs);

        cell_format = '  %5.0f %% %4.0f ms';
        fprintf(['  %3.0f g    ' repmat(cell_format, 1, 4) '\n'], ...
            1e3*weight, twin(1:2), reflex(1:2), twin(3:4), reflex(3:4))
    end

    fprintf('  Momentum alone takes %.0f %% off the speed when the arm picks up %.0f g\n\n', ...
        momentum_loss(cfg, motor, cfg.weight.pickup), 1e3*cfg.weight.pickup)

    draw(cfg, motor, rig)
    save_figure(figures, "7_current_only")
end


function scores = average(cfg, motor, rig, weight, mode, n_runs)
% [pickup change, pickup time, drop-off change, drop-off time]

    scores = zeros(n_runs, 4);

    for seed = 1:n_runs
        run   = run_swings(cfg, motor, rig, mode=mode, waiting=weight, seed=seed);
        score = swing_metrics(cfg, run);

        scores(seed,:) = [score.pickup_change score.pickup_time ...
                          score.drop_change   score.drop_time];
    end

    scores = mean(scores, 1);
end


function percent = momentum_loss(cfg, motor, weight)
% The arm has to get a still weight moving, whatever the controller does.

    [~, before] = gravity_load(cfg, 0, cfg.weight.bolted, 0);
    [~, after]  = gravity_load(cfg, 0, cfg.weight.bolted, weight);

    percent = 100*(1 - (motor.Jr + before)/(motor.Jr + after));
end


function draw(cfg, motor, rig)
% Speed and voltage around the pickup and the drop-off.

    color = palette();
    modes = ["ignore" "twin" "reflex"];
    names = ["No correction" "Weight sensed first" "Current only"];
    shade = [color.grey; color.cardinal; color.moonstone];

    new_figure('Current only', [900 560]);

    for k = 1:3
        run = run_swings(cfg, motor, rig, mode=modes(k), seed=11);

        pickup = run.time(find(run.hooked > 0, 1));
        drop   = run.time(find(run.hooked > 0, 1, 'last') + 1);

        style = {'Color', shade(k,:), 'LineWidth', 2, 'DisplayName', names(k)};

        draw_event(1, run, pickup, style)

        if modes(k) ~= "ignore"                 % without correction it never gets to the top
            draw_event(2, run, drop, style)
        end
    end

    titles = [sprintf("Picking up %.0f g", 1e3*cfg.weight.pickup) "Setting it down"];

    for column = 1:2
        subplot(2, 2, column)
        yline(rad2deg(cfg.move.speed), 'k--', 'DisplayName', 'Target')
        title(titles(column))
        ylim([0 120])

        subplot(2, 2, 2 + column)
        xlabel('Time from the event (ms)')
        ylim([-3 4])
    end

    subplot(2, 2, 1)
    ylabel('Speed (deg/s)')
    legend('Location', 'southwest', 'Box', 'off')

    subplot(2, 2, 3)
    ylabel('Voltage (V)')
end


function draw_event(column, run, event, style)

    time = 1e3*(run.time - event);

    new_panel(2, 2, column)
    plot(time, rad2deg(abs(run.speed)), style{:})
    xlim([-100 400])

    new_panel(2, 2, 2 + column)
    plot(time, run.voltage, style{:})
    xlim([-100 400])
end
