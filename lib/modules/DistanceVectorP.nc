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
    uses interface Timer<TMilli> as fTableTimer;
    uses interface Random;
}

implementation {
    // todo: routing table, advertisements, poison reverse, expiry.
    command void DistanceVector.start() {
        dbg(ROUTING_CHANNEL, "DV: start (stub)\n");
        //To let neighbor discovery finish executing its initial run through ideally
        call delayTimer.startOneShot(5000); // have an event
        // call fTableTimer.startOneShot(12000);
    }
    
    event void fTableTimer.fired(){
        call DistanceVector.printTable();
    }

    event void distanceVectorTimer.fired(){
        dbg(ROUTING_CHANNEL, "DV: distanceVectorTimer fired\n");
        call DistanceVector.requestLinks();
    }

    event void delayTimer.fired(){
        dbg(ROUTING_CHANNEL, "DV: delayTimer fired(5 second delay)\n");
        call distanceVectorTimer.startPeriodic(3000 + (uint16_t) (call Random.rand16()%2000)); // FIX 1: one advert round every 3-5 s (was 0.5-1 s: filled the send queue)
        call maintTimer.startPeriodic(1000); //check table once per second
    }

    //To navigate to all nodes
    typedef struct {
        //Both costs need to be 16, so keep that in mind
        uint16_t addressDestination;
        uint16_t addressNextHop;
        uint16_t costDestination; 
        uint16_t backupAddressNextHop; 
        uint16_t backupCostDestination;
        uint32_t lastRefresh;
        uint32_t backupRefresh;
        uint32_t withdrawStart;

    } forwardingTable;
    
    //Just an array to reference direct neighbors
    typedef struct {
        uint16_t address;
        uint16_t sequenceNumber;
        uint16_t sequenceNumberReceived;
        uint8_t active;
    } directNeighbors;
    
    typedef nx_struct tupleRoute{
        nx_uint16_t address;
        nx_uint16_t nextHop;
        nx_uint8_t cost;
    }tupleRoute;
    
    #define MAXTuples 4  
    #define NEIGHBORS 256 // Value to account for TinyOS' non dynamic memory allocation feature
    #define ROUTE_TIMEOUT_MS 30000
    #define SEQ_WINDOW 3
    #define WITHDRAW_MS 30000
    
    uint16_t totalNeighbors = 1;
    forwardingTable fTable[NEIGHBORS];
    directNeighbors nTable[NEIGHBORS];
    tupleRoute tupleOfRoutes[4]; // Will constantly change as the code runs
    tupleRoute bestTuple[1];
    bool routingTableInitialized = FALSE;//added

    command bool DistanceVector.getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost) {
        uint16_t i = 0;
        for(i = 0; i < NEIGHBORS; i++) {
            if(fTable[i].addressDestination == 0) {
                //break;
                continue;
            }
            if(fTable[i].addressDestination == dest) {
                if(fTable[i].costDestination >=16 || fTable[i].addressNextHop == 0) {
                    return FALSE;
                }
                *nextHop = fTable[i].addressNextHop;
                *cost = (uint8_t) fTable[i].costDestination;
                return TRUE;
            }
        }
        return FALSE;
    }
    
    command void DistanceVector.receivedTuple(pack* myMsg){
        tupleRoute received[MAXTuples];
        
        // if (len < sizeof(pack)) {
        //     return msg;
        // }
        
        // if (myMsg->protocol != PROTOCOL_ROUTINGPING) {
        //     return msg;
        // }

        //uint16_t i = 0;
        uint16_t nTablePosition = 0;
        uint16_t j = 0;
        uint16_t k = 0;
        uint16_t fTablePosition = 0;//change here
        uint16_t address = 0;
        uint16_t nextHop = 0;
        uint8_t cost = 16;
        uint16_t tmpNext = 0;   // FIX 5 (used when switching to the backup)
        uint16_t tmpCost = 0;   // FIX 5
        uint32_t now = 0;
        uint32_t tmpTime = 0;
        
        // FIX 2: only accept an advert that is for me, from a neighbor that is currently up
        if(myMsg->protocol != PROTOCOL_ROUTINGPING || myMsg->dest != TOS_NODE_ID){
            return;
        }
        for(k = 0; k < NEIGHBORS; k++){
            if(nTable[k].address == myMsg->src && nTable[k].active == 1){
                break;
            }
        }
        if(k == NEIGHBORS){
            return;
        }

        now = call maintTimer.getNow();
        
        memcpy(received, myMsg->payload, sizeof(received));
        //Check if its a late packet
        /*
        for(i = 0; i < NEIGHBORS; i++){
            if(received[0].nextHop == nTable[i].address){
                nTablePosition = i;
                i = NEIGHBORS;
            }
        }
        if(myMsg->seq < nTable[nTablePosition].sequenceNumberReceived){
            //Out of order sequence number
            return;
        } else {
            nTable[nTablePosition].sequenceNumberReceived = myMsg->seq;
        }
        */

        //my changes to seq
        nTablePosition = k;   
        if(myMsg->seq < nTable[nTablePosition].sequenceNumberReceived &&
           (nTable[nTablePosition].sequenceNumberReceived - myMsg->seq) < SEQ_WINDOW){
            return;
        }
        nTable[nTablePosition].sequenceNumberReceived = myMsg->seq;
        
        dbg(ROUTING_CHANNEL, "RECEIVED\n");
        //Need to cycle based on amount of tuples returned, max 4 times possible
        dbg(ROUTING_CHANNEL, "DV: advert from %hu, seq number: %hu\n", myMsg->src, nTable[nTablePosition].sequenceNumberReceived);
        for(j = 0; j < 4; j++){
            //find the spot in the 
            /*
            address = received[j].address;
            nextHop = received[j].nextHop;
            cost = received[j].cost;
            */
            address = received[j].address;
            nextHop = myMsg->src;
            if(address != 0 && address == TOS_NODE_ID){   // FIX 3: an advert about ME must never change my self-route
                continue;
            }

            if (received[j].cost >= 16) {
                cost = 16;
            } 
            else {
            cost = received[j].cost + 1;
            }
            
            dbg(ROUTING_CHANNEL, "DV: got tuple dest %hu nextHop %hu cost %hhu\n", address, nextHop, cost);
            fTablePosition = 0;
            //Non full array
            if(address == 0){
                j = 4;
                break;
            } else if(address == TOS_NODE_ID){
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
                if(cost >= 16){
                    continue;   //INFINITY for a destination that do not know must not create an entry
                }
                for(k = 0; k < NEIGHBORS; k++){
                    if(fTable[k].addressDestination == 0){
                        fTablePosition = k;
                        k = NEIGHBORS;
                        fTable[fTablePosition].addressDestination = address;
                        // fTable[fTablePosition].addressNextHop = nextHop;
                        // fTable[fTablePosition].costDestination = cost;
                    }
    
                }
            }
            // FIX 4: if no free slot was found fTablePosition is still 0 = the SELF route. Never modify it.
            if(fTablePosition == 0){
                continue;
            }
            //If a route went down that isnt the neighbor
            
            if(fTable[fTablePosition].addressDestination == address && fTable[fTablePosition].addressNextHop == nextHop && fTable[fTablePosition].costDestination < cost){
                // FIX 5: the CURRENT next hop reported a worse cost (or 16 = withdrawn). Accept the NEW cost
                // first (before, the stored backup was copied over it, even when there was no backup),
                // then switch to the backup only if the backup is now better.
                fTable[fTablePosition].costDestination = cost;
                if(fTable[fTablePosition].backupAddressNextHop != 0 && fTable[fTablePosition].backupCostDestination < cost){
                    tmpNext = fTable[fTablePosition].addressNextHop;
                    tmpCost = fTable[fTablePosition].costDestination;
                    fTable[fTablePosition].addressNextHop = fTable[fTablePosition].backupAddressNextHop;
                    fTable[fTablePosition].costDestination = fTable[fTablePosition].backupCostDestination;
                    fTable[fTablePosition].backupAddressNextHop = tmpNext;
                    fTable[fTablePosition].backupCostDestination = tmpCost;
                    tmpTime = fTable[fTablePosition].lastRefresh;
                    fTable[fTablePosition].lastRefresh = fTable[fTablePosition].backupRefresh;
                    fTable[fTablePosition].backupRefresh = tmpTime;
                }

            } else if(fTable[fTablePosition].addressDestination == address && fTable[fTablePosition].backupAddressNextHop == nextHop && fTable[fTablePosition].backupCostDestination < cost){
                fTable[fTablePosition].backupAddressNextHop = nextHop;   // FIX 6: was = address (the destination, not the neighbor)
                fTable[fTablePosition].backupCostDestination = cost;
            }   else if(fTable[fTablePosition].costDestination > cost){//change here
                //Only move to backup if we are finding a new next hop
                //double check
                if(nextHop != fTable[fTablePosition].addressNextHop){
                    fTable[fTablePosition].backupAddressNextHop = fTable[fTablePosition].addressNextHop;
                    fTable[fTablePosition].backupCostDestination = fTable[fTablePosition].costDestination;
                    fTable[fTablePosition].backupRefresh = fTable[fTablePosition].lastRefresh;
                }
                fTable[fTablePosition].costDestination = cost; //change here
                fTable[fTablePosition].addressNextHop = nextHop;
                
            } else if(fTable[fTablePosition].backupCostDestination > cost && fTable[fTablePosition].addressNextHop != nextHop){ //change here
                //Only update if the next hop is different from our best route
                fTable[fTablePosition].backupAddressNextHop = nextHop;
                fTable[fTablePosition].backupCostDestination = cost;
            }
            if(fTable[fTablePosition].addressNextHop == nextHop && fTable[fTablePosition].costDestination < 16){
                fTable[fTablePosition].lastRefresh = now;
            }
            if(fTable[fTablePosition].backupAddressNextHop == nextHop && fTable[fTablePosition].backupCostDestination < 16){
                fTable[fTablePosition].backupRefresh = now;
            }
            dbg(ROUTING_CHANNEL, "DV: after tuple: route to %hu via %hu cost %hu (backup via %hu cost %hu)\n", fTable[fTablePosition].addressDestination, fTable[fTablePosition].addressNextHop, fTable[fTablePosition].costDestination, fTable[fTablePosition].backupAddressNextHop, fTable[fTablePosition].backupCostDestination);
            
        }
    }

    command void DistanceVector.printTable() {
        //Prints Forwarding Table
        uint16_t i = 0;
        dbg(ROUTING_CHANNEL, "Routing table of node %hu:\n", TOS_NODE_ID);   // FIX 7: these were commented out
        dbg(ROUTING_CHANNEL, "Dest\tNextHop\tCost\tState\n");

        for(i = 0; i < NEIGHBORS; i++){
            if(fTable[i].addressDestination == 0){
                //i = NEIGHBORS;
                continue;
            } else {
                if(fTable[i].costDestination < 16){
                    dbg(ROUTING_CHANNEL, "%hu\t%hu\t%hu\tVALID\n", fTable[i].addressDestination, fTable[i].addressNextHop, fTable[i].costDestination);
                } else {
                    dbg(ROUTING_CHANNEL, "%hu\t-\tINF\tUNREACHABLE\n", fTable[i].addressDestination);
                }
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
                //i = NEIGHBORS;
                continue;
               
            } else if(addressCurrent == dest) {
                // If the best route is back through the node requesting best route
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = dest; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = 16; // Acts like infinity
                dbg(ROUTING_CHANNEL, "DV: to %hu  tuple dest %hu cost 16 (poison reverse)\n", dest, addressCurrent);
                tuplesFilled++;

            } else if(fTable[i].addressNextHop == dest){
                //If the best route is back through the node requesting best route
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = dest; // Filler, not like it matters
                tupleOfRoutes[tuplesFilled].cost = 16; // Acts like infinity
                dbg(ROUTING_CHANNEL, "DV: to %hu  tuple dest %hu cost 16 (poison reverse) due to next hop\n", dest, addressCurrent); 
                tuplesFilled++;
            } else {
                // Normal, will add cost on receiving end instead of here
                tupleOfRoutes[tuplesFilled].address = addressCurrent;
                tupleOfRoutes[tuplesFilled].nextHop = fTable[i].addressNextHop; 
                tupleOfRoutes[tuplesFilled].cost = fTable[i].costDestination; 
                dbg(ROUTING_CHANNEL, "DV: to %hu  tuple dest %hu cost %hu\n", dest, addressCurrent, fTable[i].costDestination);
                tuplesFilled++;
            }
            if(tuplesFilled == 4){
                //Send a message every 4 tuples filled
                memcpy(sendPackage.payload, tupleOfRoutes, 20);
                dbg(ROUTING_CHANNEL, "DV: sending a FULL packet of 4 tuples (advert for %hu)\n", dest); 
                call Sender.send(sendPackage, dest); // FIX 8: unicast to THIS neighbor (was AM_BROADCAST_ADDR: poison reverse for one neighbor reached everybody)
                tuplesFilled = 0;
            }
        }
        //Self route + broadcast the last few stuff needed
        tupleOfRoutes[tuplesFilled].address = TOS_NODE_ID;
        tupleOfRoutes[tuplesFilled].nextHop = TOS_NODE_ID;
        tupleOfRoutes[tuplesFilled].cost = 0;
        tuplesFilled++;
        //Ensure any "overflow" spots are set to 0 so that old data doesnt get sent
        for(i = tuplesFilled; i < MAXTuples; i++){
            tupleOfRoutes[i].address = 0;
            tupleOfRoutes[i].nextHop = 0;
            tupleOfRoutes[i].cost = 16;
        }
        memcpy(sendPackage.payload, tupleOfRoutes, 20);
        // dbg(ROUTING_CHANNEL, "DV: sending LAST packet with self route (advert for %hu)\n", dest);
        call Sender.send(sendPackage, dest); // FIX 8: unicast to THIS neighbor (was AM_BROADCAST_ADDR: poison reverse for one neighbor reached everybody)
        return SUCCESS;   // FIX 8: send() returns error_t but never returned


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
                dbg(ROUTING_CHANNEL, "DV: Route %hu went down\n", node);   // FIX 9: print BEFORE i = NEIGHBORS (it read nTable[256])
                i = NEIGHBORS;
            }
        }
        dbg(ROUTING_CHANNEL, "DV: failedRoute(%hu)\n", node);
        for(i = 0; i < NEIGHBORS; i++){
            if(fTable[i].backupAddressNextHop == node){   // FIX 9: a backup that goes THROUGH the dead neighbor is dead too
                fTable[i].backupAddressNextHop = 0;
                fTable[i].backupCostDestination = 16;
            }
            if(node == fTable[i].addressNextHop ){
                fTable[i].addressNextHop = fTable[i].backupAddressNextHop;
                fTable[i].costDestination = fTable[i].backupCostDestination;
                fTable[i].lastRefresh = fTable[i].backupRefresh;
                fTable[i].backupAddressNextHop = 0;
                fTable[i].backupCostDestination = 16;
                dbg(ROUTING_CHANNEL, "DV: route to %hu now via %hu cost %hu (after failure of %hu)\n", fTable[i].addressDestination, fTable[i].addressNextHop, fTable[i].costDestination, node); 
            }
        }
    }
    
    //Find the position in neighbor table
    command void DistanceVector.routeBackUp(uint16_t node){
        uint16_t i = 0;
        uint16_t p = NEIGHBORS;
        for(i = 0; i < NEIGHBORS; i++){
            if(nTable[i].address == node){
                nTable[i].active = 1;
                dbg(ROUTING_CHANNEL, "DV: Route %hu back up\n", node);   // FIX 10: print before changing i (it read nTable[256])
                break;
            }
        }
        // FIX 10: the route to a neighbor that is back is cost 1 again RIGHT NOW (it stayed unreachable until an advert fixed it)
        for(i = 0; i < NEIGHBORS; i++){
            if(fTable[i].addressDestination == node){
                p = i;
                break;
            }
        }
        if(p == NEIGHBORS){
            for(i = 0; i < NEIGHBORS; i++){
                if(fTable[i].addressDestination == 0){
                    p = i;
                    break;
                }
            }
        }
        if(p != NEIGHBORS){
            if(fTable[p].addressDestination == node && fTable[p].addressNextHop != node &&
               fTable[p].addressNextHop != 0 && fTable[p].costDestination < 16){
                fTable[p].backupAddressNextHop = fTable[p].addressNextHop;
                fTable[p].backupCostDestination = fTable[p].costDestination;
                fTable[p].backupRefresh = fTable[p].lastRefresh;
            }
            fTable[p].addressDestination = node;
            fTable[p].addressNextHop = node;
            fTable[p].costDestination = 1;
            dbg(ROUTING_CHANNEL, "DV: direct neighbor %hu back, cost 1\n", node);
        }
    }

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

    // FIX 11: do NOT use the nTable index for the route table. A route to this node may already have
    // been learned from an advert (then it would be duplicated), and a learned route may already be in
    // slot emptyIndex (then it would be overwritten). Reuse the existing entry, else take ANY free slot.
    for (i = 0; i < NEIGHBORS; i++) {
        if (fTable[i].addressDestination == node) {
            fTableIndex = i;
            break;
        }
    }
    if (fTableIndex == NEIGHBORS) {
        for (i = 0; i < NEIGHBORS; i++) {
            if (fTable[i].addressDestination == 0) {
                fTableIndex = i;
                break;
            }
        }
    }
    if (fTableIndex == NEIGHBORS) {
        dbg(ROUTING_CHANNEL, "DV: route table full\n");
        return;
    }
    if (fTable[fTableIndex].addressDestination == node && fTable[fTableIndex].addressNextHop != node &&
        fTable[fTableIndex].addressNextHop != 0 && fTable[fTableIndex].costDestination < 16) {
        // keep the longer route that was already known as the backup
        fTable[fTableIndex].backupAddressNextHop = fTable[fTableIndex].addressNextHop;
        fTable[fTableIndex].backupCostDestination = fTable[fTableIndex].costDestination;
        fTable[fTableIndex].backupRefresh = fTable[fTableIndex].lastRefresh;
    } else if (fTable[fTableIndex].addressDestination != node) {
        fTable[fTableIndex].backupAddressNextHop = 0;
        fTable[fTableIndex].backupCostDestination = 16;
    }
    fTable[fTableIndex].addressDestination = node;
    fTable[fTableIndex].addressNextHop = node;
    fTable[fTableIndex].costDestination = 1;

    dbg(ROUTING_CHANNEL, "DV: direct neighbor %hu added, cost 1, next hop %hu\n", node, node);
}
    event message_t* Receive.receive(message_t* msg, void* payload, uint8_t len) {
        // FIX 12: call receivedTuple directly. signal DistanceVector.receive(msg) handed a message_t* to code that
        // expects a pack*, so Node read the packet from the wrong offset and every advert parsed as garbage.
        if(len == sizeof(pack)){
            call DistanceVector.receivedTuple((pack*) payload);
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
    event void maintTimer.fired() {
        uint16_t i = 0;
        uint32_t now = call maintTimer.getNow();

        for(i = 0; i < NEIGHBORS; i++){
            if(fTable[i].addressDestination == 0) {
                continue;  // unused slot
            }
            if(fTable[i].addressDestination == TOS_NODE_ID) {
                continue; // the self-route never expires
            }

            // A backup that its neighbor stopped confirming is no longer trustworthy
            if(fTable[i].backupAddressNextHop != 0 && (now - fTable[i].backupRefresh) > ROUTE_TIMEOUT_MS) {
                dbg(ROUTING_CHANNEL, "DV: backup route to %hu via %hu expired\n", fTable[i].addressDestination, fTable[i].backupAddressNextHop);
                fTable[i].backupAddressNextHop = 0;
                fTable[i].backupCostDestination = 16;
            }

            if(fTable[i].costDestination < 16 && fTable[i].addressNextHop != fTable[i].addressDestination && (now - fTable[i].lastRefresh) > ROUTE_TIMEOUT_MS) {
                if(fTable[i].backupAddressNextHop != 0 && fTable[i].backupCostDestination < 16) {
                    dbg(ROUTING_CHANNEL, "DV: route to %hu via %hu EXPIRED, switching to backup via %hu cost %hu\n", fTable[i].addressDestination, fTable[i].addressNextHop, fTable[i].backupAddressNextHop, fTable[i].backupCostDestination);
                    fTable[i].addressNextHop = fTable[i].backupAddressNextHop;
                    fTable[i].costDestination = fTable[i].backupCostDestination;
                    fTable[i].lastRefresh = fTable[i].backupRefresh;
                    fTable[i].backupAddressNextHop = 0;
                    fTable[i].backupCostDestination = 16;
                } 
                else {
                    dbg(ROUTING_CHANNEL, "DV: route to %hu via %hu EXPIRED (not refreshed for %lu ms), now unreachable\n", fTable[i].addressDestination, fTable[i].addressNextHop, (now - fTable[i].lastRefresh));
                    fTable[i].addressNextHop = 0;
                    fTable[i].costDestination = 16; // advertised as 16 from now on
                }
            }
        }
        if(fTable[i].costDestination < 16) {
                if(fTable[i].withdrawStart != 0) {
                    // a finite route is back : cancel the withdrawal
                    dbg(ROUTING_CHANNEL, "DV: withdrawal of route to %hu cancelled, usable again via %hu cost %hu\n", fTable[i].addressDestination, fTable[i].addressNextHop, fTable[i].costDestination);
                    fTable[i].withdrawStart = 0;
                }
            } 
            else {
                if(fTable[i].withdrawStart == 0) {
                    // it just became unreachable: start the window ONCE
                    fTable[i].withdrawStart = (now == 0) ? 1 : now;
                    dbg(ROUTING_CHANNEL, "DV: route to %hu is unreachable, still advertised as 16 for %d ms\n", fTable[i].addressDestination, WITHDRAW_MS);
                } 
                else if((now - fTable[i].withdrawStart) > WITHDRAW_MS) {
                    dbg(ROUTING_CHANNEL, "DV: withdrawn route to %hu reclaimed (unreachable for %lu ms)\n", fTable[i].addressDestination, (now - fTable[i].withdrawStart));
                    fTable[i].addressDestination = 0;                  
                    fTable[i].addressNextHop = 0;
                    fTable[i].costDestination = 16;
                    fTable[i].backupAddressNextHop = 0;
                    fTable[i].backupCostDestination = 16;
                    fTable[i].lastRefresh = 0;
                    fTable[i].backupRefresh = 0;
                    fTable[i].withdrawStart = 0;
                }
            }
    }
    event void triggerTimer.fired() {}
}