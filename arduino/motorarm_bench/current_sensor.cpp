#include "current_sensor.h"


void sensorBegin()
{
    analogReference(DEFAULT);
    readCurrentSum();
}


// The current ripples up and down once per PWM pulse. Readings 156 us apart land
// on 8 evenly spaced points of that ripple, at 4 kHz and at 20 kHz, so their
// average is the true average.

int readCurrentSum()
{
    int           sum   = 0;
    unsigned long start = micros();

    for (uint8_t n = 0; n < READINGS; n++) {
        while (micros() - start < n * 625UL / 4) {}
        sum += analogRead(A0);
    }

    return sum;
}


float averageCurrentSum()
{
    long total = 0;

    for (uint8_t n = 0; n < 32; n++) {
        total += readCurrentSum();
    }

    return total / 32.0;
}


// The ADC measures everything as a fraction of the 5 V rail. Measuring a fixed
// voltage the same way shows what the rail really is.

float readBandgap()
{
    ADMUX = _BV(REFS0) | 0x0E;
    delay(10);                          // let the reference settle

    long total = 0;

    for (uint8_t n = 0; n < 64; n++) {
        ADCSRA |= _BV(ADSC);
        while (ADCSRA & _BV(ADSC)) {}
        total += ADC;
    }

    analogRead(A0);                     // switch back to the current sensor
    delay(2);

    return total / 64.0;
}
