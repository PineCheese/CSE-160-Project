interface NeighborTable {
   command bool isNeighbor(uint16_t addr);
   // copies up to max active neighbor addresses into buf; returns how many.
   command uint8_t getNeighbors(uint16_t *buf, uint8_t max);

   event void neighborUp(uint16_t addr);
   event void neighborDown(uint16_t addr);
}