function show_stress_test(cfg, motor, rig, figures)
%SHOW_STRESS_TEST  How accurate is the twin when each fitted number is wrong?

    n_runs = 10;

    friction = ["Tc" "mu_up"];

    % name, motor the twin believes in, how much hotter the real one is [C]
    cases = {
        'Fitted model',                   motor,                         0
        'Resistance 5% low',              scale(motor, "R0", 0.95),      0
        'Motor constant 3% high',         scale(motor, "K", 1.03),       0
        'Friction 25% low',               scale(motor, friction, 0.75),  0
        'Friction 25% high',              scale(motor, friction, 1.25),  0
        'Motor 20 C hotter than assumed', motor,                         20
        };

    names   = cases(:,1);
    results = zeros(numel(names), 3);

    fprintf('STRESS TEST: %.0f g pickup, average of %d noisy runs\n', ...
        1e3*cfg.weight.pickup, n_runs)
    fprintf('  %-32s speed error  weight error  worst angle error\n', '')

    for k = 1:numel(names)
        [believed, hotter_by] = cases{k,2:3};
        scores = zeros(n_runs, 3);

        for seed = 1:n_runs
            run   = run_swings(cfg, believed, rig, seed=seed, hotter_by=hotter_by);
            score = swing_metrics(cfg, run);

            scores(seed,:) = [score.speed_lifting abs(score.weight_error) score.angle_worst];
        end

        results(k,:) = mean(scores, 1);

        fprintf('  %-32s %7.1f %%  %9.1f g  %10.1f deg\n', names{k}, results(k,:))
    end

    fprintf('\n')

    draw(names, results)
    save_figure(figures, "4_stress_test")
end


function motor = scale(motor, names, factor)
% Multiply some of the motor's values by the same factor.

    for name = names
        motor.(name) = motor.(name)*factor;
    end
end


function draw(names, results)

    color  = palette();
    labels = ["Speed error (%)" "Weight error (g)" "Worst angle error (deg)"];

    new_figure('Stress test', [900 340]);

    for k = 1:3
        values = results(:,k);

        subplot(1, 3, k)
        barh(values, 0.6, 'FaceColor', color.cardinal, 'EdgeColor', 'none')
        text(values, 1:numel(values), compose(' %.1f', values), 'FontSize', 9)

        grid on
        set(gca, 'YDir', 'reverse')
        xlim([0 1.25*max(values)])
        xlabel(labels(k))

        if k == 1
            yticklabels(names)
        else
            yticklabels([])
        end
    end
end
