#ifndef ARDUINO_MOCK_HPP
#define ARDUINO_MOCK_HPP

#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <iostream>
#include <sstream>
#include <string>

#define HIGH 1
#define LOW 0
#define INPUT 0
#define OUTPUT 1
#define INPUT_PULLUP 2

#define A0 14
#define A1 15
#define A2 16
#define A3 17
#define A4 18
#define A5 19

#ifndef M_PI
#define M_PI 3.14159265358979323846
#endif
#define PI M_PI

typedef uint8_t byte;
typedef bool boolean;

namespace robo_sim {
inline int pinModes[24] = {0};
inline int digitalPins[24] = {0};
inline int analogInputs[24] = {0,0,0,0,0,0,0,0,0,0,0,0,0,0,512,1023,256,0,0,768,0,0,0,0};
inline int pwmPins[24] = {-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1};
inline unsigned long simMicros = 0;

inline void setAnalogInput(int pin, int val) {
  if (pin >= 0 && pin < 24) analogInputs[pin] = val;
}
inline void setDigitalInput(int pin, int val) {
  if (pin >= 0 && pin < 24) digitalPins[pin] = val ? 1 : 0;
}
inline void printSummary() {
  std::cout << "\n---VIRTUAL_STATE---\n";
  std::cout << "TIME_US=" << simMicros << "\n";
  std::cout << "PINS=";
  for (int i = 0; i < 20; ++i) {
    if (i > 0) std::cout << ",";
    std::cout << i << ":" << digitalPins[i] << ":" << pwmPins[i];
  }
  std::cout << "\n";
}
}  // namespace robo_sim

inline void pinMode(int pin, int mode) {
  if (pin >= 0 && pin < 24) {
    robo_sim::pinModes[pin] = mode;
    if (mode == INPUT_PULLUP) robo_sim::digitalPins[pin] = HIGH;
  }
}

inline void digitalWrite(int pin, int val) {
  if (pin >= 0 && pin < 24) {
    robo_sim::digitalPins[pin] = (val != LOW) ? HIGH : LOW;
    robo_sim::pwmPins[pin] = -1;
  }
}

inline int digitalRead(int pin) {
  if (pin >= 0 && pin < 24) return robo_sim::digitalPins[pin];
  return LOW;
}

inline int analogRead(int pin) {
  if (pin >= 0 && pin < 24) return robo_sim::analogInputs[pin];
  return 0;
}

inline void analogWrite(int pin, int val) {
  if (pin >= 0 && pin < 24) {
    int clamped = val & 0xFF;
    robo_sim::pwmPins[pin] = clamped;
    robo_sim::digitalPins[pin] = (clamped >= 128) ? HIGH : LOW;
  }
}

inline unsigned long millis() {
  return robo_sim::simMicros / 1000UL;
}

inline unsigned long micros() {
  return robo_sim::simMicros;
}

inline void delay(unsigned long ms) {
  robo_sim::simMicros += ms * 1000UL;
}

inline void delayMicroseconds(unsigned int us) {
  robo_sim::simMicros += us;
}

inline long map(long x, long in_min, long in_max, long out_min, long out_max) {
  if (in_max == in_min) return out_min;
  return (x - in_min) * (out_max - out_min) / (in_max - in_min) + out_min;
}

template <typename T, typename A, typename B>
inline T constrain(T x, A a, B b) {
  if (x < static_cast<T>(a)) return static_cast<T>(a);
  if (x > static_cast<T>(b)) return static_cast<T>(b);
  return x;
}

template <typename T>
inline T sq(T x) { return x * x; }

class SerialClass {
 public:
  void begin(long) {}
  template <typename T>
  void print(const T& val) { std::cout << val; }
  void print(double val, int digits) {
    std::cout.precision(digits);
    std::cout << std::fixed << val;
  }
  template <typename T>
  void println(const T& val) { std::cout << val << "\n"; }
  void println(double val, int digits) {
    std::cout.precision(digits);
    std::cout << std::fixed << val << "\n";
  }
  void println() { std::cout << "\n"; }
};

inline SerialClass Serial;

class Servo {
  int pin_ = -1;
  int angle_ = 90;
  int pulseUs_ = 1500;
 public:
  void attach(int pin) { pin_ = pin; }
  void write(int angle) {
    if (angle < 0) angle = 0;
    if (angle > 180) angle = 180;
    angle_ = angle;
    pulseUs_ = 544 + (angle * (2400 - 544)) / 180;
    if (pin_ >= 0 && pin_ < 24) robo_sim::pwmPins[pin_] = pulseUs_;
  }
  void writeMicroseconds(int us) {
    pulseUs_ = us;
    if (pin_ >= 0 && pin_ < 24) robo_sim::pwmPins[pin_] = us;
  }
  int read() const { return angle_; }
  int readMicroseconds() const { return pulseUs_; }
};

#endif
