function twin = twin_init(cfg, motor, bolted, temperature)
%TWIN_INIT  Start the encoderless twin with the arm resting on the lower stop.
%
%  bolted: weight fixed to the arm, known in advance. The weight on the hook
%  is what the twin estimates.

    twin.cfg    = cfg;
    twin.motor  = motor;
    twin.bolted = bolted;

    % What the twin believes: [angle; speed; hook weight], and how sure it is
    twin.state = [cfg.angle.stops(1); 0; 0];
    twin.P     = diag([deg2rad(0.5) 0.05 0.002].^2);

    twin.temperature = temperature;             % winding [C]
    twin.trusted     = 0;                       % hook weight used for the voltage [kg]

    % Detecting a sudden weight change
    twin.time       = 0;
    twin.evidence   = [0 0];
    twin.wait_until = 0;
    twin.last_event = NaN;

    % Pressing on the lower stop
    twin.press_count   = 0;
    twin.press_current = 0;
    twin.homed         = false;
end
