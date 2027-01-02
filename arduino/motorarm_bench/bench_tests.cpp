#include "bench_tests.h"
#include "motor_drive.h"
#include "current_sensor.h"
#include "encoder.h"
#include "swing_control.h"


// Timing

const unsigned long STEP_US   = 5000;       // one row every 5 ms
const unsigned long SAMPLE_US = 2800;       // read the sensors late in the step
const int           PER_SECOND = 200;       // steps in a second

// Safety limits

const int           STUCK_MV      = 2600;   // never stall the motor above this
const unsigned long STUCK_MS      = 100;
const unsigned long CONTACT_MS    = 500;    // longest silence from MATLAB
const unsigned long OVERLOAD_MS   = 500;    // longest time at the sensor's limit
const int           OVERLOAD_SUM  = 3600;   // about 0.44 A away from zero
const float         MAX_LAG       = 0.35;   // rad behind the target
const float         MAX_SWING_VOLTS = 8;

// The arm. Angles are in degrees from straight down.

const int   PRESS_MV    = -1200;            // gentle push into the lower stop
const float LOWER_STOP  = 10;
const float SWEEP_START = 15;
const float SWEEP_END   = 140;
const float HIGHEST     = 145;              // the upper stop is at 150
const float RAMP_TIME   = 0.25;             // s to reach full speed

// Settings MATLAB sends

static int countsPerTurn = 0;

// State of the current run

static unsigned long nextStep, lastContact, lastMove, lastNormal;
static long          lastCount, lowestCount, highestCount;
static float         zeroSum;
static long          stepNumber;
static int           rowEvery;              // 0 = send nothing
static int           lateSteps;
static const __FlashStringHelper *stopReason;

// The last step, kept so the swing controller can use it

static int  lastDuty, lastSum;

// Extra columns during a swing

static bool  swinging = false;
static Phase loggedPhase;
static int   loggedEmptyArm;               // mV
static int   loggedAngle;                  // mrad


// ---------------------------------------------------------------- one step

static void startRun()
{
    motorOff();

    zeroSum      = averageCurrentSum();
    stepNumber   = 0;
    rowEvery     = 1;
    lateSteps    = 0;
    stopReason   = NULL;

    lowestCount  = -2000000000L;            // no limits unless a test sets them
    highestCount =  2000000000L;

    lastCount    = encoderCount();
    lastContact  = lastMove = lastNormal = millis();

    Serial.print(F("# zero "));
    Serial.println(zeroSum, 3);

    nextStep = micros();
}


static void endRun()
{
    motorOff();

    Serial.print(F("# late "));
    Serial.println(lateSteps);

    if (stopReason) {
        Serial.print(F("# end stopped: "));
        Serial.println(stopReason);
    }
    else {
        Serial.println(F("# end ok"));
    }
}


static void checkSafety(int millivolts, int sum, long count)
{
    unsigned long now = millis();

    while (Serial.available()) {
        char c = Serial.read();

        if (c == '.') {
            lastContact = now;
        }
        else if (c != '\r' && c != '\n') {
            stopReason = F("told to stop");
        }
    }

    if (count != lastCount || abs(millivolts) <= STUCK_MV) {
        lastMove = now;
    }

    if (abs(sum - zeroSum) < OVERLOAD_SUM) {
        lastNormal = now;
    }

    lastCount = count;

    if (now - lastContact > CONTACT_MS)   stopReason = F("lost contact with MATLAB");
    if (now - lastMove    > STUCK_MS)     stopReason = F("motor is stuck");
    if (now - lastNormal  > OVERLOAD_MS)  stopReason = F("current too high");
    if (count < lowestCount)              stopReason = F("arm too low");
    if (count > highestCount)             stopReason = F("arm too high");
}


static void sendRow(int duty, int sum, long count)
{
    Serial.print(stepNumber);
    Serial.print(',');
    Serial.print(duty);
    Serial.print(',');
    Serial.print(sum);
    Serial.print(',');
    Serial.print(count);

    if (swinging) {
        Serial.print(',');
        Serial.print(loggedPhase);
        Serial.print(',');
        Serial.print(loggedEmptyArm);
        Serial.print(',');
        Serial.print(loggedAngle);
    }

    Serial.println();
}


// Apply a voltage for one 5 ms step and measure. Returns false once stopped.

