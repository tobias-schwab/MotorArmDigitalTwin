function nano = connect_nano(cfg)
%CONNECT_NANO  Open the serial port and send the Nano its settings.
%
%  Opening the port resets the Nano, and its pins float while it restarts.
%  Keep the motor clear, connect once, and reuse the result.

    nano = serialport(nano_port(), 115200, 'Timeout', 5);
    configureTerminator(nano, 'LF')

    hello = "";

    while ~startsWith(hello, "# ready")
        hello = strip(readline(nano));
        assert(~isempty(hello) && ~ismissing(hello), 'The bench sketch did not start. Upload it first.')
    end

    settings = [ ...
        "set supply " + round(1000*cfg.bench.supply_volts)
        "set counts " + cfg.encoder_counts
        "set pwm "    + cfg.bench.pwm_hz
        "set flip "   + double(cfg.bench.lifting_counts_down) ];

    for line = settings'
        run_on_nano(nano, cfg, line);
    end
end
