%% MotorArmDigitalTwin
%
%  Run this file from start to finish. Each section answers one question:
%
%    1  What did the bench tests measure?
%    2  What motor explains those measurements?
%    3  Can the twin predict current and voltage for weights it has not seen?
%    4  Can it sense added weight and hold its speed?
%    5  Can it hold its speed from the change in current alone?
%    6  How wrong can the fitted motor be before it matters?
%    7  Does it keep track of the arm without the encoder?
%
%  Set DATA to "real" once your own tests are in data/real (see README.md).

clear
close all
clc

DATA = "sim";                       % "sim" or "real"


%% Setup

addpath(genpath(fileparts(mfilename('fullpath'))))

cfg         = motorarm_config();
data_folder = fullfile(cfg.root, 'data', DATA);
figures     = fullfile(cfg.root, 'docs', 'figures');

if DATA == "real"
    figures = fullfile(figures, 'real');      % keep the simulated figures
end

if ~isfolder(figures)
    mkdir(figures)
end

fprintf('Arm mass properties: %s (%.1f g, centre of mass at %.1f mm)\n', ...
    cfg.arm.source, 1e3*cfg.arm.mass, 1e3*cfg.arm.cg_radius)


%% 1  Load the bench tests

if DATA == "sim"
    make_sim_tests(cfg, data_folder)
end

tests = load_tests(cfg, data_folder);


%% 2  Fit the motor

motor = fit_motor(cfg, tests, RealDriver = (DATA == "real"));

if DATA == "real"
    motor = fit_commutation(cfg, motor, tests);
end

save(fullfile(cfg.root, 'data', "fit_" + DATA + ".mat"), 'motor')

fprintf('\nFITTED MOTOR\n')
disp(motor)


%% 3  Ability 1: predict current and voltage

show_prediction(cfg, motor, tests, figures)

if DATA == "real"
    show_real_swings(cfg, motor, figures)

    fprintf('The sections below are simulated, so with real data this script stops here.\n')
    return
end


%% 4  Abilities 2 and 3: sense added weight, then hold speed

rig = hidden_motor();               % the simulated "real" motor

show_pickup(cfg, motor, rig, figures)
show_stands(cfg, motor, rig, figures)
show_sensitivity(cfg, motor, figures)


%% 5  Ability 4: set the voltage from the change in current, not the weight

show_reflex(cfg, motor, rig, figures)


%% 6  Stress test: what if the fitted motor is wrong?

show_stress_test(cfg, motor, rig, figures)


%% 7  Also: the encoder is only a check, so the arm runs without it

show_encoderless(cfg, motor, rig, figures)

fprintf('Figures saved in %s\n', figures)
