function show_learning(cfg, figures)
%SHOW_LEARNING  Speed lost at the pickup, lift by lift, against the prediction.
%
%  The predictions were saved in predicted_learning.csv before the real runs.

    swings    = fullfile(cfg.root, 'data', 'real', 'swings');
    predicted = readtable(fullfile(swings, 'predicted_learning.csv'), 'TextType', 'string');
    color     = palette();
    speeds    = [90 120 150 180];

    new_figure('Learning', [1100 340]);

    for k = 1:4
        runs = readtable(fullfile(swings, 'learning', compose("%03d_degs", speeds(k)), ...
            'summary.csv'), 'TextType', 'string');

        normal  = runs.dip_pct(runs.controller == "selfcorrect");
        learned = runs.dip_pct(runs.controller == "learn");
        row     = predicted(predicted.speed == speeds(k) & predicted.controller == "learn", :);

        new_panel(1, 4, k)
        yline(-mean(normal), '--', 'Color', color.grey, 'LineWidth', 2, 'DisplayName', 'Without learning')
        plot(1:6, -row{1, compose("swing%d", 1:6)}, '-', 'Color', color.cardinal, ...
            'LineWidth', 2, 'DisplayName', 'Predicted first')
        plot(1:numel(learned), -learned, 'o-', 'Color', color.moonstone, ...
            'LineWidth', 1.5, 'DisplayName', 'Measured')

        title(sprintf('%d deg/s', speeds(k)))
        xlabel('Lift')
        xlim([0.5 6.5])
        ylim([0 45])
    end

    subplot(1, 4, 1)
    ylabel('Speed lost at the pickup (%)')
    legend('Location', 'southwest', 'Box', 'off')

    save_figure(figures, "learning")
end
