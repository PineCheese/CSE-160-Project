#include "../../includes/channels.h"
#include "../../includes/packet.h"
#include "../../includes/protocol.h"

module DistanceVectorP {
    provides interface DistanceVector;

    uses interface Receive;
    uses interface SimpleSend as Sender;
    uses interface AMPacket;
    uses interface NeighborTable;

    uses interface Timer<TMilli> as updateTimer;
    uses interface Timer<TMilli> as sendTimer;
    uses interface Timer<TMilli> as maintTimer;
    uses interface Timer<TMilli> as triggerTimer;
    uses interface Random;
}

implementation {
    // todo: routing table, advertisements, poison reverse, expiry.
    command void DistanceVector.start() {
        dbg(ROUTING_CHANNEL, "DV: start (stub)\n");
    }

    command bool DistanceVector.getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost) {
        return FALSE;
    }

    command void DistanceVector.printTable() {
        dbg(ROUTING_CHANNEL, "DV: routing table (stub)\n");
    }

    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        return msg;
    }

    #define NEIGHBORS 256 // Value to account for TinyOS' non dynamic memory allocation feature
    //To navigate to all nodes
    typedef struct {
        uint16_t addressDestination;
        uint16_t addressNextHop;
        uint16_t costDestination = 16; 
        uint16_t backupAddressNextHop; 
        uint16_t backupCostDestination = 16; 
    } forwardingTable;

    //Just an array to reference direct neighbors
    typedef struct {
        uint16_t address;
        uint16_t sequenceNumber;
    } directNeighbors;

    

    typedef nx_struct tupleRoute{
        nx_uint16_t address;
        nx_uint16_t nextHop;
        nx_uint8_t cost;
    }tupleRoute;
    #define MAXTuples = 4


    forwardingTable fTable[NEIGHBORS];
    directNeighbors nTable[NEIGHBORS];


    //Get all the current destinations from forwarding table, and send it
    command error_t DistanceVector.send(uint16_t dest){
        pack sendPackage
        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = 0;
        uint16_t destIndex = 256;
        for(uint16_t i = 0; i < NEIGHBORS; i++){
            if(nTable[i].address == dest){
                destIndex = nTable[i].address;
                i = NEIGHBORS;
            }
        }
        sendPackage.seq = nTable[destIndex].sequenceNumber;
        nTable[destIndex].sequenceNumber = nTable[destIndex].sequenceNumber + 1;
        sendPackage.protocol = protocol;
        //Rough sketch, will get the correct code for payload done in a bit
        pack payload // Need to fix
        uint8_t tuplesFilled = 0;
        tupleRoute tupleOfRoutes[4];
        for(uint16_t i = 0; i < NEIGHBORS; i++){
            uint16_t addressCurrent = fTable[i].addressDestination;
            if(addressCurrent == 0){
                // All neighbors appended
                i = NEIGHBORS;
               
            } else if(addressCurrent == dest) {
                // If the best route is back through the node requesting best route
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = dest; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = 16; // Acts like infinity
                tuplesFilled++;


            } else if(fTable[i].addressNextHop == dest){
                //If the best route is back through the node requesting best route
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = dest; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = 16; // Acts like infinity
                tuplesFilled++;
            } else {
                // Normal, will add cost on receiving end instead of here
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = fTable[i].addressNextHop; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = fTable[i].costDestination; // Acts like infinity
                tuplesFilled++;
            }
            if(tuplesFilled == 4){
                //Send a message every 4 tuples filled
                memcpy(sendPackage.payload, tupleOfRoutes, 20);
                call Sender.send(sendPackage, AM_BROADCAST_ADDR);
                tuplesFilled = 0;
            }
        }
        //Self route + broadcast the last few stuff needed
        tupleOfRoutes[tuplesFilled].address = TOS_NODE_ID;
        tupleOfRoutes[tuplesFilled].nextHop = TOS_NODE_ID;
        tupleOfRoutes[tuplesFilled].cost = 0;
        tuplesFilled++;
        memcpy(sendPackage.payload, tupleOfRoutes, tuplesFilled * 5);
        call Sender.send(sendPackage, AM_BROADCAST_ADDR);


    }


    //Request links, and then update
    command error_t DistanceVector.requestLinks(){
        for(uint16_t i = 0; i < NEIGHBORS; i++){
            if(nTable[i].address == 0){
                i = NEIGHBORS;
            } else {
                //Pretty much try getting the neighbors
                call DistanceVector.send(TOS_NODE_ID);
                //Need to cycle based on amount of tuples returned
                for(uint16_t j = 0; j < NEIGHBORS; j++){
                    //find the spot in the array
                    uint16_t fTablePosition = 0;
                    for(uint16_t k = 0; k < NEIGHBORS; k++){
                        if(fTable[k].addressDestination == /*whatever we compare to via the tuple returned */){
                            fTablePosition = k;
                            k = NEIGHBORS + 1;
                        }
                    }
                    //New neighbor to add to the table
                    if(fTablePosition == 0){
                        for(uint16_t k = 0; k < NEIGHBORS; k++){
                            if(fTable[k].addressDestination == 0){
                                fTablePosition = k;
                                k = NEIGHBORS;
                                fTable[fTablePosition].addressDestination = /*New address*/
                            }

                        }
                    }
                    if(fTable[fTablePosition].costDestination > 1 + /*returned cost value*/){
                        fTable[fTablePosition].backupAddressNextHop = fTable[fTablePosition].addressNextHop;
                        fTable[fTablePosition].backupCostDestination = fTable[fTablePosition].costDestination;
                        fTable[fTablePosition].costDestination = 1 + /*returned value*/
                        fTable[fTablePosition].addressNextHop = /*Returned from location*/
                        
                    } else if(fTable[fTablePosition].backupCostDestination > 1 + /*returned cost value*/ && fTable[fTablePosition].addressNextHop != /*Next hop*/){
                        //Only update if the next hop is different from our best route
                        fTable[fTablePosition].backupAddressNextHop = /*returned location*/;
                        fTable[fTablePosition].backupCostDestination = /*returned cost*/;
                    }
                    
                }
            }
        }
    }

    //IDEA: Neighbor Discovery will call the node, if it detects that the node has failed, it will call this one
    //When its called, it will cause the node to alter all routes which require this node which is now down
    command void DistanceVector.failedRoute(uint16_t node){
        //Find the node in forwarding table
        for(uint16_t i = 0; i < NEIGHBORS; i++){
            if(node == fTable[i].addressNextHop ){
                fTable[i].addressNextHop = fTable[i].backupAddressNextHop;
                fTable[i].costDestination = fTable[i].backupCostDestination;
                fTable[i].backupAddressNextHop = 0;
                fTable[i].backupCostDestination = 16;
            }
        }
    }

    command void DistanceVector.fillNeighbors(uint8_t *payload){
        //Self route
        nTable[0].address = TOS_NODE_ID;
        fTable[0].addressDestination = TOS_NODE_ID;
        fTable[0].nextHop = TOS_NODE_ID;
        fTable[0].costDestination = 0;
        //This is to fill in neighbors via neighbor discovery and should be ran FIRST
        //NOTE: Comparision needs to be set to amount of neighbors received from payload, not NEIGHBORS
        for(uint16_t i = 1; i < NEIGHBORS; i++){
            nTable[i].address = /*fill in*/;
            nTable[i].sequenceNumber = 0;
            fTable[i].addressDestination = /*fill in*/;
            fTable[i].nextHop = /*fill in*/;
            fTable[i].costDestination = 1;
        }
    }


    event void NeighborTable.neighborUp(uint16_t addr) {}
    event void NeighborTable.neighborDown(uint16_t addr) {}

    event void updateTimer.fired() {}
    event void sendTimer.fired() {}
    event void maintTimer.fired() {}
    event void triggerTimer.fired() {}
}