function upload_sketch(port, hex_file)
%UPLOAD_SKETCH  Put a compiled sketch on the Nano without the Arduino IDE.
%
%  Talks to the Nano's bootloader over the USB serial port (STK500 protocol),
%  then reads everything back to check it.
%
%  UNPLUG THE 12 V ADAPTER FIRST. The Nano's pins float while it resets, so
%  the motor could twitch.

    program = read_hex(hex_file);
    device  = [];

    for baud = [115200 57600]                   % new and old bootloaders
        device = open_bootloader(port, baud);

        if ~isempty(device)
            fprintf('Bootloader answered at %d baud\n', baud)
            break
        end
    end

    assert(~isempty(device), 'No answer from the Nano. Is another program using the port?')

    signature = ask(device, 0x75, 3);
    assert(isequal(signature, [0x1E 0x95 0x0F]), 'This is not an ATmega328P.')

    ask(device, 0x50, 0);                       % start programming

    page  = 128;                                % bytes written at a time
    pages = reshape(program, page, [])';

    for n = 1:height(pages)
        set_address(device, n, page)
        ask(device, [0x64 0 page 'F' pages(n,:)], 0);
    end

    for n = 1:height(pages)
        set_address(device, n, page)
        stored = ask(device, [0x74 0 page 'F'], page);

        assert(isequal(stored, pages(n,:)), 'Check failed on page %d. Upload again.', n)
    end

    ask(device, 0x51, 0);                       % leave the bootloader, start the sketch

    fprintf('Uploaded and checked %d bytes\n', numel(program))
end


function device = open_bootloader(port, baud)
% Reset the Nano and say hello. Returns [] if nothing answers.

    device = serialport(port, baud, 'Timeout', 0.3);

    setDTR(device, false)
    setRTS(device, false)
    pause(0.25)
    setDTR(device, true)                        % this edge resets the Nano
    setRTS(device, true)
    pause(0.1)

    quiet = warning('off', 'serialport:serialport:ReadWarning');
    tidy  = onCleanup(@() warning(quiet));

    for attempt = 1:8
        flush(device)
        write(device, [0x30 0x20], 'uint8')
        reply = read(device, 2, 'uint8');

        if isequal(reply, [0x14 0x10])
            pause(0.05)
            flush(device)
            device.Timeout = 2;
            return
        end
    end

    device = [];
end


function reply = ask(device, message, n_bytes)
% Send one command and return the bytes between "in sync" and "ok".

    write(device, [uint8(message) 0x20], 'uint8')
    answer = read(device, n_bytes + 2, 'uint8');

    assert(numel(answer) == n_bytes + 2 && answer(1) == 0x14 && answer(end) == 0x10, ...
        'The bootloader stopped answering. Upload again.')

    reply = answer(2:end-1);
end


function set_address(device, n, page)
% Addresses count 2-byte words.

    word = (n - 1)*page/2;

    ask(device, [0x55 mod(word, 256) floor(word/256)], 0);
end


function program = read_hex(file)
% Read an Intel HEX file into bytes, filled up to whole 128-byte pages.

    program = [];

    for line = reshape(readlines(file, 'EmptyLineRule', 'skip'), 1, [])
        text  = char(line);
        bytes = hex2dec(reshape(text(2:end), 2, [])')';

        assert(mod(sum(bytes), 256) == 0, 'The hex file is damaged.')

        if bytes(4) == 0                        % 0 = data, 1 = end of file
            address = 256*bytes(2) + bytes(3);
            program(address + (1:bytes(1))) = bytes(5:end-1); %#ok<AGROW>
        end
    end

    unused = mod(-numel(program), 128);
    program = uint8([program 255*ones(1, unused)]);
end
