#include "../../includes/channels.h"
#include "../../includes/packet.h"
#include "../../includes/protocol.h"

module FloodP {
    provides interface Flood;

    uses interface Receive;
    uses interface SimpleSend as Sender;
    uses interface Hashmap<uint8_t> as SeenPackets;
}

implementation {
    /*
    command void Flood.called() {
        dbg(FLOODING_CHANNEL, "flooded.\n");
    }
    */
    uint16_t sequenceNumber = 0;

    uint32_t makeSeenKey(uint16_t src, uint16_t seq) {
        return (((uint32_t) src) << 16) | (uint32_t) seq;
    }

    command error_t Flood.send(uint16_t dest, uint8_t protocol, uint8_t *payload) {
        pack sendPackage;
        uint32_t key;

        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = MAX_TTL;
        sendPackage.seq = sequenceNumber;
        sendPackage.protocol = protocol;
        memcpy(sendPackage.payload, payload, PACKET_MAX_PAYLOAD_SIZE);

        key = makeSeenKey(TOS_NODE_ID, sequenceNumber);
        call SeenPackets.insert(key, 1);

        dbg(FLOODING_CHANNEL, "Flooding: originating seq %hhu -> dest %hhu\n", sequenceNumber, dest);
        sequenceNumber++;

        return call Sender.send(sendPackage, AM_BROADCAST_ADDR);
    }

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        pack* myMsg;

        if (len != sizeof(pack)) {
            // dbg(GENERAL_CHANNEL, "Unknown Packet Type %d\n", len);
            return msg;
        }

        myMsg = (pack*) payload;

        if (myMsg -> protocol == PROTOCOL_PING || myMsg -> protocol == PROTOCOL_PINGREPLY) {
            uint32_t key = makeSeenKey(myMsg -> src, myMsg -> seq);
            if (call SeenPackets.contains(key)) {
                // dbg(FLOODING_CHANNEL, "Flooding: dropping duplicate seq %hhu from %hhu\n", myMsg -> seq, myMsg -> src);
                return msg;
            }
            call SeenPackets.insert(key, 1);

            dbg(FLOODING_CHANNEL, "Flooding: received seq %hhu from %hhu at %hhu (TTL %hhu)\n", myMsg -> seq, myMsg -> src, TOS_NODE_ID, myMsg -> TTL);

            if (myMsg -> dest == TOS_NODE_ID || myMsg -> dest == AM_BROADCAST_ADDR) {
                signal Flood.receive(myMsg);
            }

            if (myMsg -> dest != TOS_NODE_ID && myMsg -> dest != AM_BROADCAST_ADDR) {
                if (myMsg -> TTL > 0) {
                    pack forwardPackage = *myMsg;
                    forwardPackage.TTL = myMsg -> TTL - 1;
                    dbg(FLOODING_CHANNEL, "Flooding: forwarding seq %hhu from %hhu, new TTL %hhu\n", myMsg -> seq, myMsg -> src, forwardPackage.TTL);
                    call Sender.send(forwardPackage, AM_BROADCAST_ADDR);
                } 
                else {
                    // dbg(FLOODING_CHANNEL, "Flooding: TTL expired for seq %hhu from %hhu, dropping\n", myMsg -> seq, myMsg -> src);
                }
            }
        //return msg;
        }
    return msg;
    }
}