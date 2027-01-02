function show_driver_test(cfg, figures)
%SHOW_DRIVER_TEST  The same small voltages at three PWM frequencies.
%
%  Against voltage, the motor wakes up in a different place each time. Against
%  pulse length it wakes up in the same place, so the driver drops short pulses.

    data  = readtable(fullfile(cfg.root, 'data', 'real', 'driver_frequency_test.csv'));
    color = palette();
    rates = [20 10 4];
    marks = ["o" "s" "^"];

    new_figure('Driver test', [900 380]);

    for k = 1:3
        part  = data(data.kHz == rates(k) & data.V > 0, :);
        style = {marks(k) + "-", 'Color', color.series(k,:), 'LineWidth', 1.6, ...
                 'MarkerSize', 6, 'DisplayName', sprintf('%d kHz', rates(k))};

        new_panel(1, 2, 1)
        plot(part.V, rad2deg(part.speed), style{:})

        new_panel(1, 2, 2)
        plot(part.pulse_us, part.i_mA, style{:})
    end

    subplot(1, 2, 1)
    title('Against voltage, the three disagree')
    xlabel('Commanded voltage (V)')
    ylabel('Motor speed (deg/s)')
    legend('Location', 'northwest', 'Box', 'off')

    subplot(1, 2, 2)
    title('Against pulse length, they start together')
    xlabel('Length of each pulse (µs)')
    ylabel('Motor current (mA)')
    xlim([0 14])
    ylim([-2 40])

    save_figure(figures, "driver_test")
end
