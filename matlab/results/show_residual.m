function show_residual(cfg, motor, tests, figures)
%SHOW_RESIDUAL  Where along the swing the bench model's current is off.
%
%  Every sweep with the final hub screw, fitted or not. Thin lines are single
%  sweeps, averaged over 2 degrees. The bold line is their mean.

    sweeps = tests([tests.type] == "sweep" & ismember([tests.use], ["fit" "check"]));
    color  = palette();
    edges  = 20:2:136;
    middle = edges(1:end-1) + 1;
    shades = {color.cardinal, color.moonstone};
    names  = ["Lifting" "Lowering"];

    new_figure('Residual', [900 560]);

    for side = 1:2
        going  = 3 - 2*side;                    % +1 lifting, -1 lowering
        missed = nan(numel(sweeps), numel(middle));

        for k = 1:numel(sweeps)
            test     = sweeps(k);
            speed    = abs(test.speed);
            cruising = median(speed(speed > 0.5*max(speed)));
            angle    = rad2deg(test.angle);

            model = predict_drive(cfg, motor, test.angle, going*cruising, 0, ...
                                  test.bolted, test.hooked, test.start_temp) ...
                  + commutation_ripple(cfg, motor, test.fine_angle, going);

            steady = sign(test.speed) == going & abs(speed - cruising) < 0.15*cruising;

            for n = 1:numel(middle)
                here = steady & angle >= edges(n) & angle < edges(n+1);

                if nnz(here) >= 2
                    missed(k,n) = 1e3*mean(test.current(here) - model(here));
                end
            end
        end

        enough  = sum(~isnan(missed), 1) >= 5;
        average = mean(missed, 1, 'omitnan');

        new_panel(2, 1, side)
        plot(middle, missed, 'Color', [shades{side} 0.3])
        plot(middle(enough), average(enough), 'Color', shades{side}, 'LineWidth', 2.5)
        yline(0, '--', 'Color', color.charcoal)

        title(sprintf('%s: measured minus predicted, %d sweeps', names(side), numel(sweeps)))
        ylabel('Current (mA)')
        xlim([20 136])
        ylim([-25 25])

        fprintf('%s: average stays within %.1f mA from 30 to 120 deg\n', names(side), ...
            max(abs(average(middle > 30 & middle < 120))))
        fprintf('   worst: %.1f mA at %d deg\n', max(abs(average(enough))), ...
            middle(find(abs(average) == max(abs(average(enough))), 1)))
    end

    xlabel('Arm angle from straight down (deg)')

    save_figure(figures, "residual_by_angle")
end
