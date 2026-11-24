#include "../../includes/am_types.h"

configuration IPC {
    provides interface IP;
}

implementation {
    components IPP;
    IP = IPP.IP;

    components new AMReceiverC(AM_IP) as IPReceive;
    IPP.Receive -> IPReceive;
    components new SimpleSendC(AM_IP) as IPSender;
    IPP.Sender -> IPSender;

    components DistanceVectorC;
    IPP.DistanceVector -> DistanceVectorC;
}