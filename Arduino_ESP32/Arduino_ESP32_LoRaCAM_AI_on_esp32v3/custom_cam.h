#ifndef CUSTOM_CAM_H
#define CUSTOM_CAM_H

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

#ifdef WITH_CUSTOM_CAM

#include "common_cam.h"

extern void blinkLed(uint8_t n, uint16_t t);

// use the new image encoding scheme, DO NOT CHANGE
#define CRAN_NEW_CODING

//#define ALLOCATE_DEDICATED_INIMAGE_BUFFER
#define SHORT_COMPUTATION

//#define DISPLAY_FILLPKT
//#define DISPLAY_BLOCK
// take into account light change between snapshot, recommended.
//#define LUM_HISTO
//#define TEST_LUMINOSITY
#define DARK_THRESHOLD          20

#define MIN_PKT_SIZE                  32
#define DEFAULT_MSS                   90

#define DEFAULT_QUALITY_FACTOR        20

#ifdef WITH_LORA_MODULE
    #define MAX_PKT_SIZE                  238
    #define DEFAULT_LORA_MSS              40 //MAX_PKT_SIZE
    #define DEFAULT_LORA_QUALITY_FACTOR   DEFAULT_QUALITY_FACTOR
#endif

// the size of data to store one line
// currently, 240x240 is the maximum
#ifdef CAM_RES240X240
#define CAMDATA_LINE_SIZE     240
#else
#define CAMDATA_LINE_SIZE     128
#endif

#define CAMDATA_LINE_NUMBER   1
#define DISPLAY_CAM_DATA_SIZE 12

// From https://github.com/espressif/esp32-camera/blob/master/conversions/to_bmp.c
//
static const int BMP_HEADER_LEN = 54;

typedef struct {
    uint32_t filesize;
    uint32_t reserved;
    uint32_t fileoffset_to_pixelarray;
    uint32_t dibheadersize;
    int32_t width;
    int32_t height;
    uint16_t planes;
    uint16_t bitsperpixel;
    uint32_t compression;
    uint32_t imagesize;
    uint32_t ypixelpermeter;
    uint32_t xpixelpermeter;
    uint32_t numcolorspallette;
    uint32_t mostimpcolor;
} bmp_header_t;

///////////////////////////////////////////////////////////////////////////////////

void init_custom_cam();
void set_mss(uint8_t mss);
void set_quality_factor(uint8_t Q);
int custom_encode_image(uint8_t* buf, bool transmit);
#endif
#endif
