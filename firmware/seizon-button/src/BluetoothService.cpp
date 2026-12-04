#include "BluetoothService.h"

#include <ArduinoBLE.h>

#include "../config.h"

namespace {

constexpr int DEVICE_INFORMATION_LENGTH = 4;
constexpr int CALL_COMMAND_MAXIMUM_LENGTH = 2;
constexpr int CALL_STATUS_LENGTH = 3;
constexpr int BUTTON_EVENT_LENGTH = 4;
constexpr unsigned int BLUETOOTH_ADDRESS_TEXT_LENGTH = 17;

BLEService seizonService("5A1E0000-6B7C-4D2E-9F3A-1C2B3D4E5F60");
BLECharacteristic deviceInformationCharacteristic("5A1E0001-6B7C-4D2E-9F3A-1C2B3D4E5F60", BLERead, DEVICE_INFORMATION_LENGTH, true);
BLECharacteristic callCommandCharacteristic("5A1E0002-6B7C-4D2E-9F3A-1C2B3D4E5F60", BLEWrite, CALL_COMMAND_MAXIMUM_LENGTH);
BLECharacteristic callStatusCharacteristic("5A1E0003-6B7C-4D2E-9F3A-1C2B3D4E5F60", BLERead | BLENotify, CALL_STATUS_LENGTH, true);
BLECharacteristic buttonEventCharacteristic("5A1E0004-6B7C-4D2E-9F3A-1C2B3D4E5F60", BLENotify, BUTTON_EVENT_LENGTH, true);

char localName[] = "Seizon-0000";
bool phoneIsConnected = false;
bool disconnectionPending = false;
bool commandPending = false;
CallCommand pendingCommand = { CallCommandType::request, 0 };

void onPhoneConnected(BLEDevice) {
    phoneIsConnected = true;
}

void onPhoneDisconnected(BLEDevice) {
    phoneIsConnected = false;
    disconnectionPending = true;
    commandPending = false;
}

void onCallCommandWritten(BLEDevice, BLECharacteristic) {
    const uint8_t* value = callCommandCharacteristic.value();
    int length = callCommandCharacteristic.valueLength();

    if (length >= 2 && value[0] == static_cast<uint8_t>(CallCommandType::request)) {
        pendingCommand = { CallCommandType::request, value[1] };
        commandPending = true;
    } else if (length >= 1 && value[0] == static_cast<uint8_t>(CallCommandType::cancelOrStop)) {
        pendingCommand = { CallCommandType::cancelOrStop, 0 };
        commandPending = true;
    }
}

}

bool BluetoothService::begin() {
    if (!BLE.begin()) {
        BLE.end();
        return false;
    }

    buildLocalName();

    const uint8_t deviceInformation[DEVICE_INFORMATION_LENGTH] = {
        PROTOCOL_VERSION,
        FIRMWARE_MAJOR,
        FIRMWARE_MINOR,
        FIRMWARE_PATCH,
    };

    deviceInformationCharacteristic.writeValue(deviceInformation, DEVICE_INFORMATION_LENGTH);
    publishCallStatus(CallPhase::idle, 0);
    callCommandCharacteristic.setEventHandler(BLEWritten, onCallCommandWritten);

    seizonService.addCharacteristic(deviceInformationCharacteristic);
    seizonService.addCharacteristic(callCommandCharacteristic);
    seizonService.addCharacteristic(callStatusCharacteristic);
    seizonService.addCharacteristic(buttonEventCharacteristic);
    BLE.addService(seizonService);

    BLE.setEventHandler(BLEConnected, onPhoneConnected);
    BLE.setEventHandler(BLEDisconnected, onPhoneDisconnected);
    BLE.setLocalName(localName);
    BLE.setDeviceName(localName);
    BLE.setAdvertisedService(seizonService);
    BLE.advertise();
    return true;
}

void BluetoothService::poll() {
    BLE.poll();
}

bool BluetoothService::phoneConnected() const {
    return phoneIsConnected;
}

bool BluetoothService::takeDisconnection() {
    if (!disconnectionPending) {
        return false;
    }

    disconnectionPending = false;
    return true;
}

bool BluetoothService::takeCommand(CallCommand& command) {
    if (!commandPending) {
        return false;
    }

    command = pendingCommand;
    commandPending = false;
    return true;
}

void BluetoothService::publishCallStatus(CallPhase callPhase, uint16_t remainingSeconds) {
    const uint8_t callStatus[CALL_STATUS_LENGTH] = {
        static_cast<uint8_t>(callPhase),
        static_cast<uint8_t>(remainingSeconds & 0xFF),
        static_cast<uint8_t>(remainingSeconds >> 8),
    };

    callStatusCharacteristic.writeValue(callStatus, CALL_STATUS_LENGTH);
}

void BluetoothService::publishButtonEvent(CallEvent event, uint16_t responseSeconds) {
    eventSequence += 1;

    const uint8_t buttonEvent[BUTTON_EVENT_LENGTH] = {
        static_cast<uint8_t>(event),
        eventSequence,
        static_cast<uint8_t>(responseSeconds & 0xFF),
        static_cast<uint8_t>(responseSeconds >> 8),
    };

    buttonEventCharacteristic.writeValue(buttonEvent, BUTTON_EVENT_LENGTH);
}

void BluetoothService::buildLocalName() {
    String address = BLE.address();

    if (address.length() != BLUETOOTH_ADDRESS_TEXT_LENGTH) {
        return;
    }

    // "aa:bb:cc:dd:ee:ff": the last two bytes are characters 12–13 and 15–16; "Seizon-" is 7 characters.
    address.toUpperCase();
    localName[7] = address[12];
    localName[8] = address[13];
    localName[9] = address[15];
    localName[10] = address[16];
}
