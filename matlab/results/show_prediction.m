function show_prediction(cfg, motor, tests, figures)
%SHOW_PREDICTION  Ability 1: current and voltage for weights not used in the fit.

    checks = tests([tests.use] == "check");
    errors = zeros(numel(checks), 4);

    fprintf('ABILITY 1: prediction on weights left out of the fit\n')
    fprintf('  bolt-on  hook   lifting: I err  V err    lowering: I err  V err\n')

    for k = 1:numel(checks)
        result(k)   = compare(cfg, motor, checks(k));   %#ok<AGROW>
        errors(k,:) = result(k).errors;

        fprintf('  %4.0f g  %4.0f g      %5.1f %%  %5.1f %%          %5.1f %%  %5.1f %%\n', ...
            1e3*checks(k).bolted, 1e3*checks(k).hooked, errors(k,:))
    end

    current_error = mean(errors(:,[1 3]), 'all');
    voltage_error = mean(errors(:,[2 4]), 'all');

    fprintf('  Average error: %.1f %% of peak current, %.1f %% of peak voltage\n\n', ...
        current_error, voltage_error)

    draw(checks, result)
    save_figure(figures, "1_prediction")
end


function result = compare(cfg, motor, test)
% Predict one steady sweep and score it separately for lifting and lowering.

    speed    = abs(test.speed);
    cruising = median(speed(speed > 0.5*max(speed)));
    going    = sign(test.speed);

    [current, voltage] = predict_drive(cfg, motor, test.angle, going*cruising, 0, ...
                                       test.bolted, test.hooked, test.start_temp);

    result.smooth = current;                    % without the brush ripple

    if isfield(motor, 'commutation')
        current = current + commutation_ripple(cfg, motor, test.fine_angle, going);
    end

    steady = abs(speed - cruising) < 0.15*cruising ...
           & test.angle > deg2rad(20) ...
           & test.angle < deg2rad(135);

    lifting  = steady & going > 0;
    lowering = steady & going < 0;

    % RMS error as a percentage of the largest measured value
    percent = @(model, measured, part) ...
        100*rms(model(part) - measured(part))/max(abs(measured(steady)));

    result.current  = current;
    result.voltage  = voltage;
    result.steady   = steady;
    result.lifting  = lifting;
    result.lowering = lowering;

    result.errors = [percent(current, test.current, lifting) ...
                     percent(voltage, test.voltage, lifting) ...
                     percent(current, test.current, lowering) ...
                     percent(voltage, test.voltage, lowering)];
end


function draw(checks, result)
% Dots are test data, lines are the prediction.

    color = palette();

    new_figure('Prediction', [900 620]);

    for k = 1:min(3, numel(checks))
        test  = checks(k);
        label = sprintf('%.0f g bolted, %.0f g on hook', 1e3*test.bolted, 1e3*test.hooked);

        shade = color.series(k,:);

        new_panel(2, 1, 1)
        draw_sweep(test, result(k), 1e3*test.current, 1e3*result(k).smooth, shade, label)

        new_panel(2, 1, 2)
        draw_sweep(test, result(k), test.voltage, result(k).voltage, shade, label)
    end

    subplot(2, 1, 1)
    title('Twin prediction (lines) against test data (dots), weights not used in the fit')
    ylabel('Current (mA)')
    xlim([20 135])
    ylim([-100 230])
    legend('Location', 'northwest', 'Box', 'off')
    text(134, 210, 'Upper three curves: lifting. Lower three: lowering.', ...
        'FontSize', 9, 'Color', [0.4 0.4 0.4], 'HorizontalAlignment', 'right')

    subplot(2, 1, 2)
    ylabel('Voltage (V)')
    xlabel('Arm angle from straight down (deg)')
    xlim([20 135])
end


function draw_sweep(test, result, measured, predicted, color, label)

    angle = rad2deg(test.angle);

    plot(angle(result.steady), measured(result.steady), '.', ...
        'Color', [color 0.25], 'MarkerSize', 5, 'HandleVisibility', 'off')

    draw_line(result.lifting,  'HandleVisibility', 'off')
    draw_line(result.lowering, 'DisplayName', label)

    function draw_line(part, varargin)
        [x, order] = sort(angle(part));
        y          = predicted(part);

        plot(x, y(order), 'Color', color, 'LineWidth', 2, varargin{:})
    end
end
