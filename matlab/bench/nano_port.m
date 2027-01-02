function port = nano_port()
%NANO_PORT  Find the Nano's serial port. Its name changes with the USB socket.

    ports = serialportlist("all");
    found = ports(startsWith(ports, "/dev/cu.usbserial"));

    assert(~isempty(found), 'No Nano found. Check the USB cable.')
    assert(isscalar(found), 'More than one USB serial device: %s', strjoin(found, ', '))

    port = found;
end
