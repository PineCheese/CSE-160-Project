interface DistanceVector {
   command void start();
   event bool getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost);
   event void failedRoute(uint16_t node);
   event void fillNeighbors(pack *myMsg);
   command void requestLinks();
   event void receive(pack *myMsg);
   command error_t send(uint16_t dest, uint8_t protocol);
   event error_t getBestRoute(uint16_t dest);
   command void printTable();
}