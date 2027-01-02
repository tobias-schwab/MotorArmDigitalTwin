function send_model(nano, cfg, motor, bolted)
%SEND_MODEL  Give the Nano the fitted motor, for running swings.
%
%  bolted is the weight fixed to the arm [kg]. The controller allows for it,
%  but is never told about the weight it picks up. The order of the values
%  matches ModelValue in swing_control.h.

    arm     = cfg.arm;
    inertia = motor.Jr + arm.inertia + bolted*cfg.bolt_radius^2;
    load    = cfg.gravity*(arm.mass*arm.cg_radius + bolted*cfg.bolt_radius);

    values = [motor.R0 motor.K motor.Vd motor.Tc motor.b motor.mu_up motor.mu_dn ...
              inertia load cfg.move.speed cfg.reflex.fast cfg.reflex.settle_time ...
              motor.boost cfg.bench.press_ohms];

    for n = 1:numel(values)
        [~, info] = run_on_nano(nano, cfg, sprintf('model %d %.6g', n - 1, values(n)));
        assert(info.result == "ok", 'The Nano refused model value %d.', n - 1)
    end

    amps_per_count = cfg.bench.usb_volts/1023/cfg.sensor.readings/cfg.sensor.volts_per_amp;

    [~, info] = run_on_nano(nano, cfg, sprintf('model 99 %.6g', amps_per_count));
    assert(info.result == "ok", 'The Nano refused the current scale.')
end
