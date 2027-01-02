#include "encoder.h"

static volatile long    count    = 0;
static volatile uint8_t previous = 0;
static bool             flipped  = false;


// Every edge of A or B moves the count by one. The table is indexed by the old
// and new states of both pins; impossible jumps count as zero.

static void onEdge()
{
    static const int8_t MOVE[16] = { 0, -1,  1,  0,
                                     1,  0,  0, -1,
                                    -1,  0,  0,  1,
                                     0,  1, -1,  0 };

    uint8_t now = (PIND >> 2) & 0x03;   // pin 2 = PD2, pin 3 = PD3

    count   += MOVE[(previous << 2) | now];
    previous = now;
}


void encoderBegin()
{
    pinMode(2, INPUT);                  // the encoder has its own pull-ups
    pinMode(3, INPUT);

    previous = (PIND >> 2) & 0x03;

    attachInterrupt(digitalPinToInterrupt(2), onEdge, CHANGE);
    attachInterrupt(digitalPinToInterrupt(3), onEdge, CHANGE);
}


long encoderCount()
{
    noInterrupts();
    long copy = count;
    interrupts();

    return flipped ? -copy : copy;
}


void encoderZero()
{
    noInterrupts();
    count = 0;
    interrupts();
}


void encoderFlip(bool flip)
{
    flipped = flip;
}
