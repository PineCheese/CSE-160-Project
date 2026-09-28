#include "../../includes/packet.h"

configuration FloodC {
    provides interface Flood;
}

implementation {
    components FloodP;
    Flood = FloodP.Flood;

    components new AMReceiverC(AM_PACK) as FloodReceive;
    FloodP.Receive -> FloodReceive;
    components new SimpleSendC(AM_PACK) as FloodSender;
    FloodP.Sender -> FloodSender;
    components new HashmapC(uint8_t, 64) as SeenPacketsC;
    FloodP.SeenPackets -> SeenPacketsC;
}