#ifndef COMMON_CAM_H
#define COMMON_CAM_H

#define UCAM_ADDR1 0x2D
#define UCAM_ADDR2 0xAA

//#define USEREFIMAGE
#define DISPLAY_PKT
#define DISPLAY_ENCODE_STATS
// get and print stats for each packet sent
#define DISPLAY_PACKETIZATION_SEND_STATS
// get and print stats for eack packet packetized
#define DISPLAY_PACKETIZATION_STATS
// will periodically take a snapshot and transmit the image
//#define PERIODIC_IMG_TRANSMIT
// will periodically take a new reference image
//#define PERIODIC_REF_UPDATE
// this define will enable a snapshot at startup that will be used as reference image
// in this case, the behavior is fully automatic
//#define GET_PICTURE_ON_SETUP
// will insert the source addr in the image packet
//#define WITH_SRC_ADDR 

// use esp_light_sleep_start() instead of delay()
// use in "production mode" as the serial port is not available in light sleep
// so flashing needs to manually put the ESP32S3 in boot mode
//#define DELAY_WITH_LIGHT_SLEEP

// to get image transmission statistique on a dedicated device
// if LoRaCAM-AI addr is 2DAA, then the image stat device is by default 2EAA
#define TRANSMIT_IMAGE_INDICATION_WAZIGATE

#ifdef TRANSMIT_IMAGE_INDICATION_WAZIGATE
#define USE_XLPP
#include <xlpp.h>
#endif

#ifdef WITH_SRC_ADDR 
#define PREAMBLE_SIZE            5
#else
#define PREAMBLE_SIZE            4
#endif

#define MIN_INTER_PKT_TIME       500 // in ms
///////////////////////////////////////////////////////////////////////////////////////////////////////////
// if the inter-pkt time is set to MIN_INTER_PKT_TIME, then packets are sent back-to-back, as fast as possible
///////////////////////////////////////////////////////////////////////////////////////////////////////////
#define DEFAULT_INTER_PKT_TIME   MIN_INTER_PKT_TIME+4500
///////////////////////////////////////////////////////////////////////////////////////////////////////////

#define MIN_INTER_SNAPSHOT_TIME  5000 // in ms

#ifdef PERIODIC_IMG_TRANSMIT
// 1 image / min
// will be increased to 1 image / hour in main program
#define DEFAULT_INTER_SNAPSHOT_TIME  60 // in s
#else
// here it means that image will be sent only on intrusion detection
#define DEFAULT_INTER_SNAPSHOT_TIME  60 // in s
#endif

// CHANGE HERE THE THRESHOLD TO TUNE THE INTRUSION DETECTION PROCESS
///////////////////////////////////////////////////////////////////////////////////////////////////////////
#define PIX_THRES              55
#define INTRUSION_THRES        500
///////////////////////////////////////////////////////////////////////////////////////////////////////////

#endif
