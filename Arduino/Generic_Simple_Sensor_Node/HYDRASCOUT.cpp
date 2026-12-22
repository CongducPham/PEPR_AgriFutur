/*
* Copyright (C) 2026, UPPA, France
*
* We only use simple SDI12 command from an SDI12 object to keep the program compact
* The d_simple_logger from EnviroDIY's SDI-12 library example using an SDI12Recorder
* object is taking too much memory and will not fit in the Arduino ProMini flash when
* the Generic_Simple_Sensor_node code is compiled, even with only a HydraScout sensor
*/

#include "BoardSettings.h"
#ifdef HYDRASCOUT_SENSOR
#include "HYDRASCOUT.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#if (defined(__AVR__) || defined(ARDUINO_ARCH_AVR)) && !defined(SDI12_INTERNAL_PCINT)
#include <EnableInterrupt.h>
#endif

/** Define the SDI-12 bus */
SDI12 sdi12(SDI12_DATA_PIN);
char sdi12_response[64];

// timeout for a sensor reply to a command, in ms (SDI-12 spec: reply within ~15 ms,
// we keep a generous margin)
#define HYDRASCOUT_REPLY_TIMEOUT_MS 1000
// SDI-12 allows D0! .. D9! to collect the values of one measurement
#define HYDRASCOUT_MAX_D_COMMANDS 10

// ----------------------------------------------------------------------------
// file-local helpers (kept out of the class so HYDRASCOUT.h does not change)
// ----------------------------------------------------------------------------

// read one <CR><LF>-terminated line from the SDI-12 bus
static bool sdi12ReadLine(char *buffer, uint8_t size, uint16_t timeout_ms) {
  if (size == 0) return false;

  uint8_t index = 0;
  unsigned long start = millis();

  buffer[0] = '\0';

  while (millis() - start < timeout_ms) {

    int availableBytes = sdi12.available();

    if (availableBytes < 0) {
      // buffer overflow reported by the library
      sdi12.clearBuffer();
      return false;
    }

    while (availableBytes-- > 0) {

      int value = sdi12.read();

      if (value < 0) {
        break;
      }

      char c = (char)value;

      if (c == '\n') {
        buffer[index] = '\0';
        return index > 0;
      }

      if (c != '\r') {
        if (index < size - 1) {
          buffer[index++] = c;
        }
      }
    }
  }

  buffer[index] = '\0';

  return false;
}

// send "<addr><cmd><digit>!" and wait for the reply line
static bool sdi12Command(char cmd, char digit) {
  char command[5];

  command[0] = HYDRASCOUT_SENSOR_ADDRESS;
  command[1] = cmd;
  command[2] = digit;
  command[3] = '!';
  command[4] = '\0';

  sdi12.clearBuffer();

  Serial.print(F("Sending "));
  Serial.println(command);

  sdi12.sendCommand(command);

  if (!sdi12ReadLine(sdi12_response, sizeof(sdi12_response), HYDRASCOUT_REPLY_TIMEOUT_MS)) {
    Serial.println(F("ERROR: No response"));
    return false;
  }

  Serial.print(command);
  Serial.print(F(" response: "));
  Serial.println(sdi12_response);

  if (sdi12_response[0] != HYDRASCOUT_SENSOR_ADDRESS) {
    Serial.println(F("ERROR: Invalid sensor address"));
    return false;
  }

  return true;
}

// parse the values of a Dn! reply ("a+v1-v2+v3...") into dst[*count..]
// returns the number of values found in this reply
static uint8_t parseSDI12Values(const char *data, float *dst, uint8_t *count, uint8_t max_values) {
  const char *p = data;
  uint8_t found = 0;

  // every SDI-12 value starts with its sign
  while (*p == '+' || *p == '-') {
    char *end;
    double v = strtod(p, &end);

    if (end == p) break;

    if (*count < max_values) {
      dst[*count] = (float)v;
      (*count)++;
    }
    found++;
    p = end;
  }

  return found;
}

