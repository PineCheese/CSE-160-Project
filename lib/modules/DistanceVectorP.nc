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
    uses interface Timer<TMilli> as distanceVectorTimer;
    uses interface Timer<TMilli> as delayTimer;
    uses interface Random;
}

implementation {
    // todo: routing table, advertisements, poison reverse, expiry.
    command void DistanceVector.start() {
        dbg(ROUTING_CHANNEL, "DV: start (stub)\n");
        //To let neighbor discovery finish executing its initial run through ideally
        call delayTimer.startOneShot(5000); // have an event
    }
    
    event void distanceVectorTimer.fired(){
        dbg(ROUTING_CHANNEL, "DV: distanceVectorTimer fired\n");
        call DistanceVector.requestLinks();
    }

    event void delayTimer.fired(){
        dbg(ROUTING_CHANNEL, "DV: delayTimer fired(5 second delay)\n");
        call distanceVectorTimer.startPeriodic(500 + (uint16_t) (call Random.rand16()%500));
        //Blank intentionally to help with delay
    }

    command bool DistanceVector.getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost) {
        dbg(ROUTING_CHANNEL, "DV: getRoute(%hu) called\n", dest);
        return FALSE;
    }

    
    
    //To navigate to all nodes
    typedef struct {
        //Both costs need to be 16, so keep that in mind
        uint16_t addressDestination;
        uint16_t addressNextHop;
        uint16_t costDestination; 
        uint16_t backupAddressNextHop; 
        uint16_t backupCostDestination; 
    } forwardingTable;
    
    //Just an array to reference direct neighbors
    typedef struct {
        uint16_t address;
        uint16_t sequenceNumber;
        uint8_t active;
    } directNeighbors;
    
    
    
    typedef nx_struct tupleRoute{
        nx_uint16_t address;
        nx_uint16_t nextHop;
        nx_uint8_t cost;
    }tupleRoute;
    #define MAXTuples 4
    
    #define NEIGHBORS 256 // Value to account for TinyOS' non dynamic memory allocation feature
    
    
    
    uint16_t totalNeighbors = 1;
    forwardingTable fTable[NEIGHBORS];
    directNeighbors nTable[NEIGHBORS];
    tupleRoute tupleOfRoutes[4]; // Will constantly change as the code runs
    tupleRoute bestTuple[1];
    bool routingTableInitialized = FALSE;//added
    
    command void DistanceVector.receivedTuple(pack* myMsg){
        tupleRoute received[MAXTuples];
        
        // if (len < sizeof(pack)) {
        //     return msg;
        // }
        
        // if (myMsg->protocol != PROTOCOL_ROUTINGPING) {
        //     return msg;
        // }

        uint16_t j = 0;
        uint16_t k = 0;
        uint16_t fTablePosition = 0;//change here
        uint16_t address = 0;
        uint16_t nextHop = 0;
        uint8_t cost = 16;

        memcpy(received, myMsg->payload, sizeof(received));
        dbg(ROUTING_CHANNEL, "RECEIVED TUPLE\n");
        //Need to cycle based on amount of tuples returned, max 4 times possible
        dbg(ROUTING_CHANNEL, "DV: advert from %hu\n", myMsg->src);
        for(j = 0; j < 4; j++){
            //find the spot in the 
            
            address = received[j].address;
            nextHop = received[j].nextHop; // This is basically the source
            cost = received[j].cost;
            
            // address = received[j].address;
            // nextHop = received[j].nextHop;
            
            dbg(ROUTING_CHANNEL, "DV: got tuple dest %hu nextHop %hu cost %hhu\n", address, nextHop, cost);
            fTablePosition = 0;
            //Non full array
            if(address == 0){
                j = 4;
                break;
            }
            for(k = 0; k < NEIGHBORS; k++){
                if(fTable[k].addressDestination == address){
                    fTablePosition = k;
                    k = NEIGHBORS + 1;
                }
            }
            //New dest to add to the table
            if(fTablePosition == 0){
                for(k = 0; k < NEIGHBORS; k++){
                    if(fTable[k].addressDestination == 0){
                        fTablePosition = k;
                        k = NEIGHBORS;
                        fTable[fTablePosition].addressDestination = address;
                        fTable[fTablePosition].addressNextHop = nextHop;
                        fTable[fTablePosition].costDestination = cost;
                    }
    
                }
            }
            if(address == TOS_NODE_ID){
                //If advertised its own route, it will just ignore it
            } else if(fTable[fTablePosition].addressDestination == address && fTable[fTablePosition].addressNextHop == nextHop && fTable[fTablePosition].costDestination < cost){
                //If a route went down that isnt the neighbor but still uses it as next hop
                if(cost + 1 < fTable[fTablePosition].backupCostDestination){

                    fTable[fTablePosition].costDestination = cost + 1;
                } else {
                    fTable[fTablePosition].costDestination = fTable[fTablePosition].backupCostDestination;
                    fTable[fTablePosition].addressNextHop = fTable[fTablePosition].backupAddressNextHop;
                    if(cost == 16){
                        fTable[fTablePosition].backupAddressNextHop = 0;
                        fTable[fTablePosition].backupCostDestination = 16;
                    } else {

                        fTable[fTablePosition].backupAddressNextHop = address;
                        fTable[fTablePosition].backupCostDestination = cost;
                    }
                }

            } else if(fTable[fTablePosition].addressDestination == address && fTable[fTablePosition].backupAddressNextHop == nextHop && fTable[fTablePosition].backupCostDestination < cost + 1){
                // fTable[fTablePosition].backupAddressNextHop = address;
                if(cost == 16){
                    fTable[fTablePosition].backupAddressNextHop = nextHop;
                    fTable[fTablePosition].backupCostDestination = cost;
                } else {
                    fTable[fTablePosition].backupCostDestination = cost;
                }
            }   else if(fTable[fTablePosition].costDestination > 1 + cost){
                //Only move to backup if we are finding a new next hop
                //double check
                if(nextHop != fTable[fTablePosition].addressNextHop){
                    fTable[fTablePosition].backupAddressNextHop = fTable[fTablePosition].addressNextHop;
                    fTable[fTablePosition].backupCostDestination = fTable[fTablePosition].costDestination;
                }
                fTable[fTablePosition].costDestination = cost; //change here
                fTable[fTablePosition].addressNextHop = nextHop;
                
            } else if(fTable[fTablePosition].backupCostDestination > cost && fTable[fTablePosition].addressNextHop != nextHop){ //change here
                //Only update if the next hop is different from our best route
                fTable[fTablePosition].backupAddressNextHop = nextHop;
                fTable[fTablePosition].backupCostDestination = cost + 1;
            }
            dbg(ROUTING_CHANNEL, "DV: after tuple: route to %hu via %hu cost %hu (backup via %hu cost %hu)\n", fTable[fTablePosition].addressDestination, fTable[fTablePosition].addressNextHop, fTable[fTablePosition].costDestination, fTable[fTablePosition].backupAddressNextHop, fTable[fTablePosition].backupCostDestination);
            
        }
    }

    
    command void DistanceVector.printTable() {
        //Prints Forwarding Table
        uint16_t i = 0;
        // dbg(ROUTING_CHANNEL, "DV: ---- routing table of node %hu ----\n", TOS_NODE_ID);
        for(i = 0; i < NEIGHBORS; i++){
            if(fTable[i].addressDestination == 0){
                i = NEIGHBORS;
            } else {

                // dbg(ROUTING_CHANNEL, "DV: Destination: %hhu Next-Hop: %hhu Cost: %hhu Backup-Next-Hop: %hhu Backup-Cost: %hhu\n", fTable[i].addressDestination, fTable[i].addressNextHop, fTable[i].costDestination, fTable[i].backupAddressNextHop, fTable[i].backupCostDestination);
            }
        }
    }

    //Get all the current destinations from forwarding table, and send it
    command error_t DistanceVector.send(uint16_t dest){
        pack sendPackage;
        uint16_t destIndex = 256;
        uint16_t i = 0;
        uint8_t tuplesFilled = 0;
        
        // dbg(ROUTING_CHANNEL, "DV: building advert for neighbor %hu\n", dest);
        
        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = 0;
        
        for (i = 0; i < NEIGHBORS; i++) {
            if (nTable[i].address == dest) {
                destIndex = i;
                break;
            }
        }
        
        // Stop if the destination wasn't found.
        if (destIndex == NEIGHBORS) {
            return FAIL;
        }
        
        sendPackage.seq = nTable[destIndex].sequenceNumber;
        nTable[destIndex].sequenceNumber++;

        sendPackage.protocol = PROTOCOL_ROUTINGPING;
 

        for(i = 0; i < NEIGHBORS; i++){
            uint16_t addressCurrent = fTable[i].addressDestination;
            if(addressCurrent == 0){
                // All neighbors appended
                i = NEIGHBORS;
               
            } else if(addressCurrent == TOS_NODE_ID){
                tupleOfRoutes[tuplesFilled].address = TOS_NODE_ID;
                tupleOfRoutes[tuplesFilled].nextHop = TOS_NODE_ID; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = 0;
                dbg(ROUTING_CHANNEL, "DV: to %hu  tuple dest %hu cost 0 because Self-Route\n", dest, addressCurrent);
                tuplesFilled++;
            } else if(addressCurrent == dest) {
                // If the best route is back through the node requesting best route
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = TOS_NODE_ID; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = 16; // Acts like infinity
                dbg(ROUTING_CHANNEL, "DV: to %hu  tuple dest %hu cost 16 (poison reverse)\n", dest, addressCurrent);
                tuplesFilled++;

                
            } else if(fTable[i].addressNextHop == dest){
                //If the best route is back through the node requesting best route
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = TOS_NODE_ID; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = 16; // Acts like infinity
                dbg(ROUTING_CHANNEL, "DV: to %hu  tuple dest %hu cost 16 (poison reverse) due to next hop\n", dest, addressCurrent); 
                tuplesFilled++;
            } else {
                // Normal, will add cost on receiving end instead of here
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = TOS_NODE_ID; 
                tupleOfRoutes[tuplesFilled].cost = fTable[i].costDestination; 
                dbg(ROUTING_CHANNEL, "DV: to %hu  tuple dest %hu cost %hu\n", dest, addressCurrent, fTable[i].costDestination);
                tuplesFilled++;
            }
            if(tuplesFilled == 4){
                //Send a message every 4 tuples filled
                memcpy(sendPackage.payload, tupleOfRoutes, 20);
                dbg(ROUTING_CHANNEL, "DV: sending a FULL packet of 4 tuples (advert for %hu)\n", dest); 
                call Sender.send(sendPackage, dest);
                tuplesFilled = 0;
            }
        }
        //Self route should not be needed to be advertised now
        // tupleOfRoutes[tuplesFilled].address = TOS_NODE_ID;
        // tupleOfRoutes[tuplesFilled].nextHop = TOS_NODE_ID;
        // tupleOfRoutes[tuplesFilled].cost = 0;
        // tuplesFilled++;
        //Ensure any "overflow" spots are set to 0 so that old data doesnt get sent
        for(i = 3; i >= tuplesFilled; i--){
            tupleOfRoutes[tuplesFilled].address = 0;
            tupleOfRoutes[tuplesFilled].nextHop = 0;
            tupleOfRoutes[tuplesFilled].cost = 16;
        }
        memcpy(sendPackage.payload, tupleOfRoutes, 20);
        // dbg(ROUTING_CHANNEL, "DV: sending LAST packet with self route (advert for %hu)\n", dest);
        call Sender.send(sendPackage, dest);


    }


    //Request links, and then update (advertisement)
    command void DistanceVector.requestLinks(){
        uint16_t i = 0;
        // uint16_t j = 0;
        // uint16_t k = 0;
        // uint16_t fTablePosition = 0;
        for(i = 0; i < NEIGHBORS; i++){
            if(nTable[i].address == 0){
                //Requested from all neighbors
                i = NEIGHBORS;
            } else {
                if(nTable[i].active == 1 && nTable[i].address != TOS_NODE_ID){

                    //Only call neighbors which are active
                    // dbg(ROUTING_CHANNEL, "DV: requestLinks -> advert for neighbor %hu (but send() is given TOS_NODE_ID)\n", nTable[i].address);
                    call DistanceVector.send(nTable[i].address);
                }
            }
        }
    }

    // the ip packet
    command error_t DistanceVector.getBestRoute(uint16_t dest){
        uint16_t i = 0;
        pack sendPackage;
        sendPackage.src = TOS_NODE_ID;
        sendPackage.dest = dest;
        sendPackage.TTL = 0;
        sendPackage.protocol = PROTOCOL_IPBESTROUTE;
        bestTuple[0].nextHop = 0;
        bestTuple[0].address = 0;
        bestTuple[0].cost = 16;
        for(i = 0; i < NEIGHBORS; i++){
            if(fTable[i].addressDestination == dest){
                bestTuple[0].cost = fTable[i].costDestination;
                bestTuple[0].address = fTable[i].addressDestination;
                bestTuple[0].nextHop = fTable[i].addressNextHop;
                i = NEIGHBORS;
            }
        }

        memcpy(sendPackage.payload, bestTuple, 4);
        call Sender.send(sendPackage, AM_BROADCAST_ADDR);

    }

    //IDEA: Neighbor Discovery will call the node, if it detects that the node has failed, it will call this one
    //When its called, it will cause the node to alter all routes which require this node which is now down
    // This is purely for if its direct neighbor to a route that went down
    command void DistanceVector.failedRoute(uint16_t node){
        //Find the node in forwarding table
        uint16_t i = 0;
        for(i = 0; i < NEIGHBORS; i++){
            if(nTable[i].address == node){
                nTable[i].active = 0;
                i = NEIGHBORS;
                dbg(ROUTING_CHANNEL, "DV: Route %hhu went down\n", nTable[i].address);
            }
        }
        dbg(ROUTING_CHANNEL, "DV: failedRoute(%hu)\n", node);
        for(i = 0; i < NEIGHBORS; i++){
            if(node == fTable[i].addressNextHop ){
                fTable[i].addressNextHop = fTable[i].backupAddressNextHop;
                fTable[i].costDestination = fTable[i].backupCostDestination;
                fTable[i].backupAddressNextHop = 0;
                fTable[i].backupCostDestination = 16;
                dbg(ROUTING_CHANNEL, "DV: route to %hu now via %hu cost %hu (after failure of %hu)\n", fTable[i].addressDestination, fTable[i].addressNextHop, fTable[i].costDestination, node); 
            }
        }
    }
    
    //Find the position in neighbor table
    command void DistanceVector.routeBackUp(uint16_t node){
        uint16_t i = 0;
        for(i = 0; i < NEIGHBORS; i++){
            if(nTable[i].address == node){
                nTable[i].active = 1;
                i = NEIGHBORS;
                dbg(ROUTING_CHANNEL, "DV: Route %hhu back up\n", nTable[i].address);
            }
        }
    }
