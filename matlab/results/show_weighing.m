function show_weighing(cfg, motor, figures)
%SHOW_WEIGHING  What the arm said each weight was, against a scale.
%
%  Every dot is one lift. The blind weights were answered before their real
%  weights were known. The other two were used to fit the friction.

    swings = fullfile(cfg.root, 'data', 'real', 'swings');
    color  = palette();

    new_figure('Weighing', [560 460]);
    new_panel(1, 1, 1)

    plot([15 70], [15 70], '-', 'Color', color.grey, 'LineWidth', 1.5, 'DisplayName', 'Exactly right')

    known = {'pickup_44g_75deg', 43.6; 'pickup_60g_75deg', 60.3};

    for k = 1:2
        files = [dir(fullfile(swings, known{k,1}, 'reflex_*.csv'))
                 dir(fullfile(swings, known{k,1}, 'ir_*.csv'))];
        grams = weigh(cfg, motor, files);
        spot  = plot(known{k,2}*ones(size(grams)), grams, 'o', 'Color', color.grey, ...
            'MarkerSize', 6, 'DisplayName', 'Known weights, used in the fit');

        if k == 2
            spot.HandleVisibility = 'off';
        end
    end

    real = [49.5 26.9 32.8];

    for k = 1:3
        files = dir(fullfile(swings, 'blind_test', compose("weight_%d", k), 'selfcorrect_*.csv'));
        grams = weigh(cfg, motor, files);
        spot  = plot(real(k)*ones(size(grams)), grams, 'o', 'Color', color.cardinal, ...
            'MarkerFaceColor', color.cardinal, 'MarkerSize', 6, 'DisplayName', 'Mystery weights');

        if k > 1
            spot.HandleVisibility = 'off';
        end
    end

    title('Weighing with the motor alone')
    xlabel('Weight on a scale (g)')
    ylabel('Weight from voltage and current (g)')
    xlim([20 66])
    ylim([20 66])
    axis square
    legend('Location', 'northwest', 'Box', 'off')

    save_figure(figures, "weighing")
end


function grams = weigh(cfg, motor, files)

    grams = arrayfun(@(f) weigh_pickup(cfg, motor, ...
        readtable(fullfile(f.folder, f.name), 'TextType', 'string')), files);
end
