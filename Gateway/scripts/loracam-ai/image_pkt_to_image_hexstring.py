# usage: python image_pkt_to_image_hexstring.py 2026-03-18-08-55-44-image-pkt.txt
#   - this simple script takes as input a txt file where each line is the raw content
#     of image pkt received by the WaziGate
#   - it removes the 4-byte header and outputs to default stdout
#   - if CRAN_ENCODING, the output can be saved directly into a file that be can
#     decoded with decode_to_bmp
#   - if SSDV, the output can be saved into a file then processed with xxd to produce
#     the binary version that can then be processed with ssdv -d.
#
import re
import sys

file = open(sys.argv[1], 'r')
lines = file.readlines()	

prefix = lines[0][:2]
Q = lines[0][4:6].upper()
nPktHex = hex(len(lines)).upper()[2:]

if lines[0][8:12].upper() == "5567" or lines[0][8:12].upper() == "5566":
    # SSDV packet
    # e.g. fc0004645567A1307239000000080802000000A351C830A7148431073524...  
    image_type = "ssdv"
else:
    # CRAN_ENCODING packet
    # e.g. fc0014270000d7da81ceded83adfb2571df54633d965523f356f2e1c50b2ddf09d69ba881170869996c41e
    image_type = "cran"           
    image_header = "00"+nPktHex+" 0080 0080 00" + Q + " "
    print(image_header, end='')
    
for line in lines:			
		line = line[6:].replace('\n', '').replace('\r', '')
		if image_type == "cran":
		    # insert a space between each byte --> 27 00 00 d7 da ...
		    output_string = re.sub(r'(.{2})', r'\1 ', line)
		    print("00"+output_string.upper(), end='')
		else:
		    print(line[2:].upper(), end='')

print("\n")	    
file.close()		    