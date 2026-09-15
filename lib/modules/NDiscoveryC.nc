configuration NDiscovery {
    provides interface NDiscovery;
}

implementation {
    components NDiscovery;
    NDiscovery = NDiscoveryP;

    components new TimerMilli() as neighborTimer();
    components RandomC as Random;

    NDiscoveryP.neighborTimer -> neighborTImer;
    NDiscoveryP.Random -> Random;
}