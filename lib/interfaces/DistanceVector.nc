interface DistanceVector {
   command void start();
   command bool getRoute(uint16_t dest, uint16_t *nextHop, uint8_t *cost);
   command void printTable();
}