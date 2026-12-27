function state = plant_init(angle, temperature, hooked)
%PLANT_INIT  Simulated rig at rest.

    state.current     = 0;                      % [A]
    state.speed       = 0;                      % [rad/s]
    state.angle       = angle;                  % [rad]
    state.temperature = temperature;            % winding [C]
    state.hooked      = hooked;                 % weight on the hook [kg]
end
