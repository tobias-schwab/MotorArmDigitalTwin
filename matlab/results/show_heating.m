function show_heating(cfg, motor, figures)
%SHOW_HEATING  How the real motor warmed up, and what that did to the controller.

    folder = fullfile(cfg.root, 'data', 'real', 'swings', 'heating_test');
    data   = readtable(fullfile(folder, 'warming.csv'));
    guess  = readtable(fullfile(cfg.root, 'data', 'real', 'swings', 'predicted_hot.csv'));
    color  = palette();

    warmer = @(Rth, Cth, t) mean(data.V_cmd.^2)/data.ohm(1)*Rth*(1 - exp(-t/(Rth*Cth)));
    minute = 0:0.1:16;

    new_figure('Heating', [900 400]);


    %% Warming while pressing on the stop

    new_panel(1, 2, 1)
    plot(data.t_s/60, data.warmer_C, '.', 'Color', color.moonstone, 'MarkerSize', 6, ...
        'DisplayName', 'Measured from the resistance')
    plot(minute, warmer(15, 40, 60*minute), '--', 'Color', color.grey, 'LineWidth', 2, ...
        'DisplayName', 'Predicted, guessed values')
    plot(minute, warmer(motor.Rth, motor.Cth, 60*minute), '-', 'Color', color.cardinal, ...
        'LineWidth', 2, 'DisplayName', 'Model, fitted afterward')

    title('Pressing on the stop at 2.5 V')
    xlabel('Time (min)')
    ylabel('Winding, °C warmer')
    legend('Location', 'southeast', 'Box', 'off')


    %% Speed while carrying the weight

    new_panel(1, 2, 2)
    plot(guess.hotter_C, guess.carry_up_pct - guess.carry_up_pct(1), '-', ...
        'Color', color.cardinal, 'LineWidth', 2, 'DisplayName', 'Predicted first')

    runs = readtable(fullfile(folder, 'summary.csv'), 'TextType', 'string');
    cold = mean(runs.carry_pct(runs.state == "cold"));

    plot(runs.warmer_C, runs.carry_pct - cold, 'o', 'Color', color.moonstone, ...
        'MarkerSize', 6, 'LineWidth', 1.2, 'DisplayName', 'Measured, every run')

    title('Carrying 43.6 g without the encoder')
    xlabel('Winding, °C warmer')
    ylabel('Change in speed (% of target)')
    xlim([-1 13])
    legend('Location', 'southwest', 'Box', 'off')

    save_figure(figures, "heating")
end
