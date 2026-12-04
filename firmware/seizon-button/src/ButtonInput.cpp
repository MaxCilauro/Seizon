#include "ButtonInput.h"

#include <Arduino.h>

#include "../config.h"

ButtonInput::ButtonInput(uint8_t buttonPin) : buttonPin(buttonPin) {}

void ButtonInput::begin() {
    pinMode(buttonPin, INPUT_PULLUP);
    readingIsDown = digitalRead(buttonPin) == LOW;
    stableIsDown = readingIsDown;
}

bool ButtonInput::pressed(uint32_t nowMilliseconds) {
    bool isDown = digitalRead(buttonPin) == LOW;

    if (isDown != readingIsDown) {
        readingIsDown = isDown;
        readingChangedAtMilliseconds = nowMilliseconds;
    }

    if (nowMilliseconds - readingChangedAtMilliseconds < PRESS_DEBOUNCE_MILLISECONDS) {
        return false;
    }

    if (readingIsDown == stableIsDown) {
        return false;
    }

    stableIsDown = readingIsDown;

    if (!stableIsDown) {
        return false;
    }

    if (hasAcceptedPress && nowMilliseconds - lastAcceptedPressMilliseconds < PRESS_LOCKOUT_MILLISECONDS) {
        return false;
    }

    hasAcceptedPress = true;
    lastAcceptedPressMilliseconds = nowMilliseconds;
    return true;
}
