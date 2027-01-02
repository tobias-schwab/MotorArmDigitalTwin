// MotorArm bench tests
//
// Runs on the Arduino Nano. Waits for a command from MATLAB, runs one test,
// and sends back a row of measurements every 5 ms.
//
// The motor stays off until a command asks for it, and stops when:
//   - any character other than '.' arrives
//   - MATLAB goes quiet for half a second
//   - the arm leaves its allowed range, or the motor is stuck
//
// Positive voltage, current and counts all mean lifting.

#include "motor_drive.h"
#include "current_sensor.h"
#include "encoder.h"
#include "bench_tests.h"


void setup()
{
    motorBegin();                       // first, so the driver inputs stop floating

    Serial.begin(115200);

    sensorBegin();
    encoderBegin();

    Serial.println(F("# ready motorarm_bench 8"));
}


void loop()
{
    static char    line[40];
    static uint8_t length = 0;

    while (Serial.available()) {
        char c = Serial.read();

        // Between commands, '.' only means "still here". Inside one it is a
        // decimal point.

        if (c == '\r' || (c == '.' && length == 0)) {
            continue;
        }

        if (c == '\n') {
            line[length] = '\0';
            length = 0;
            runCommand(line);
        }
        else if (length < sizeof(line) - 1) {
            line[length++] = c;
        }
    }
}