static bool runStep(int millivolts)
{
    if (stopReason) {
        motorOff();
        return false;
    }

    if ((long)(micros() - nextStep) > 500) {
        lateSteps++;
        nextStep = micros();
    }

    while ((long)(micros() - nextStep) < 0) {}

    int duty = setMotorMillivolts(millivolts);

    // In a swing the time after measuring is needed to work out the next
    // voltage, so the previous row is sent here instead.

    static long lastRowCount;

    if (swinging && rowEvery > 0) {
        if (stepNumber > 0) sendRow(lastDuty, lastSum, lastRowCount);
        stepNumber++;
    }

    while ((long)(micros() - nextStep) < (long)SAMPLE_US) {}

    int  sum   = readCurrentSum();
    long count = encoderCount();

    lastDuty     = duty;
    lastSum      = sum;
    lastRowCount = count;

    if (rowEvery > 0 && !swinging) {
        if (stepNumber % rowEvery == 0) {
            sendRow(duty, sum, count);
        }
        stepNumber++;
    }

    checkSafety(millivolts, sum, count);

    motorTimerAlive();
    nextStep += STEP_US;

    if (stopReason) {
        motorOff();
        return false;
    }

    return true;
}


static bool hold(int millivolts, long milliseconds)
{
    for (long n = milliseconds / 5; n > 0; n--) {
        if (!runStep(millivolts)) {
            return false;
        }
    }

    return true;
}


// ------------------------------------------------------------ moving the arm

// Press down until the arm has stopped moving for 0.3 s, then call it zero.
// The old count is printed: after a sweep it shows any counts that were missed.

static bool goHome()
{
    int  still = 0;
    long count = encoderCount();

    rowEvery = 0;

    for (int n = 0; n < 6*PER_SECOND; n++) {
        if (!runStep(PRESS_MV)) {
            return false;
        }

        if (abs(encoderCount() - count) > 1) {
            count = encoderCount();
            still = 0;
        }
        else if (++still == 60) {
            Serial.print(F("# home_count "));
            Serial.println(encoderCount());
            encoderZero();
            lastCount = 0;
            return true;
        }
    }

    stopReason = F("never reached the lower stop");
    return false;
}


static float armAngle()                     // rad from straight down
{
    return radians(LOWER_STOP) + encoderCount() * TWO_PI / countsPerTurn;
}


static long countsAt(float degrees)
{
    return (degrees - LOWER_STOP) / 360 * countsPerTurn;
}


// Follow one move: speed up, cruise, slow down. Same feedback as the simulated
// tests: back-EMF guess + 25 x lag + 60 x (lag added up over time).

static float gain;
static float accumulated;

static bool followStep(float targetAngle, float targetSpeed)
{
    float lag = targetAngle - armAngle();

    if (fabs(lag) > MAX_LAG) {
        stopReason = F("arm fell behind its target");
        motorOff();
        return false;
    }

    accumulated += gain * 60 * lag * 0.005;

    float volts = 0.83*targetSpeed + gain*25*lag + accumulated;

    return runStep(constrain(lround(1000*volts), -9000, 9000));
}


static bool moveArm(float fromDegrees, float toDegrees, float degreesPerSecond)
{
    float from      = radians(fromDegrees);
    float distance  = radians(fabs(toDegrees - fromDegrees));
    float direction = toDegrees > fromDegrees ? 1 : -1;
    float speed     = radians(degreesPerSecond);
    float ramp      = min(RAMP_TIME, distance / speed);
    float duration  = distance / speed + ramp;
    float accel     = speed / ramp;

    int steps = duration * PER_SECOND;

    for (int k = 0; k <= steps; k++) {
        float t    = k * 0.005;
        float left = duration - t;
        float travelled, now;

        if (t < ramp) {
            now       = accel * t;
            travelled = now * t / 2;
        }
        else if (left < ramp) {
            now       = accel * left;
            travelled = distance - now * left / 2;
        }
        else {
            now       = speed;
            travelled = speed * (t - ramp / 2);
        }

        if (!followStep(from + direction*travelled, direction*now)) {
            return false;
        }
    }

    return true;
}


static bool waitAt(float degrees, int milliseconds)
{
    for (int n = milliseconds / 5; n > 0; n--) {
        if (!followStep(radians(degrees), 0)) {
            return false;
        }
    }

    return true;
}


// ------------------------------------------------------------------ the tests

static void runStall()
{
    const int VOLTAGES[] = { -600, -1000, -1500, -2000, -2500 };

    if (!goHome()) return;

    lowestCount  = -countsAt(17);           // about 7 degrees either way
    highestCount =  countsAt(17);
    rowEvery     = 1;

    for (int millivolts : VOLTAGES) {
        if (!hold(millivolts, 800)) return;
    }
}


static void runNoLoad()
{
    for (int direction = 1; direction >= -1; direction -= 2) {
        for (int volts = 2; volts <= 12; volts += 2) {
            if (!hold(direction * volts * 1000, 1000)) return;
        }
    }
}


static void runRamps()
{
    for (int ramp = 0; ramp < 10; ramp++) {
        if (!hold(0, 300)) return;

        for (int k = 1; k <= 60; k++) {     // 0.1 to 6 V
            if (!runStep(100 * k)) return;
        }

        if (!hold(6000, 150)) return;
    }
}


