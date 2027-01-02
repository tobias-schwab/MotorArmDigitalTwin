#include "learning.h"

static const int   FIRST     = 10;      // degrees
static const int   LAST      = 124;     // past this the arm slows down on purpose
static const int   PLACES    = LAST - FIRST + 1;

static const float LEAD_TIME = 0.020;   // push this much early [s]
static const float RATE      = 0.6;     // share of the miss fixed each time
static const int   MAX_PUSH  = 2000;    // mV

static int16_t push[PLACES];            // mV
static int16_t missedSum[PLACES];       // mrad/s
static uint8_t visits[PLACES];

static int   updating = PLACES;         // next place to update
static bool  fresh    = false;          // true after a lift, until it is used
static float before, here;              // misses at the last place and this one


static int placeOf(float angle)
{
    return lround(degrees(angle)) - FIRST;
}


static float averageMiss(int place)
{
    if (place < 0 || place >= PLACES || visits[place] == 0) return 0;

    return missedSum[place] / 1000.0 / visits[place];
}


float learningPush(float angle, float speed)
{
    int place = placeOf(angle + speed * LEAD_TIME);

    return place >= 0 && place < PLACES ? push[place] / 1000.0 : 0;
}


void learningNote(float angle, float missed)
{
    int place = placeOf(angle);

    if (place < 0 || place >= PLACES || visits[place] >= 8) return;

    missedSum[place] += (int)(1000 * constrain(missed, -4, 4));
    visits[place]++;

    fresh = true;
}


// Two places per step, so a press of 80 steps covers all of them without
// running late. Neighbors are averaged to smooth out the brush ripple.

void learningUpdate(float K)
{
    if (fresh) {
        fresh    = false;
        updating = 0;
        before   = 0;
        here     = averageMiss(0);
    }

    for (uint8_t n = 0; n < 2 && updating < PLACES; n++) {
        float after = averageMiss(updating + 1);
        float miss  = (before + here + after) / 3;

        long learned = push[updating] + lround(1000 * RATE * K * miss);

        push[updating]      = constrain(learned, -MAX_PUSH, MAX_PUSH);
        missedSum[updating] = 0;
        visits[updating]    = 0;

        before = here;
        here   = after;
        updating++;
    }
}


void learningForget()
{
    memset(push,      0, sizeof(push));
    memset(missedSum, 0, sizeof(missedSum));
    memset(visits,    0, sizeof(visits));

    fresh    = false;
    updating = PLACES;
}


int learningPeak()
{
    int peak = 0;

    for (int place = 0; place < PLACES; place++) {
        if (abs(push[place]) > abs(peak)) peak = push[place];
    }

    return peak;
}
