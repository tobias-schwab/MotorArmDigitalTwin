function motor = fit_commutation(cfg, motor, tests)
%FIT_COMMUTATION  Fit the brush ripple left over after the smooth model.
%
%  Uses only the sweeps marked "fit". Run it after fit_motor, on real data.

    sweeps = tests([tests.type] == "sweep" & [tests.use] == "fit");

    A = [];
    y = [];

    for test = reshape(sweeps, 1, [])
        speed    = abs(test.speed);
        cruising = median(speed(speed > 0.5*max(speed)));

        steady = abs(speed - cruising) < 0.15*cruising ...
               & test.angle > deg2rad(20) ...
               & test.angle < deg2rad(135);

        direction = sign(test.speed(steady));
        phase     = cfg.ripple_per_turn*test.fine_angle(steady);

        smooth = predict_drive(cfg, motor, test.angle(steady), direction*cruising, 0, ...
                               test.bolted, test.hooked, test.start_temp);

        A = [A; cos(phase) sin(phase) direction.*cos(phase) direction.*sin(phase)]; %#ok<AGROW>
        y = [y; test.current(steady) - smooth];                                     %#ok<AGROW>
    end

    motor.commutation = (A\y)';
end
