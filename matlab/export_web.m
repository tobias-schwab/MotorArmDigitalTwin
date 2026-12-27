function export_web()
%EXPORT_WEB  Save simulated swings for the web explorer in docs/index.html.
%
%  A browser cannot run MATLAB, so this simulates every combination of weight,
%  stand and control method once and writes them to docs/swings.js.
%
%  Run it again after changing the model, once main_motorarm has fitted the motor.

    addpath(genpath(fileparts(mfilename('fullpath'))))

    cfg   = motorarm_config();
    motor = load(fullfile(cfg.root, 'data', 'fit_sim.mat')).motor;
    rig   = hidden_motor();


    %% What to simulate

    weights = [0 5 10 15 20 24 30 35 40 46 50 55 60];       % [g]
    stands  = round(rad2deg(cfg.angle.stands));             % [deg]
    methods = ["reflex" "twin" "ignore"];

    web.weights = weights;
    web.stands  = stands;
    web.methods = methods;
    web.every   = 2;                                        % keep every 2nd time step


    %% Simulate

    packed = int16([]);
    n      = 0;

    for method = methods
        for stand = stands
            for weight = weights
                run = run_swings(cfg, motor, rig, mode=method, ...
                    stand=deg2rad(stand), waiting=1e-3*weight, seed=11);

                n             = n + 1;
                web.scores(n) = summarize(cfg, run);
                packed        = [packed; pack(cfg, motor, run, web.every)]; %#ok<AGROW>
            end
        end
    end


    %% Describe the layout, which is the same for every swing

    swing = run(run.phase ~= "press", :);
    swing = swing(1:web.every:end, :);

    web.columns = ["angle" "speed" "current" "voltage" "added" "estimate" "hooked"];
    web.scale   = column_scale();
    web.rows    = height(swing);
    web.step    = web.every*cfg.time_step;
    web.lift    = nnz(swing.phase == "lift");
    web.hold    = nnz(swing.phase == "hold");

    web.outlines = jsondecode(fileread(fullfile(cfg.root, 'cad', 'outlines.json')));
    web.data     = matlab.net.base64encode(typecast(packed, 'uint8'));


    %% Write

    file = fopen(fullfile(cfg.root, 'docs', 'swings.js'), 'w');
    fprintf(file, 'window.SWINGS = %s;\n', jsonencode(web));
    fclose(file);

    fprintf('%d swings saved in docs/swings.js\n', n)
end


function scale = column_scale()
% Values are multiplied by these and stored as whole numbers.

    scale = [100 10 10 1000 1000 10 1];
end


function values = pack(cfg, motor, run, every)
% One swing as a single column of whole numbers, one time step after another.

    run = run(run.phase ~= "press", :);
    run = run(1:every:end, :);

    columns = [rad2deg(run.angle)   rad2deg(run.speed) 1e3*run.current ...
               run.voltage          added_voltage(cfg, motor, run) ...
               1e3*run.twin_hooked  double(run.hooked > 0)];

    values = int16(round(columns.*column_scale()))';
    values = values(:);
end


function added = added_voltage(cfg, motor, run)
% Voltage beyond what the model gives the arm with no added weight.

    accel = [diff(run.target_speed); 0]./mean(diff(run.time));

    [~, unloaded] = predict_drive(cfg, motor, run.angle, run.target_speed, accel, ...
                                  cfg.weight.bolted, 0);

    added                    = run.voltage - unloaded;
    added(run.phase == "hold") = 0;
end


function score = summarize(cfg, run)

    result = swing_metrics(cfg, run);

    score.pickup      = round(result.pickup_change);
    score.pickup_time = result.pickup_time;
    score.drop        = round(result.drop_change);
    score.drop_time   = result.drop_time;
end
