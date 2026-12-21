#include "SupabaseClient.h"

#include <Arduino.h>
#include <ArduinoJson.h>
#include <HTTPClient.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>

#include "SupabaseConfig.h"

static bool wifiReady = false;

void connectWiFi() {
    if (WiFi.status() == WL_CONNECTED) {
        wifiReady = true;
        return;
    }

    Serial.println();
    Serial.println("Connecting to WiFi...");
    Serial.print("SSID: ");
    Serial.println(WIFI_SSID);

    WiFi.disconnect(true);
    delay(200);
    WiFi.mode(WIFI_STA);
    WiFi.setAutoReconnect(true);
    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

    const unsigned long startAttempt = millis();
    const unsigned long timeoutMs = 20000;
    while (WiFi.status() != WL_CONNECTED && millis() - startAttempt < timeoutMs) {
        delay(500);
        Serial.print(".");
    }

    Serial.println();
    if (WiFi.status() == WL_CONNECTED) {
        wifiReady = true;
        Serial.println("WiFi connected.");
        Serial.print("IP address: ");
        Serial.println(WiFi.localIP());
    } else {
        wifiReady = false;
        Serial.print("WiFi connection failed. Status code: ");
        Serial.println(static_cast<int>(WiFi.status()));
        Serial.println("Check WIFI_SSID/WIFI_PASSWORD in include/SupabaseConfig.h");
        Serial.println("Make sure the network is 2.4GHz and has internet access.");
    }
}

bool isWiFiConnected() {
    wifiReady = WiFi.status() == WL_CONNECTED;
    return wifiReady;
}

static String jsonEscape(const String& input) {
    String out;
    out.reserve(input.length() + 8);
    for (size_t i = 0; i < input.length(); i++) {
        const char c = input[i];
        switch (c) {
            case '\\': out += "\\\\"; break;
            case '"':  out += "\\\""; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default: out += c; break;
        }
    }
    return out;
}

ScanLogResult logAttendanceToSupabase(const String& uidString) {
    if (!isWiFiConnected()) {
        Serial.println("WiFi not connected. Attempting reconnect...");
        connectWiFi();
    }
    if (!isWiFiConnected()) {
        Serial.println("Scan event failed: WiFi unavailable.");
        return ScanLogResult::Failed;
    }

    const String url = String(SUPABASE_URL) + "/functions/v1/attendance-scan";
    const String payload = "{\"card_uid\":\"" + jsonEscape(uidString) +
        "\",\"device_id\":\"" + jsonEscape(String(DEVICE_ID)) + "\"}";

    WiFiClientSecure client;
    // For Wokwi/demo only. Configure certificate validation before production use.
    client.setInsecure();

    HTTPClient http;
    http.setTimeout(15000);
    Serial.println();
    Serial.println("Sending scan event to backend...");
    if (!http.begin(client, url)) {
        Serial.println("Scan request failed: could not start HTTP client.");
        return ScanLogResult::Failed;
    }

    http.addHeader("Content-Type", "application/json");
    http.addHeader("apikey", SUPABASE_ANON_KEY);
    http.addHeader("x-device-key", RFID_DEVICE_KEY);

    const int httpCode = http.POST(payload);
    const String response = http.getString();
    Serial.print("Backend HTTP status: ");
    Serial.println(httpCode);
    if (response.length() > 0) {
        Serial.print("Backend response: ");
        Serial.println(response);
    }
    http.end();

    if (httpCode != 200 && httpCode != 201) {
        Serial.println("Scan event failed. Check Edge Function/device configuration.");
        return ScanLogResult::Failed;
    }

    JsonDocument result;
    if (deserializeJson(result, response)) {
        Serial.println("Backend response was not valid JSON.");
        return ScanLogResult::Failed;
    }

    const String code = result["code"] | "";
    if (code == "recorded") return ScanLogResult::Recorded;
    if (code == "duplicate") return ScanLogResult::Duplicate;
    if (code == "unknown_card") return ScanLogResult::UnknownCard;
    if (code == "no_active_event") return ScanLogResult::NoActiveEvent;

    Serial.println("Backend returned an unrecognized scan result.");
    return ScanLogResult::Failed;
}