// Several lifts in one run show whether something happens on every lift, or
// only on the first one after pressing on the stop.

static void runSweep(float speed, float gainPercent, int lifts)
{
    if (!goHome()) return;

    lowestCount  = -countsAt(13);
    highestCount =  countsAt(HIGHEST);
    gain         = gainPercent / 100;
    accumulated  = 0;

    // Move slowly to the start without recording it

    if (!moveArm(LOWER_STOP, SWEEP_START, 20)) return;
    if (!waitAt(SWEEP_START, 300))             return;

    rowEvery = 1;

    for (int n = 0; n < lifts; n++) {
        if (n > 0 && !waitAt(SWEEP_START, 300))      return;

        if (!moveArm(SWEEP_START, SWEEP_END, speed)) return;
        if (!waitAt(SWEEP_END, 300))                 return;
        if (!moveArm(SWEEP_END, SWEEP_START, speed)) return;
    }

    goHome();
}


static void runWarm(int seconds)
{
    if (!goHome()) return;

    lowestCount  = -countsAt(17);
    highestCount =  countsAt(17);
    rowEvery     = PER_SECOND;              // one row a second

    hold(-2500, 1000L * seconds);
}


// Lift to the top, then press on the UPPER stop, rising slowly to the given
// voltage. This loads the hub the same way as lifting a heavy weight.

static void runUpperPress(int millivolts)
{
    if (!goHome()) return;

    gain        = 1;
    accumulated = 0;

    lowestCount  = -countsAt(13);
    highestCount =  countsAt(158);

    if (!moveArm(LOWER_STOP, SWEEP_END, 40)) return;

    rowEvery = 1;

    if (!hold(1000, 1000))                   return;    // gently onto the stop

    for (int n = 0; n < 2*PER_SECOND; n++) {
        if (!runStep(1000 + (long)(millivolts - 1000) * n / (2*PER_SECOND))) return;
    }

    if (!hold(millivolts, 500))              return;

    rowEvery    = 0;
    accumulated = 0;

    if (!moveArm(degrees(armAngle()), SWEEP_START, 40)) return;

    goHome();
}


// ------------------------------------------------------- swings, no encoder

static float ampsPerCount;                  // for the sum of 8 readings


// One step of a swing. The encoder is only logged and used for the safety limits.

static bool swingStep(Phase phase, float speed, float accel)
{
    float wanted = controlVoltage(phase, speed, accel);

    // The fastest swings need about 7 V. Anything larger means something is wrong.
    // Written this way round so that "not a number" also stops the motor.

    if (!(fabs(wanted) < MAX_SWING_VOLTS)) {
        stopReason = F("controller asked for too much voltage");
        motorOff();
        return false;
    }

    if (!runStep(1000 * wanted)) return false;

    float volts = (float)lastDuty / pwmSteps() * supplyMillivolts() / 1000;
    float amps  = (lastSum - zeroSum) * ampsPerCount;

    controlUpdate(phase, volts, amps);

    loggedPhase    = phase;
    loggedEmptyArm = 1000 * controlEmptyArm();
    loggedAngle    = 1000 * controlAngle();

    return true;
}


static bool swingMove(Phase phase, float fromDegrees, float toDegrees)
{
    float distance  = radians(fabs(toDegrees - fromDegrees));
    float direction = phase == LIFT ? 1 : -1;
    float speed     = modelValue(SPEED);
    float duration  = distance / speed + RAMP_TIME;
    float slope     = speed / RAMP_TIME;
    int   steps     = duration * PER_SECOND;

    for (int k = 0; k <= steps; k++) {
        float t     = k * 0.005;
        float left  = duration - t;
        float now   = speed;
        float accel = 0;

        if      (t    < RAMP_TIME) { now = slope * t;    accel =  slope; }
        else if (left < RAMP_TIME) { now = slope * left; accel = -slope; }

        if (!swingStep(phase, direction*now, direction*accel)) return false;
    }

    return true;
}


static bool swingWait(Phase phase, int milliseconds)
{
    for (int n = milliseconds / 5; n > 0; n--) {
        if (!swingStep(phase, 0, 0)) return false;
    }

    return true;
}


static void runSwings(Mode mode, int swings)
{
    if (!goHome()) return;

    lowestCount  = -countsAt(13);
    highestCount =  countsAt(148);

    controlBegin(mode, radians(LOWER_STOP));

    rowEvery = 1;
    swinging = true;

    bool ok = swingWait(PRESS, 400);

    for (int n = 0; ok && n < swings; n++) {
        ok =       swingMove(LIFT, LOWER_STOP, SWEEP_END);
        ok = ok && swingWait(HOLD, 300);
        ok = ok && swingMove(LOWER, SWEEP_END, LOWER_STOP + 2);
        ok = ok && swingWait(PRESS, 400);
    }

    swinging = false;

    Serial.print(F("# press_ohm "));
    Serial.println(controlPressOhms(), 3);
    Serial.print(F("# warmth "));
    Serial.println(controlWarmth(), 4);
    Serial.print(F("# learned_peak "));
    Serial.println(controlLearnedPeak());
}


