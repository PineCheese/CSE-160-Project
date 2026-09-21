configuration FloodC {
    provides interface Flood;
}

implementation {
    components FloodP;
    Flood = FloodP;
}