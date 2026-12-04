#include "Application.h"

#include <Arduino.h>
#include <avr/wdt.h>

#if DEBUG_SERIAL
#define DEBUG_LOG(message) Serial.println(F(message))
#else
#define DEBUG_LOG(message)
#endif

void Application::begin() {
#if DEBUG_SERIAL
    Serial.begin(SERIAL_BAUD_RATE);
    DEBUG_LOG("Seizon button 0.4.0");
#endif

    answerButton.begin();
    lights.begin();
    startBluetooth(millis());

    _PROTECTED_WRITE(WDT.CTRLA, WDT_PERIOD_8KCLK_gc);
}

void Application::update() {
    wdt_reset();

    uint32_t nowMilliseconds = millis();

    if (!bluetoothStarted && nowMilliseconds - lastBluetoothAttemptMilliseconds >= BLUETOOTH_RETRY_MILLISECONDS) {
        startBluetooth(nowMilliseconds);
        nowMilliseconds = millis();
    }

    if (bluetoothStarted) {
        bluetooth.poll();
    }

    if (bluetooth.takeDisconnection()) {
        CallPhase previousPhase = callState.phase();

        callState.connectionLost();
        DEBUG_LOG("Phone disconnected");
        publishChanges(CallEvent::none, previousPhase, nowMilliseconds);
    }

    CallCommand command;

    if (bluetooth.takeCommand(command)) {
        applyCommand(command, nowMilliseconds);
    }

    CallPhase phaseBeforeUpdate = callState.phase();
    CallEvent updateEvent = callState.update(nowMilliseconds);

    publishChanges(updateEvent, phaseBeforeUpdate, nowMilliseconds);

    if (answerButton.pressed(nowMilliseconds)) {
        lights.showPressFeedback(nowMilliseconds);
        DEBUG_LOG("Pressed");

        if (bluetooth.phoneConnected()) {
            CallPhase phaseBeforePress = callState.phase();
            CallEvent pressEvent = callState.press(nowMilliseconds);

            publishChanges(pressEvent, phaseBeforePress, nowMilliseconds);
        }
    }

    lights.update(nowMilliseconds, callState.phase(), !bluetoothStarted, bluetooth.phoneConnected());
}

void Application::startBluetooth(uint32_t nowMilliseconds) {
    lastBluetoothAttemptMilliseconds = nowMilliseconds;
    bluetoothStarted = bluetooth.begin();

    if (bluetoothStarted) {
        DEBUG_LOG("Bluetooth advertising");
    } else {
        DEBUG_LOG("Bluetooth failed to start");
    }
}

void Application::applyCommand(const CallCommand& command, uint32_t nowMilliseconds) {
    CallPhase previousPhase = callState.phase();

    switch (command.commandType) {
    case CallCommandType::request:
        callState.request(command.windowMinutes, nowMilliseconds);
        publishChanges(CallEvent::none, previousPhase, nowMilliseconds);
        break;

    case CallCommandType::cancelOrStop:
        publishChanges(callState.cancelOrStop(), previousPhase, nowMilliseconds);
        break;
    }
}

void Application::publishChanges(CallEvent event, CallPhase previousPhase, uint32_t nowMilliseconds) {
    if (event != CallEvent::none) {
        bluetooth.publishButtonEvent(event, event == CallEvent::answered ? callState.responseSeconds() : 0);
    }

    if (callState.phase() != previousPhase) {
        bluetooth.publishCallStatus(callState.phase(), callState.remainingSeconds(nowMilliseconds));
    }

    logChange(event, previousPhase);
}

void Application::logChange(CallEvent event, CallPhase previousPhase) {
#if DEBUG_SERIAL
    switch (event) {
    case CallEvent::answered:
        DEBUG_LOG("Answered");
        return;

    case CallEvent::pressed:
        DEBUG_LOG("Pressed outside a call");
        return;

    case CallEvent::expired:
        DEBUG_LOG("Window ended: alerting");
        return;

    case CallEvent::cancelled:
        DEBUG_LOG("Cancelled");
        return;

    case CallEvent::none:
        break;
    }

    if (callState.phase() == previousPhase) {
        return;
    }

    if (callState.phase() == CallPhase::ringing) {
        DEBUG_LOG("Ringing");
    } else {
        DEBUG_LOG("Idle");
    }
#else
    (void)event;
    (void)previousPhase;
#endif
}
