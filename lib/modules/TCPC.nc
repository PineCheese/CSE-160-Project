#include "../../includes/am_types.h"

configuration TCPC {
    provides interface TCP;
}

implementation {
    components TCPP;
    TCP = TCPP.TCP;

    components DistanceVectorC;
    TCP.DistanceVector -> DistanceVectorC;

    components new TimerMilliC() as slidingWindowInTimer;
    TCPP.slidingWindowInTimer -> slidingWindowInTimer;

    components new TimerMilliC() as slidingWindowOutTimer;
    TCPP.slidingWindowOutTimer -> slidingWindowOutTimer;
}