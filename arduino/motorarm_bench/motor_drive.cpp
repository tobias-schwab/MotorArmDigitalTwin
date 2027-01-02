#include "motor_drive.h"
#include <avr/wdt.h>

// Pin 9  = PB1 = OC1A = driver RPWM, positive voltage
// Pin 10 = PB2 = OC1B = driver LPWM, negative voltage

static int supply = 0;
static int steps  = 4000;               // 16 MHz / 4 kHz


void motorOff()
{
    // Disconnect both pins from the timer. A compare value of 0 would still
    // give a short spike every period.

    TCCR1A &= ~(_BV(COM1A1) | _BV(COM1B1));
    PORTB  &= ~(_BV(PB1) | _BV(PB2));
}


void motorBegin()
{
    PORTB &= ~(_BV(PB1) | _BV(PB2));
    DDRB  |=   _BV(PB1) | _BV(PB2);

    // Timer1 mode 14: fast PWM that counts to ICR1, no prescaler

    TCCR1A = _BV(WGM11);
    TCCR1B = _BV(WGM13) | _BV(WGM12) | _BV(CS10);
    ICR1   = steps - 1;

    // Backup in case the program hangs: the watchdog calls the interrupt
    // below. It is not allowed to reset the Nano, because the pins float
    // during a reset.

    cli();
    wdt_reset();
    MCUSR  &= ~_BV(WDRF);
    WDTCSR  = _BV(WDCE) | _BV(WDE);
    WDTCSR  = _BV(WDIE) | _BV(WDP1) | _BV(WDP0);        // about 125 ms
    sei();
}


ISR(WDT_vect)
{
    motorOff();
}


void motorTimerAlive()
{
    wdt_reset();
}


void setPwmFrequency(long hertz)
{
    motorOff();

    steps = F_CPU / hertz;
    ICR1  = steps - 1;
    TCNT1 = 0;                          // or the timer could count past the new top
}


int pwmSteps()
{
    return steps;
}


void setSupplyMillivolts(int value)
{
    supply = value;
}


int supplyMillivolts()
{
    return supply;
}


int setMotorMillivolts(int wanted)
{
    if (supply <= 0) {
        motorOff();
        return 0;
    }

    long duty = lround((float)wanted * steps / supply);

    duty = constrain(duty, -steps, steps);

    if (duty == 0) {
        motorOff();
    }
    else if (duty > 0) {
        TCCR1A &= ~_BV(COM1B1);         // other side low first
        OCR1A   = duty - 1;
        TCCR1A |= _BV(COM1A1);
    }
    else {
        TCCR1A &= ~_BV(COM1A1);
        OCR1B   = -duty - 1;
        TCCR1A |= _BV(COM1B1);
    }

    return duty;
}
