interface DistanceVector {
   command void start();
   command bool getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost);
   //command void failedRoute(uint16_t node);
   //command void fillNeighbors(uint8_t *payload);
   //command error_t requestLinks();
   //command error_t DistanceVector.send(uint16_t dest);
   command void printTable();
}