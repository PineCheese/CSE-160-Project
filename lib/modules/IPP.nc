#include "../../includes/channels.h"
#include "../../includes/packet.h"
#include "../../includes/protocol.h"

module IPP {
    provides interface IP;

    uses interface Receive;
    uses interface SimpleSend as Sender;
    uses interface DistanceVector;
}

implementation {
    // todo: route lookup, TTL rules, local delivery, forwarding.
    uint16_t sequenceNumber = 0;
    command error_t IP.send(uint16_t dest, uint8_t protocol, uint8_t *payload) {
        pack sendPackage;
        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = 0;
        sendPackage.seq = sequenceNumber;
        sequenceNumber++;
        sendPackage.protocol = protocol;
        memcpy(sendPackage.payload, payload, PACKET_MAX_PAYLOAD_SIZE);

        // dbg(NEIGHBOR_CHANNEL, "Neighbor Discovery: originating seq %hhu -> dest %hhu\n", sequenceNumber, dest);
        sequenceNumber++;
        
        return call Sender.send(sendPackage, AM_BROADCAST_ADDR);
        dbg(ROUTING_CHANNEL, "IP: send to %hu (stub, dropped)\n", dest);
        return FAIL;
    }

    command error_t IP.sendWithTTL(uint16_t dest, uint8_t protocol, uint8_t ttl, uint8_t *payload) {
        dbg(ROUTING_CHANNEL, "IP: sendWithTTL to %hu (stub, dropped)\n", dest);
        return FAIL;
    }

    //Receives a packet, then calls Distance Vector get best route, which then calls back IP.send
    //IP send determines if a message should be delivered, or forwarded again

    // event void IP.receive(pack *myMsg){
    //     // call DistanceVector.getBestRoute(TOS_NODE_ID, myMsg);
    // }


    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        return msg;
    }

    event void DistanceVector.receive(pack *myMsg){
        // Temp to fix compile errors
    }

    
}