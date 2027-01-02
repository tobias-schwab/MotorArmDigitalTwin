function reflex = learn_from_lift(reflex)
%LEARN_FROM_LIFT  Use the last lift to do better on the next one.
%
%  During a lift the controller notes how far its speed was off at every degree.
%  Afterward it turns that into extra voltage for the same place next time. It
%  never needs to know why the arm slowed down, so it also covers effects that
%  are missing from the model, like a weight bouncing on the hook.

    seen = reflex.visits > 0;

    missed       = zeros(size(reflex.memory));
    missed(seen) = reflex.missed(seen)./reflex.visits(seen);

    missed = movmean(missed, 3);                % smooths the brush ripple

    learned = reflex.memory + reflex.cfg.learn.rate*reflex.motor.K*missed;
    limit   = reflex.cfg.learn.max_volts;

    reflex.memory = min(max(learned, -limit), limit);
    reflex.missed = zeros(size(reflex.memory));
    reflex.visits = zeros(size(reflex.memory));
end
