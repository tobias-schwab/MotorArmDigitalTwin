#include "swing_control.h"
#include "learning.h"

static const float STEP        = 0.005;
static const float PRESS_VOLTS = -1.2;

static float    p[MODEL_SIZE];
static uint16_t received = 0;

static Mode  mode;
static float startAngle, angle;
static float current, expected, settled, emptyArm, target;

// Resistance, read again every time the arm presses on the stop

static const int PRESS_SETTLE = 30;     // steps to skip while the arm comes to rest

static float warmth    = 1;
static float pressOhms = 0;
static bool  readOnce  = false;
static int   pressSteps;
static float pressVolts, pressAmps;


bool modelSet(int number, float value)
{
    if (number < 0 || number >= MODEL_SIZE) return false;

    p[number] = value;
    received |= 1 << number;

    return true;
}


static bool between(float value, float low, float high)
{
    return value >= low && value <= high;
}


// Every value must have arrived and be possible for a motor of this size

bool modelComplete()
{
    return received == (1 << MODEL_SIZE) - 1
        && between(p[R0],       5, 20)
        && between(p[K],      0.5, 1.5)
        && between(p[VD],    -0.5, 0.5)
        && between(p[TC],       0, 0.1)
        && between(p[B],        0, 0.05)
        && between(p[MU_UP],    0, 1.5)
        && between(p[MU_DN],    0, 1.5)
        && between(p[INERTIA],  0, 0.01)
        && between(p[LOAD],     0, 0.1)
        && between(p[SPEED],  0.3, 3.7)
        && between(p[FAST],     0, 1)
        && between(p[SETTLE], 0.01, 1)
        && between(p[BOOST],     0, 0.3)
        && between(p[PRESS_R],   5, 20);
}


float modelValue(ModelValue number)
{
    return p[number];
}


// Voltage lost in the winding and the brushes. MATLAB uses tanh(i / 10 mA).
// A straight line between the same limits is close enough and much faster.

static float lostTo(float amps)
{
    float sign = amps / 0.01;

    return p[R0] * warmth * amps + p[VD] * constrain(sign, -1, 1);
}


// The driver makes every pulse a little long, which adds voltage in whichever
// direction it is pushing. Same as matlab/model/driver_boost.m

static float boost(float volts)
{
    float part = volts / 0.2;

    return p[BOOST] * constrain(part, -1, 1);
}


// Current the arm needs without the added weight

static float expectedCurrent(float speed, float accel)
{
    float gravity  = p[LOAD] * sin(angle);
    float friction = 0;

    if (speed != 0) {
        float direction = speed > 0 ? 1 : -1;
        float mu        = direction * gravity > 0 ? p[MU_UP] : p[MU_DN];

        friction = direction * (p[TC] + p[B]*fabs(speed) + mu*fabs(gravity));
    }

    return (p[INERTIA]*accel + gravity + friction) / p[K];
}


void controlBegin(Mode chosen, float start)
{
    mode       = chosen;
    startAngle = start;
    angle      = start;
    current    = expected = settled = emptyArm = 0;

    warmth     = 1;
    readOnce   = false;
    pressSteps = 0;
    pressVolts = pressAmps = 0;
}


// At the end of a press: the arm is still, so voltage / current is resistance.
// A warm motor reads higher. The first reading is used as it is, later ones are
// averaged with what was known before.

static void readResistance()
{
    int used = pressSteps - PRESS_SETTLE;

    if (used >= 20 && pressAmps < 0) {
        pressOhms = pressVolts / pressAmps;

        float ratio = constrain(pressOhms / p[PRESS_R], 0.9, 1.3);

        if (mode >= SELF_CORRECTING) {
            warmth = readOnce ? (warmth + ratio) / 2 : ratio;
        }

        readOnce = true;
    }

    pressSteps = 0;
    pressVolts = pressAmps = 0;
}


float controlVoltage(Phase phase, float speed, float accel)
{
    if (phase == PRESS) {
        settled = 0;

        if (mode == LEARNING) learningUpdate(p[K]);     // a little every step

        return emptyArm = PRESS_VOLTS;
    }

    if (phase == HOLD) {
        settled = 0;
        return emptyArm = lostTo(p[LOAD] * sin(angle) / p[K]);
    }

    if (pressSteps > 0) readResistance();

    float change = lostTo(current) - lostTo(expected);

    settled += STEP / p[SETTLE] * (change - settled);

    if (mode == PLAIN_IR) {
        expected = 0;
        emptyArm = p[K] * speed;
    }
    else {
        expected = expectedCurrent(speed, accel);
        emptyArm = lostTo(expected) + p[K] * speed;
    }

    emptyArm -= boost(emptyArm);

    if (mode == IGNORE) return emptyArm;

    float correction = p[FAST]*change + (1 - p[FAST])*settled;

    // A weight can only pull the arm down, so lowering never needs much extra
    // push. Without this limit, touching the stop early makes the current rise,
    // which raises the voltage, which raises the current.

    if (phase == LOWER && correction < -0.3) correction = -0.3;

    target = speed;

    if (mode == LEARNING && phase == LIFT) {
        correction += learningPush(angle, speed);
    }

    return emptyArm + correction;
}


void controlUpdate(Phase phase, float volts, float amps)
{
    if (phase == PRESS) {
        angle   = startAngle;               // the stop is a known angle
        current = expected = 0;

        if (++pressSteps > PRESS_SETTLE) {
            pressVolts += volts + boost(volts);
            pressAmps  += amps;
        }
    }
    else if (phase == HOLD) {
        current = expected = 0;
    }
    else {
        float speed = (volts + boost(volts) - lostTo(amps)) / p[K];     // from the back-EMF

        angle  += STEP * speed;
        angle   = constrain(angle, 0.1745, 2.618);          // between the stops
        current = amps;

        if (mode == LEARNING && phase == LIFT) {
            learningNote(angle, target - speed);
        }
    }
}


float controlAngle()    { return angle;    }
float controlEmptyArm() { return emptyArm; }

float controlPressOhms() { return pressOhms; }
float controlWarmth()    { return warmth;    }

void controlForget()      { learningForget();      }
int  controlLearnedPeak() { return learningPeak(); }