/*
    command void DistanceVector.fillNeighbors(uint16_t node){
        uint16_t i = 0;
        uint16_t j = 2;
        uint16_t address = 0;
        uint16_t nextHop = 0;
        uint8_t cost = 16;
        uint16_t payloadIndex = 0;
        for(i = 0; i < NEIGHBORS; i++){
            //Initializing infinity in the array
            if(fTable[i].addressDestination == 0){

                fTable[i].costDestination = 16;
                fTable[i].backupCostDestination = 16;
            }
        }
        //Self route
        nTable[0].address = TOS_NODE_ID;
        nTable[0].active = 1;
        fTable[0].addressDestination = TOS_NODE_ID;
        fTable[0].addressNextHop = TOS_NODE_ID;
        fTable[0].costDestination = 0;
        // dbg(ROUTING_CHANNEL, "DV: route to %hu now via %hu cost %hu (after failure of %hu)\n", fTable[i].addressDestination, fTable[i].addressNextHop, fTable[i].costDestination, TOS_NODE_ID); 

        //Will only be filled one at a time so only 5 bytes
        // memcpy(tupleOfRoutes, myMsg->payload, 5);
        //This is to fill in neighbors via neighbor discovery and should be ran FIRST
        //NOTE: Comparision needs to be set to amount of neighbors received from payload, not NEIGHBORS
        nTable[totalNeighbors].address = node;
        nTable[totalNeighbors].sequenceNumber = 0;
        nTable[totalNeighbors].active = 1;
        fTable[totalNeighbors].addressDestination = node;
        fTable[totalNeighbors].addressNextHop = node;
        fTable[totalNeighbors].costDestination = 1;
        dbg(ROUTING_CHANNEL, "DV: direct neighbor %hu added, cost 1, next hop %hu\n", fTable[totalNeighbors].addressDestination, fTable[totalNeighbors].addressNextHop);
        totalNeighbors++;
        // for(i = 1; i < j; i++){
        //     if(nTable[i].address != 0){
        //         i++;
        //         j++;
        //     } else {

        //         nTable[i].address = node;
        //         nTable[i].sequenceNumber = 0;
        //         nTable[i].active = 1;
        //         fTable[i].addressDestination = node;
        //         fTable[i].addressNextHop = node;
        //         fTable[i].costDestination = 1;
        //         payloadIndex++;
        //     }
        // }
    }
*/
command void DistanceVector.fillNeighbors(uint16_t node) {
    uint16_t i;
    uint16_t emptyIndex = NEIGHBORS;
    uint16_t fTableIndex = NEIGHBORS;

    // Initialize the routing table only once
    if (!routingTableInitialized) {
        for (i = 0; i < NEIGHBORS; i++) {
            fTable[i].addressDestination = 0;
            fTable[i].addressNextHop = 0;
            fTable[i].costDestination = 16;
            fTable[i].backupAddressNextHop = 0;
            fTable[i].backupCostDestination = 16;

            nTable[i].address = 0;
            nTable[i].sequenceNumber = 0;
            nTable[i].active = 0;
        }

        // Add our own route
        fTable[0].addressDestination = TOS_NODE_ID;
        fTable[0].addressNextHop = TOS_NODE_ID;
        fTable[0].costDestination = 0;

        nTable[0].address = TOS_NODE_ID;
        nTable[0].active = 1;

        routingTableInitialized = TRUE;
    }

    // Don't insert the same neighbor twice
    for (i = 0; i < NEIGHBORS; i++) {
        if (nTable[i].address == node) {
            return;
        }
    }

    // Find an empty neighbor-table slot
    for (i = 1; i < NEIGHBORS; i++) {
        if (nTable[i].address == 0) {
            emptyIndex = i;
            break;
        }
    }

    if (emptyIndex == NEIGHBORS) {
        dbg(ROUTING_CHANNEL, "DV: neighbor table full\n");
        return;
    }

    // Insert the neighbor
    nTable[emptyIndex].address = node;
    nTable[emptyIndex].sequenceNumber = 0;
    nTable[emptyIndex].active = 1;

    // Add its direct route
    fTable[emptyIndex].addressDestination = node;
    fTable[emptyIndex].addressNextHop = node;
    fTable[emptyIndex].costDestination = 1;
    fTable[emptyIndex].backupAddressNextHop = 0;
    fTable[emptyIndex].backupCostDestination = 16;

    dbg(ROUTING_CHANNEL, "DV: direct neighbor %hu added, cost 1, next hop %hu\n", node, node);
}
    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        pack *myMsg = (pack*)payload;
        if(myMsg->protocol == PROTOCOL_ROUTINGPING){
            call DistanceVector.receivedTuple(myMsg);
        } else {

            signal DistanceVector.receive(msg);
        }
        return msg;
    }
    // call back 
    // command void DistanceVector.receive(pack *myMsg){
        
    //     tupleRoute received[4];
    //     uint16_t j = 0;
    //     uint16_t k = 0;
    //     uint16_t fTablePosition = 0;
    //     uint16_t address = 0;
    //     uint16_t nextHop = 0;
    //     uint8_t cost = 16;
    
    //     memcpy(received, myMsg->payload, 20);
    //     //Need to cycle based on amount of tuples returned, max 4 times possible
    //     dbg(ROUTING_CHANNEL, "DV: advert from %hu\n", myMsg->src);
    //     for(j = 0; j < 4; j++){
    //         //find the spot in the array
    //         address = received[j].address;
    //         nextHop = received[j].nextHop;
    //         cost = received[j].cost;
    //         dbg(ROUTING_CHANNEL, "DV: got tuple dest %hu nextHop %hu cost %hhu\n", address, nextHop, cost);
    //         fTablePosition = 0;
    //         //Non full array
    //         if(address == 0){
    //             j = 4;
    //             break;
    //         }
    //         for(k = 0; k < NEIGHBORS; k++){
    //             if(fTable[k].addressDestination == address){
    //                 fTablePosition = k;
    //                 k = NEIGHBORS + 1;
    //             }
    //         }
    //         //New dest to add to the table
    //         if(fTablePosition == 0){
    //             for(k = 0; k < NEIGHBORS; k++){
    //                 if(fTable[k].addressDestination == 0){
    //                     fTablePosition = k;
    //                     k = NEIGHBORS;
    //                     fTable[fTablePosition].addressDestination = address;
    //                     // fTable[fTablePosition].addressNextHop = nextHop;
    //                     // fTable[fTablePosition].costDestination = cost;
    //                 }
    
    //             }
    //         }
    //         //If a route went down that isnt the neighbor
            
    //         if(fTable[fTablePosition].addressDestination == address && fTable[fTablePosition].addressNextHop == nextHop && fTable[fTablePosition].costDestination < cost){
    //             fTable[fTablePosition].costDestination = fTable[fTablePosition].backupCostDestination;
    //             fTable[fTablePosition].addressNextHop = fTable[fTablePosition].backupAddressNextHop;
    //             fTable[fTablePosition].backupAddressNextHop = 0;
    //             fTable[fTablePosition].backupCostDestination = 16;

    //         } else if(fTable[fTablePosition].addressDestination == address && fTable[fTablePosition].backupAddressNextHop == nextHop && fTable[fTablePosition].backupCostDestination < cost){
    //             fTable[fTablePosition].backupAddressNextHop = address;
    //             fTable[fTablePosition].backupCostDestination = cost;
    //         }   else if(fTable[fTablePosition].costDestination > 1 + cost){
    //             //Only move to backup if we are finding a new next hop
    //             //double check
    //             if(nextHop != fTable[fTablePosition].addressNextHop){
    //                 fTable[fTablePosition].backupAddressNextHop = fTable[fTablePosition].addressNextHop;
    //                 fTable[fTablePosition].backupCostDestination = fTable[fTablePosition].costDestination;
    //             }
    //             fTable[fTablePosition].costDestination = 1 + cost;
    //             fTable[fTablePosition].addressNextHop = nextHop;
                
    //         } else if(fTable[fTablePosition].backupCostDestination > 1 + cost && fTable[fTablePosition].addressNextHop != nextHop){
    //             //Only update if the next hop is different from our best route
    //             fTable[fTablePosition].backupAddressNextHop = nextHop;
    //             fTable[fTablePosition].backupCostDestination = cost;
    //         }
    //         dbg(ROUTING_CHANNEL, "DV: after tuple: route to %hu via %hu cost %hu (backup via %hu cost %hu)\n", fTable[fTablePosition].addressDestination, fTable[fTablePosition].addressNextHop, fTable[fTablePosition].costDestination, fTable[fTablePosition].backupAddressNextHop, fTable[fTablePosition].backupCostDestination);
            
    //     }
    // }
    //IDEA: Neighbor Discovery will call the node, if it detects that the node has failed, it will call this one
    //When its called, it will cause the node to alter all routes which require this node which is now down
    // This is purely for if its direct neighbor to a route that went down



    event void NeighborTable.neighborUp(uint16_t addr) {
        dbg(ROUTING_CHANNEL, "DV: neighborUp %hu\n", addr);
    }
    event void NeighborTable.neighborDown(uint16_t addr) {
        dbg(ROUTING_CHANNEL, "DV: neighborDown %hu\n", addr);
    }
    
    event void updateTimer.fired() {}
    event void sendTimer.fired() {}
    event void maintTimer.fired() {}
    event void triggerTimer.fired() {}
}