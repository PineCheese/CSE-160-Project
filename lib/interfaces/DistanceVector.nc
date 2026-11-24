interface DistanceVector {
   command void start();
   
   command bool getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost);
   
   command void failedRoute(uint16_t node);
   command void fillNeighbors(uint16_t node);
   command void routeBackUp(uint16_t node);
   command void requestLinks();
   event void receive(pack *myMsg);

   command error_t send(uint16_t dest);
   command error_t getBestRoute(uint16_t dest);
   command void receivedTuple(pack* myMsg);
   
   command void printTable();
}