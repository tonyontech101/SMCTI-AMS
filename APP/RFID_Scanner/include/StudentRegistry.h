#pragma once

#include <Arduino.h>

struct Student {
    const byte* uid;
    byte uidLength;
    const char* name;
    const char* cardColor;
    const char* personType;
};

// Returns the matching student index.
// Returns -1 if the card is not registered.
int findStudent(const byte* uid, byte uidLength);

// Returns the number of registered students.
int getStudentCount();

// Returns student information by index.
const Student* getStudent(int index);
