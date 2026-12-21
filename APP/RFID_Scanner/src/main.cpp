#include <Arduino.h>
#include <SPI.h>
#include <MFRC522.h>

#include "Config.h"
#include "StudentRegistry.h"
#include "Indicators.h"
#include "SupabaseClient.h"

// ==========================================
// RFID READER
// ==========================================

MFRC522 rfid(RFID_SS_PIN, RFID_RST_PIN);


// ==========================================
// BUILD RFID UID STRING
// ==========================================

String getUIDString() {

    String uid = "";

    for (byte i = 0; i < rfid.uid.size; i++) {

        if (rfid.uid.uidByte[i] < 0x10) {
            uid += "0";
        }

        uid += String(rfid.uid.uidByte[i], HEX);

        if (i < rfid.uid.size - 1) {
            uid += ":";
        }
    }

    uid.toUpperCase();
    return uid;
}

// ==========================================
// DISPLAY RFID UID
// ==========================================

void displayUID(const String& uidString) {

    Serial.print("CARD UID: ");
    Serial.println(uidString);
}

// ==========================================
// DISPLAY SYSTEM INFORMATION
// ==========================================

void displaySystemInfo() {

    Serial.println();
    Serial.println("======================================");
    Serial.println(" SMART EVENT ATTENDANCE MONITORING");
    Serial.println("======================================");

    Serial.println("ESP32 INITIALIZED");
    Serial.println("RFID READER INITIALIZED");

    Serial.print("WIFI STATUS: ");
    Serial.println(isWiFiConnected() ? "CONNECTED" : "NOT CONNECTED");

    Serial.println("SYSTEM STATUS: READY");

    Serial.println("--------------------------------------");
    Serial.println("REGISTERED CARDS:");

    for (int i = 0; i < getStudentCount(); i++) {

        const Student* student = getStudent(i);

        Serial.print(i + 1);
        Serial.print(". ");
        Serial.print(student->cardColor);
        Serial.print(" - ");
        Serial.print(student->personType);
        Serial.print(" (");
        Serial.print(student->name);
        Serial.println(")");
    }

    Serial.println("--------------------------------------");
    Serial.println("PLEASE SCAN YOUR RFID CARD...");
    Serial.println();
}

// ==========================================
// SETUP
// ==========================================

void setup() {

    Serial.begin(SERIAL_BAUD_RATE);

    initializeIndicators();

    // Initialize SPI
    SPI.begin(
        RFID_SCK_PIN,
        RFID_MISO_PIN,
        RFID_MOSI_PIN,
        RFID_SS_PIN
    );

    // Initialize RFID
    rfid.PCD_Init();

    delay(100);

    // Connect to WiFi (needed for Supabase)
    connectWiFi();

    displaySystemInfo();
}

// ==========================================
// MAIN LOOP
// ==========================================

void loop() {

    // Check for a new RFID card
    if (!rfid.PICC_IsNewCardPresent()) {
        return;
    }

    // Read RFID card
    if (!rfid.PICC_ReadCardSerial()) {
        return;
    }

    Serial.println();
    Serial.println("======================================");
    Serial.println("RFID CARD DETECTED!");
    Serial.println("======================================");

    // Display scanned UID
    String uidString = getUIDString();
    displayUID(uidString);

    // Show local demo details if available; the backend is authoritative.
    const int studentIndex = findStudent(rfid.uid.uidByte, rfid.uid.size);
    if (studentIndex >= 0) {
        const Student* student = getStudent(studentIndex);
        Serial.print("DEMO CARD: ");
        Serial.print(student->cardColor);
        Serial.print(" - ");
        Serial.println(student->name);
    }

    const ScanLogResult result = logAttendanceToSupabase(uidString);
    switch (result) {
        case ScanLogResult::Recorded:
            Serial.println("ATTENDANCE STATUS: RECORDED");
            attendanceSuccess();
            break;
        case ScanLogResult::Duplicate:
            Serial.println("ATTENDANCE STATUS: DUPLICATE");
            attendanceDuplicate();
            break;
        case ScanLogResult::UnknownCard:
            Serial.println("ATTENDANCE STATUS: UNKNOWN CARD IN SUPABASE");
            attendanceFailed();
            break;
        case ScanLogResult::NoActiveEvent:
            Serial.println("ATTENDANCE STATUS: NO ACTIVE EVENT");
            attendanceSyncFailed();
            break;
        case ScanLogResult::Failed:
            Serial.println("ATTENDANCE STATUS: FAILED TO RECORD");
            attendanceSyncFailed();
            break;
    }
    Serial.println("--------------------------------------");
    Serial.println("READY FOR NEXT RFID SCAN");
    Serial.println();

    // Stop RFID communication
    rfid.PICC_HaltA();
    rfid.PCD_StopCrypto1();

    delay(SCAN_DELAY);
}






