function reflex = reflex_init(cfg, motor, bolted)
%REFLEX_INIT  Start the current-only controller on the lower stop.
%
%  It never works out the weight. It compares the current with what the model
%  expects for the empty arm, and turns the difference straight into voltage.

    reflex.cfg    = cfg;
    reflex.motor  = motor;
    reflex.bolted = bolted;

    reflex.angle    = cfg.angle.stops(1);       % from adding up the back-EMF speed
    reflex.expected = 0;                        % current the empty arm needs [A]
    reflex.current  = 0;                        % last reading [A]
    reflex.settled  = 0;                        % slow part of the correction [V]
end
