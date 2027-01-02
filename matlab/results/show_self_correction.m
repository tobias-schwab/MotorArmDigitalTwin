function show_self_correction(cfg, figures)
%SHOW_SELF_CORRECTION  Old and self-correcting controller on the same hot motor.

    folder = fullfile(cfg.root, 'data', 'real', 'swings', 'self_correction');
    runs   = readtable(fullfile(folder, 'summary.csv'), 'TextType', 'string');
    color  = palette();

    % The resistance read on the stop gives each run its own temperature
    cold_ohm      = mean(runs.press_ohm(runs.state == "cold"));
    runs.warmer_C = (runs.press_ohm/cold_ohm - 1)/0.00393;

    modes  = ["reflex" "selfcorrect"];
    labels = ["Assumes a cold motor" "Corrects itself"];
    shades = [color.grey; color.cardinal];

    fprintf('speed while carrying 43.6 g, %% off target\n')

    new_figure('Self-correction', [620 420]);
    new_panel(1, 1, 1)

    for m = 1:2
        for state = ["cold" "hot"]
            part  = runs(runs.controller == modes(m) & runs.state == state, :);
            place = (state == "hot") + 1 + 0.2*(m - 1.5);

            fprintf('  %-22s %-4s  %5.1f (sd %.1f, n=%d)   top %.1f deg   %+.1f C\n', ...
                labels(m), state, mean(part.carry_pct), std(part.carry_pct), height(part), ...
                mean(part.top_deg), mean(part.warmer_C))

            handle = plot(place + linspace(-0.05, 0.05, height(part)), part.carry_pct, 'o', ...
                'Color', shades(m,:), 'LineWidth', 1.3, 'MarkerSize', 7, ...
                'DisplayName', labels(m));

            if state == "hot"
                handle.HandleVisibility = 'off';
            end

            plot(place + [-0.08 0.08], mean(part.carry_pct)*[1 1], '-', ...
                'Color', shades(m,:), 'LineWidth', 3, 'HandleVisibility', 'off')
        end
    end

    yline(0, 'k--', 'HandleVisibility', 'off')
    title('Carrying 43.6 g without the encoder')
    ylabel('Speed (% off target)')
    xticks([1 2])
    xticklabels(["Cold motor" "After 10 min of heating"])
    xlim([0.6 2.4])
    ylim([-10 4])
    legend('Location', 'southwest', 'Box', 'off')

    save_figure(figures, "self_correction")
end
