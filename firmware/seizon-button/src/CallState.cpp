#include "CallState.h"

#include "../config.h"

constexpr uint32_t MILLISECONDS_PER_SECOND = 1000;
constexpr uint32_t MILLISECONDS_PER_MINUTE = 60000;

bool CallState::request(uint8_t windowMinutes, uint32_t nowMilliseconds) {
    if (currentPhase != CallPhase::idle) {
        return false;
    }

    if (windowMinutes < MINIMUM_WINDOW_MINUTES || windowMinutes > MAXIMUM_WINDOW_MINUTES) {
        return false;
    }

    currentPhase = CallPhase::ringing;
    requestedAtMilliseconds = nowMilliseconds;
    windowMilliseconds = windowMinutes * MILLISECONDS_PER_MINUTE;
    return true;
}

CallEvent CallState::cancelOrStop() {
    switch (currentPhase) {
    case CallPhase::ringing:
        currentPhase = CallPhase::idle;
        return CallEvent::cancelled;

    case CallPhase::alerting:
        currentPhase = CallPhase::idle;
        return CallEvent::none;

    case CallPhase::idle:
        return CallEvent::none;
    }

    return CallEvent::none;
}

CallEvent CallState::press(uint32_t nowMilliseconds) {
    if (currentPhase == CallPhase::ringing) {
        lastResponseSeconds = elapsedMilliseconds(nowMilliseconds) / MILLISECONDS_PER_SECOND;
        currentPhase = CallPhase::idle;
        return CallEvent::answered;
    }

    currentPhase = CallPhase::idle;
    return CallEvent::pressed;
}

CallEvent CallState::update(uint32_t nowMilliseconds) {
    if (currentPhase != CallPhase::ringing) {
        return CallEvent::none;
    }

    if (elapsedMilliseconds(nowMilliseconds) < windowMilliseconds) {
        return CallEvent::none;
    }

    currentPhase = CallPhase::alerting;
    return CallEvent::expired;
}

void CallState::connectionLost() {
    currentPhase = CallPhase::idle;
}

CallPhase CallState::phase() const {
    return currentPhase;
}

uint16_t CallState::remainingSeconds(uint32_t nowMilliseconds) const {
    if (currentPhase != CallPhase::ringing) {
        return 0;
    }

    uint32_t elapsed = elapsedMilliseconds(nowMilliseconds);

    if (elapsed >= windowMilliseconds) {
        return 0;
    }

    return (windowMilliseconds - elapsed + MILLISECONDS_PER_SECOND - 1) / MILLISECONDS_PER_SECOND;
}

uint16_t CallState::responseSeconds() const {
    return lastResponseSeconds;
}

uint32_t CallState::elapsedMilliseconds(uint32_t nowMilliseconds) const {
    return nowMilliseconds - requestedAtMilliseconds;
}
