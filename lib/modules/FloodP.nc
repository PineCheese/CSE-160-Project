#include "../../includes/channels.h"

module FloodP {
    provides interface Flood;
}

implementation {

    command void Flood.called() {
        dbg(FLOODING_CHANNEL, "flooded.\n");
    }
}