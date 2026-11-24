#include "../../includes/am_types.h"

configuration TCPC {
    provides interface TCP;
}

implementation {
    components TCPP;
    TCP = TCPP.TCP;

    components IPC;
    TCPP.IP -> IPC;

    components new TimerMilliC() as slidingWindowOutTimer;
    TCPP.slidingWindowOutTimer -> slidingWindowOutTimer;

    components new TimerMilliC() as flowControlTimer;
    TCPP.flowControlTimer -> flowControlTimer;
}