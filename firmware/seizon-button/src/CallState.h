#pragma once

#include <stdint.h>

enum class CallPhase : uint8_t {
    idle = 0,
    ringing = 1,
    alerting = 2,
};

enum class CallEvent : uint8_t {
    none = 0,
    answered = 1,
    pressed = 2,
    expired = 3,
    cancelled = 4,
};

class CallState {
public:
    bool request(uint8_t windowMinutes, uint32_t nowMilliseconds);
    CallEvent cancelOrStop();
    CallEvent press(uint32_t nowMilliseconds);
    CallEvent update(uint32_t nowMilliseconds);
    void connectionLost();

    CallPhase phase() const;
    uint16_t remainingSeconds(uint32_t nowMilliseconds) const;
    uint16_t responseSeconds() const;

private:
    uint32_t elapsedMilliseconds(uint32_t nowMilliseconds) const;

    CallPhase currentPhase = CallPhase::idle;
    uint32_t requestedAtMilliseconds = 0;
    uint32_t windowMilliseconds = 0;
    uint16_t lastResponseSeconds = 0;
};
