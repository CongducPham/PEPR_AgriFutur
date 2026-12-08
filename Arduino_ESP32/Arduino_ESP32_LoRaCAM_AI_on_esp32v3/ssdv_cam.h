#ifndef SSDV_CAM_H
#define SSDV_CAM_H

#if ARDUINO >= 100
 #include "Arduino.h"
#else
 #include "WProgram.h"
#endif

#include "ConfigSettings.h"
#include "RadioSettings.h"

#ifdef WITH_LORA_MODULE

#ifdef SX126X
  #include <SX126XLT.h>
  #include "SX126X_RadioSettings.h"
#endif

#ifdef SX127X
  #include <SX127XLT.h>
  #include "SX127X_RadioSettings.h"
#endif

#ifdef SX128X
  #include <SX128XLT.h>
  #include "SX128X_RadioSettings.h"
#endif

#ifdef SX126X
extern SX126XLT LT;
#endif

#ifdef SX127X
extern SX127XLT LT;
#endif

#ifdef SX128X
extern SX128XLT LT;
#endif
#endif

extern unsigned char DevAddr[4];

#ifdef WITH_SSDV_CAM

#include "common_cam.h"
#include "ssdv.h"
#include "rs8.h"

extern void blinkLed(uint8_t n, uint16_t t);

// take into account light change between snapshot, recommended.
//#define LUM_HISTO
//#define TEST_LUMINOSITY
#define DARK_THRESHOLD                    20

#define MIN_PKT_SIZE                      32
#define DEFAULT_MSS                       100
#define ENC_BUF_SIZE                      255   // max size of the serial packet
#define IMG_CHUNK_SIZE_FOR_SSDV           128   // size of the buffer feeding SSDV process 

// if you want to test without real LoRa transmission, you can increase the SSDV quality up to 7
#define DEFAULT_QUALITY_FACTOR            4

#ifdef WITH_LORA_MODULE
    #define MAX_PKT_SIZE                  235
    #define DEFAULT_LORA_MSS              80
    #define DEFAULT_LORA_QUALITY_FACTOR   3
#endif

// this is for debugging, process the embedded image array
//#define USE_TEST_JPG_ARRAY_TO_SSDV
//#define DISPLAY_SSDV_PACKETS

#ifdef USE_TEST_JPG_ARRAY_TO_SSDV
// Include the array
#include "esp32s3sense128x128_jpg_image_array.h"
#endif

void init_ssdv_cam();
int ssdv_encode_image(uint8_t* buf, size_t len, bool transmit);
#endif
#endif
