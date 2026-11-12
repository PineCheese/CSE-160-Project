#include "../../includes/am_types.h"

configuration TCPC {
    provides interface TCP;
}

implementation {
    components TCPP;
    TCP = TCPP.TCP;

    components DistanceVectorC;
    TCP.DistanceVector -> DistanceVectorC;
}