// run one measurement: <addr>M<mIndex>!, wait, then D0!, D1!... until all values are read
// values go into dst (size max_values); unused slots stay NAN
// returns the number of values stored, 0 on failure
static uint8_t sdi12Measure(char mIndex, float *dst, uint8_t max_values) {

  for (uint8_t i = 0; i < max_values; i++)
    dst[i] = NAN;

  // 1. start measurement
  if (!sdi12Command('M', mIndex))
    return 0;

  // expected reply: a ttt n  (address, 3-digit time in s, 1-digit number of values)
  if (strlen(sdi12_response) < 5 ||
      !isdigit(sdi12_response[1]) || !isdigit(sdi12_response[2]) ||
      !isdigit(sdi12_response[3]) || !isdigit(sdi12_response[4])) {
    Serial.println(F("ERROR: Invalid measurement acknowledgement"));
    return 0;
  }

  uint16_t measurementTime =
    (sdi12_response[1] - '0') * 100 +
    (sdi12_response[2] - '0') * 10 +
    (sdi12_response[3] - '0');

  uint8_t numberOfValues = sdi12_response[4] - '0';

  Serial.print(F("Measurement time: "));
  Serial.print(measurementTime);
  Serial.println(F(" seconds"));

  Serial.print(F("Number of values: "));
  Serial.println(numberOfValues);

  if (numberOfValues == 0)
    return 0;

  // 2. wait for measurement completion
  // the sensor may send a service request "a<CR><LF>" when done earlier: use it if it comes
  if (measurementTime > 0) {
    sdi12.clearBuffer();
    if (sdi12ReadLine(sdi12_response, sizeof(sdi12_response), measurementTime * 1000UL + 100))
      Serial.println(F("Service request received"));
  }

  // 3. collect data with D0!, D1!, ... until we have all announced values
  uint8_t count = 0;
  uint8_t received = 0;

  for (uint8_t d = 0; d < HYDRASCOUT_MAX_D_COMMANDS && received < numberOfValues; d++) {

    if (!sdi12Command('D', '0' + d))
      break;

    uint8_t n = parseSDI12Values(sdi12_response + 1, dst, &count, max_values);

    Serial.print(F("Sensor data: "));
    Serial.println(sdi12_response + 1);

    // an empty Dn! reply means no more data
    if (n == 0)
      break;

    received += n;
  }

  if (received < numberOfValues) {
    Serial.print(F("WARNING: got "));
    Serial.print(received);
    Serial.print(F(" of "));
    Serial.print(numberOfValues);
    Serial.println(F(" values"));
  }

  if (numberOfValues > max_values) {
    Serial.println(F("WARNING: more values than HYDRASCOUT_MAX_SENSOR_SEGMENTS, extra values dropped"));
  }

  return count;
}

// ----------------------------------------------------------------------------
// HYDRASCOUT class
// ----------------------------------------------------------------------------

HYDRASCOUT::HYDRASCOUT(char* nomenclature, bool is_analog, bool is_connected, bool is_low_power, int pin_read, int pin_power):Sensor(nomenclature, is_analog, is_connected, is_low_power, pin_read, pin_power)
{
  for (uint8_t i = 0; i < HYDRASCOUT_MAX_SENSOR_SEGMENTS; i++) {
    HYDRASCOUT_soil_temperature[i] = NAN;
    HYDRASCOUT_soil_humidity[i] = NAN;
  }

  if (get_is_connected()){

    if (get_pin_read()!=-1)
    {
      pinMode(get_pin_read(), INPUT);
    }

    set_warmup_time(300);

    if (get_pin_power()!=-1)
    {
      pinMode(get_pin_power(),OUTPUT);

      // power on the sensor to identify it, whatever the low power setting
#if (defined IRD_PCB && defined SOLAR_BAT) || defined IRD_PCBA
      power_soft_start(get_pin_power());
#else
      digitalWrite(get_pin_power(), PWR_HIGH);
#endif
    }

    // TODO: test for lower value
    delay(200);
    sdi12.begin();
    // TODO: test for lower value
    delay(500);

    Serial.println(F("HydraScout SDI-12 sensor"));

    sdi12.clearBuffer();

    Serial.println(F("Sending 0I!"));

    char command[4] = { HYDRASCOUT_SENSOR_ADDRESS, 'I', '!', '\0' };
    sdi12.sendCommand(command);

    if (readSDI12Response(sdi12_response, sizeof(sdi12_response), HYDRASCOUT_REPLY_TIMEOUT_MS)) {
      Serial.print(F("Response: "));
      Serial.println(sdi12_response);
    } else {
      Serial.println(F("ERROR: No response"));
    }

/* Typical output
 HydraScout SDI-12 sensor
 Sending 0I!
 Response: 013HydrWizeSMP000109S0025301016
 */

    if (get_is_low_power() && get_pin_power()!=-1) {
      sdi12.end();
      digitalWrite(get_pin_power(), PWR_LOW);
      pinMode(get_pin_power(), INPUT);
    }
  }
}