// ------------------------------------------------------------------- commands

static void printInfo()
{
    Serial.print(F("# supply "));
    Serial.println(supplyMillivolts());

    Serial.print(F("# pwm_steps "));
    Serial.println(pwmSteps());

    Serial.print(F("# counts "));
    Serial.println(countsPerTurn);

    Serial.print(F("# bandgap "));
    Serial.println(readBandgap(), 3);

    Serial.print(F("# zero "));
    Serial.println(averageCurrentSum(), 3);

    Serial.print(F("# count "));
    Serial.println(encoderCount());

    Serial.println(F("# end ok"));
}


static void applySetting(const char *name, long value)
{
    bool known = true;

    if      (!strcmp_P(name, PSTR("supply")) && value >= 5000 && value <= 15000)  setSupplyMillivolts(value);
    else if (!strcmp_P(name, PSTR("counts")) && value >= 100  && value <= 20000)  countsPerTurn = value;
    else if (!strcmp_P(name, PSTR("flip"))   && value >= 0    && value <= 1)      encoderFlip(value);
    else if (!strcmp_P(name, PSTR("pwm"))    && value >= 2000 && value <= 20000)  setPwmFrequency(value);
    else    known = false;

    Serial.println(known ? F("# end ok") : F("# end stopped: bad setting"));
}


static void refuse(const __FlashStringHelper *reason)
{
    Serial.print(F("# end stopped: "));
    Serial.println(reason);
}


void runCommand(char *line)
{
    char *name   = strtok(line, " ");
    char *first  = strtok(NULL, " ");
    char *second = strtok(NULL, " ");
    char *third  = strtok(NULL, " ");

    if (!name) return;

    #define IS(text) (!strcmp_P(name, PSTR(text)))


    // Commands that leave the motor off

    if (IS("info")) {
        printInfo();
        return;
    }

    if (IS("forget")) {
        controlForget();
        Serial.println(F("# end ok"));
        return;
    }

    if (IS("zero")) {
        encoderZero();
        Serial.println(F("# end ok"));
        return;
    }

    if (IS("set") && first && second) {
        applySetting(first, atol(second));
        return;
    }

    long  a = first  ? atol(first)  : 0;
    long  b = second ? atol(second) : 0;
    long  c = third  ? atol(third)  : 1;

    if (IS("model") && first && second) {
        bool known = a == 99 || modelSet(a, atof(second));

        if (a == 99) ampsPerCount = atof(second);

        Serial.println(known ? F("# end ok") : F("# end stopped: unknown model value"));
        return;
    }

    if (IS("watch")) {
        startRun();
        hold(0, constrain(a, 0, 60000));
        endRun();
        return;
    }


    // Commands that turn the motor on

    if (supplyMillivolts() == 0 || countsPerTurn == 0) {
        refuse(F("send the supply voltage and encoder counts first"));
        return;
    }

    if (IS("jog")) {
        if (abs(a) > 3000 || b < 5 || b > 1000) {
            refuse(F("jog is limited to 3 V and 1 s"));
            return;
        }
        startRun();
        if (hold(a, b)) hold(0, 300);
    }
    else if (IS("sweep")) {
        if (a < 20 || a > 150 || b < 10 || b > 150 || c < 1 || c > 6) {
            refuse(F("sweep needs 20 to 150 deg/s, 10 to 150 % gain, 1 to 6 lifts"));
            return;
        }
        startRun();
        runSweep(a, b, c);
    }
    else if (IS("press")) {
        if (a < 1000 || a > 2500) {
            refuse(F("press needs 1000 to 2500 mV"));
            return;
        }
        startRun();
        runUpperPress(a);
    }
    else if (IS("swing")) {
        if (a < 0 || a > 4 || b < 1 || b > 10 || !modelComplete() || !(ampsPerCount > 1e-5 && ampsPerCount < 1e-3)) {
            refuse(F("swing needs a mode 0 to 4, 1 to 10 swings, and the model"));
            return;
        }
        startRun();
        runSwings((Mode)a, b);
    }
    else if (IS("warm")) {
        if (a < 1 || a > 1200) {
            refuse(F("warm needs 1 to 1200 seconds"));
            return;
        }
        startRun();
        runWarm(a);
    }
    else if (IS("home"))    { startRun(); goHome();    }
    else if (IS("stall"))   { startRun(); runStall();  }
    else if (IS("noload"))  { startRun(); runNoLoad(); }
    else if (IS("step"))    { startRun(); runRamps();  }
    else {
        refuse(F("unknown command"));
        return;
    }

    endRun();
}
