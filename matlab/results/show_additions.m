function results = show_additions(cfg, motor, tests, figures)
%SHOW_ADDITIONS  Which extra terms make the bench model predict better?
%
%  Each term is added on its own to the friction fit. It is fitted on the "fit"
%  sweeps and scored on the "check" sweeps with a weight on, which were at a
%  different speed. A term only counts if it lowers the error on those.

    sweeps = tests([tests.type] == "sweep");
    fitted = sweeps([sweeps.use] == "fit");
    checks = sweeps([sweeps.use] == "check" & [sweeps.bolted] > 0);

    names = ["Nothing added"
             "Brush ripple, 6 per motor turn"
             "Gear ripple, 1 per motor turn"
             "Load friction that grows with speed"
             "Load friction that grows faster than load"
             "Different constant friction up and down"
             "Viscous friction refitted with the arm on"
             "All of them"];

    errors = zeros(numel(names), 2);

    for k = 1:numel(names)
        [A, y] = deal([]);

        for test = reshape(fitted, 1, [])
            [columns, friction] = terms(cfg, motor, test, names(k));

            A = [A; columns];                                           %#ok<AGROW>
            y = [y; friction];                                          %#ok<AGROW>
        end

        x = A\y;

        errors(k,1) = mean(arrayfun(@(t) score(cfg, motor, t, names(k), x), fitted));
        errors(k,2) = mean(arrayfun(@(t) score(cfg, motor, t, names(k), x), checks));
    end

    results = table(names, errors(:,1), errors(:,2), ...
        'VariableNames', {'added', 'fit_error_pct', 'check_error_pct'});

    disp(results)


    %% Figure

    color = palette();

    new_figure('Additions', [820 380]);
    new_panel(1, 1, 1)

    bars = barh(results.check_error_pct, 0.6, 'FaceColor', 'flat', 'EdgeColor', 'none');

    bars.CData    = repmat(color.grey, numel(names), 1);
    bars.CData(2,:) = color.cardinal;

    for k = 1:numel(names)
        text(results.check_error_pct(k) + 0.15, k, sprintf('%.1f', results.check_error_pct(k)))
    end

    xline(results.check_error_pct(1), '--', 'Color', color.charcoal)
    title('Only the brush ripple helped')
    xlabel('Current error on weights left out of the fit (% of peak)')
    yticks(1:numel(names))
    yticklabels(names)
    set(gca, 'YDir', 'reverse')
    xlim([0 14])

    save_figure(figures, "additions")
end


function [columns, friction] = terms(cfg, motor, test, name)
% Friction torque on one sweep, and everything allowed to explain it

    ok        = is_steady(test);
    speed     = test.speed(ok);
    direction = sign(speed);
    cruising  = median(abs(speed))*ones(size(speed));
    gravity   = gravity_load(cfg, test.angle(ok), test.bolted, test.hooked);
    load      = abs(gravity);
    up        = direction > 0;

    friction = direction.*(motor.K*test.current(ok) - gravity) - motor.b*cruising;
    columns  = [load.*up, load.*~up, ones(size(load))];

    turn   = test.fine_angle(ok);
    ripple = @(n) [cos(n*turn) sin(n*turn) direction.*cos(n*turn) direction.*sin(n*turn)];

    extra.brush = direction.*ripple(cfg.ripple_per_turn);
    extra.gear  = direction.*ripple(cfg.ripple_per_turn/6);
    extra.speed = load.*cruising;
    extra.power = load.^2;
    extra.sides = direction;
    extra.thick = cruising;

    switch name
        case "Brush ripple, 6 per motor turn",            columns = [columns extra.brush];
        case "Gear ripple, 1 per motor turn",             columns = [columns extra.gear];
        case "Load friction that grows with speed",       columns = [columns extra.speed];
        case "Load friction that grows faster than load", columns = [columns extra.power];
        case "Different constant friction up and down",   columns = [columns extra.sides];
        case "Viscous friction refitted with the arm on", columns = [columns extra.thick];
        case "All of them"
            columns = [columns extra.brush extra.gear extra.speed extra.power extra.sides extra.thick];
    end
end


function percent = score(cfg, motor, test, name, x)
% RMS current error, averaged over lifting and lowering, in % of the peak

    [columns, friction] = terms(cfg, motor, test, name);

    ok     = is_steady(test);
    missed = (friction - columns*x)/motor.K;
    up     = test.speed(ok) > 0;

    percent = 100*mean([rms(missed(up)) rms(missed(~up))])/max(abs(test.current(ok)));
end


function ok = is_steady(test)
% The same constant-speed part that show_prediction scores

    speed    = abs(test.speed);
    cruising = median(speed(speed > 0.5*max(speed)));

    ok = abs(speed - cruising) < 0.15*cruising ...
       & test.angle > deg2rad(20) ...
       & test.angle < deg2rad(135);
end