bool HYDRASCOUT::readSDI12Response(char *buffer, uint8_t size, uint16_t timeout_ms) {
  return sdi12ReadLine(buffer, size, timeout_ms);
}

/* Typical output

Sending 0M0!
0M0! response: 00014
Measurement time: 1 seconds
Number of values: 4
Sending 0D0!
0D0! response: 0-13.28449+39.21108+2.082585
Sensor data: -13.28449+39.21108+2.082585
Sending 0D1!
0D1! response: 0+0.639985
Sensor data: +0.639985
Sending 0M1!
0M1! response: 00004
Measurement time: 0 seconds
Number of values: 4
Sending 0D0!
0D0! response: 0+20+19.875+19.9375
Sensor data: +20+19.875+19.9375
Sending 0D1!
0D1! response: 0+19.9375
Sensor data: +19.9375

*/
void HYDRASCOUT::update_data()
{
  if (get_is_connected()) {

    bool use_power_pin = (get_pin_power()!=-1);

    // if we use a digital pin to power the sensor...
    if (use_power_pin && get_is_low_power() && get_is_power_on_when_active()) {
      pinMode(get_pin_power(), OUTPUT);
#if (defined IRD_PCB && defined SOLAR_BAT) || defined IRD_PCBA
      power_soft_start(get_pin_power());
#else
      digitalWrite(get_pin_power(), PWR_HIGH);
#endif
    }

    // wait
    delay(get_warmup_time());

    sdi12.begin();
    // TODO: test for lower value
    delay(500);

    // for the HydraScout, there are 2 possible measures
    // '0M0!': soil humidity, one value per segment
    // '0M1!': soil temperature, one value per segment
    // each followed by '0D0!', '0D1!', ... until all values are read

    uint8_t n_hum = sdi12Measure('0', HYDRASCOUT_soil_humidity, HYDRASCOUT_MAX_SENSOR_SEGMENTS);
    uint8_t n_temp = sdi12Measure('1', HYDRASCOUT_soil_temperature, HYDRASCOUT_MAX_SENSOR_SEGMENTS);

    Serial.print(F("HydraScout: "));
    Serial.print(n_hum);
    Serial.print(F(" humidity, "));
    Serial.print(n_temp);
    Serial.println(F(" temperature values"));

    // the generic Sensor value is the first humidity segment
    if (n_hum > 0)
      set_data((double)HYDRASCOUT_soil_humidity[0]);

    // always release the bus and power off, also after an error
    if (use_power_pin && get_is_low_power() && get_is_power_off_when_inactive()) {
      sdi12.end();
      digitalWrite(get_pin_power(), PWR_LOW);
      pinMode(get_pin_power(), INPUT);
    }
  }
  else
  {
    // if not connected, set a random value (for testing)
    if (has_fake_data()) {
      for (uint8_t i = 0; i < HYDRASCOUT_MAX_SENSOR_SEGMENTS; i++) {
        HYDRASCOUT_soil_humidity[i] = (float)random(50, 450) / 10.0;
        HYDRASCOUT_soil_temperature[i] = (float)random(100, 300) / 10.0;
      }
      set_data((double)HYDRASCOUT_soil_humidity[0]);
    }
  }
}

double HYDRASCOUT::get_value()
{
  update_data();
  return get_data();
}

// returns NAN if i is out of range or the segment was not read
double HYDRASCOUT::get_soil_temperature(uint8_t i) {
  if (i >= HYDRASCOUT_MAX_SENSOR_SEGMENTS) return NAN;
  return((double)HYDRASCOUT_soil_temperature[i]);
}

// returns NAN if i is out of range or the segment was not read
double HYDRASCOUT::get_soil_humidity(uint8_t i) {
  if (i >= HYDRASCOUT_MAX_SENSOR_SEGMENTS) return NAN;
  return((double)HYDRASCOUT_soil_humidity[i]);
}
#endif