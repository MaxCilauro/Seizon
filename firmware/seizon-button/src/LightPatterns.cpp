#include "LightPatterns.h"

#include <Arduino.h>

#include "../config.h"

LightPatterns::LightPatterns(uint8_t redPin, uint8_t greenPin, uint8_t bluePin)
    : redPin(redPin), greenPin(greenPin), bluePin(bluePin) {}

void LightPatterns::begin() {
    pinMode(redPin, OUTPUT);
    pinMode(greenPin, OUTPUT);
    pinMode(bluePin, OUTPUT);
    writeLights(false, false, false);
}

void LightPatterns::showPressFeedback(uint32_t nowMilliseconds) {
    pressFeedbackActive = true;
    pressFeedbackStartedMilliseconds = nowMilliseconds;
}

void LightPatterns::update(uint32_t nowMilliseconds, CallPhase callPhase, bool bluetoothFailed, bool phoneConnected) {
    if (pressFeedbackActive && nowMilliseconds - pressFeedbackStartedMilliseconds >= PRESS_FEEDBACK_MILLISECONDS) {
        pressFeedbackActive = false;
    }

    LightPattern pattern = choosePattern(callPhase, bluetoothFailed, phoneConnected);

    if (pattern != currentPattern) {
        currentPattern = pattern;
        patternStartedMilliseconds = nowMilliseconds;
    }

    switch (currentPattern) {
    case LightPattern::pressFeedback:
        writeLights(false, true, false);
        break;

    case LightPattern::ringing:
        writeLights(false, blinkIsOn(nowMilliseconds, RINGING_BLINK_MILLISECONDS), false);
        break;

    case LightPattern::alerting:
        writeLights(blinkIsOn(nowMilliseconds, ALERT_BLINK_MILLISECONDS), false, false);
        break;

    case LightPattern::bluetoothError:
        writeLights(blinkIsOn(nowMilliseconds, BLUETOOTH_ERROR_BLINK_MILLISECONDS), false, false);
        break;

    case LightPattern::phoneConnected:
        writeLights(false, false, true);
        break;

    case LightPattern::off:
        writeLights(false, false, false);
        break;
    }
}

LightPattern LightPatterns::choosePattern(CallPhase callPhase, bool bluetoothFailed, bool phoneConnected) const {
    if (pressFeedbackActive) {
        return LightPattern::pressFeedback;
    }

    if (callPhase == CallPhase::ringing) {
        return LightPattern::ringing;
    }

    if (callPhase == CallPhase::alerting) {
        return LightPattern::alerting;
    }

    if (bluetoothFailed) {
        return LightPattern::bluetoothError;
    }

    if (phoneConnected) {
        return LightPattern::phoneConnected;
    }

    return LightPattern::off;
}

bool LightPatterns::blinkIsOn(uint32_t nowMilliseconds, uint32_t halfPeriodMilliseconds) const {
    return ((nowMilliseconds - patternStartedMilliseconds) / halfPeriodMilliseconds) % 2 == 0;
}

void LightPatterns::writeLights(bool redOn, bool greenOn, bool blueOn) {
    digitalWrite(redPin, redOn ? HIGH : LOW);
    digitalWrite(greenPin, greenOn ? HIGH : LOW);
    digitalWrite(bluePin, blueOn ? HIGH : LOW);
}
