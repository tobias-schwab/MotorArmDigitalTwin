function [data, info] = run_on_nano(nano, cfg, command)
%RUN_ON_NANO  Send one command, collect its rows, and convert them to SI units.
%
%  "jog", "home", "stall", "noload", "step", "sweep" and "warm" POWER THE MOTOR.
%  Ctrl+C stops it. So does closing MATLAB or unplugging USB.

    flush(nano)
    writeline(nano, command)

    stop_early = onCleanup(@() writeline(nano, "x"));   % runs on Ctrl+C or an error

    info = struct('command', string(command), 'result', "");
    rows = strings(0, 1);
    text = "";

    last_sent  = tic;
    last_heard = tic;

    while info.result == ""

        % Tell the Nano we are still here

        if toc(last_sent) > 0.1
            write(nano, '.', 'char')
            last_sent = tic;
        end

        if nano.NumBytesAvailable == 0
            assert(toc(last_heard) < 10, 'The Nano went quiet.')
            pause(0.005)
            continue
        end

        last_heard = tic;

        % Keep whole lines, leave an unfinished one for next time

        text  = text + string(read(nano, nano.NumBytesAvailable, 'char'));
        lines = split(erase(text, char(13)), newline);
        text  = lines(end);
        lines = reshape(lines(1:end-1), [], 1);

        is_message = startsWith(lines, "#");
        rows       = [rows; lines(~is_message & lines ~= "")]; %#ok<AGROW>

        for line = lines(is_message)'
            info = read_message(info, line);
        end
    end

    cancel(stop_early)

    data = convert_rows(cfg, info, rows);

    if info.result ~= "ok"
        warning('"%s" %s', command, info.result)
    end
end


function info = read_message(info, line)
% "# name value" becomes info.name = value

    words = split(extractAfter(line, "# "));

    if words(1) == "end"
        info.result = join(words(2:end));
    elseif numel(words) == 2
        info.(words(1)) = str2double(words(2));
    end
end


function data = convert_rows(cfg, info, rows)

    names = {'t_s', 'V_cmd', 'i_A', 'enc_count'};

    if isempty(rows)
        data = array2table(zeros(0, 4), 'VariableNames', names);
        return
    end

    raw = double(split(rows, ","));
    raw = reshape(raw, numel(rows), []);

    gaps = diff(raw(:,1));

    if any(gaps ~= median(gaps))
        warning('%d rows are missing', sum(gaps ~= median(gaps)))
    end

    adc_to_amps = cfg.bench.usb_volts/1023/cfg.sensor.readings/cfg.sensor.volts_per_amp;

    pwm_steps = 16e6/cfg.bench.pwm_hz;          % duty that means fully on

    time    = (raw(:,1) - raw(1,1))*cfg.time_step;
    voltage = raw(:,2)/pwm_steps*cfg.bench.supply_volts;
    current = (raw(:,3) - info.zero)*adc_to_amps;

    data = table(time, voltage, current, raw(:,4), 'VariableNames', names);

    if width(raw) == 7                          % swings send three more columns
        phases = ["press"; "lift"; "hold"; "lower"];

        data.phase     = phases(raw(:,5) + 1);
        data.V_before  = raw(:,6)/1000;         % before the correction [V]
        data.est_angle = raw(:,7)/1000;         % the controller's own estimate [rad]
    end
end
