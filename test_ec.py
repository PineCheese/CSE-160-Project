from TestSim import TestSim

def main():
    # Get simulation ready to run.
    s = TestSim();

    # Before we do anything, lets simulate the network off.
    s.runTime(1);

    # Load the the layout of the network.
    s.loadTopo("tuna-melt.topo");

    # Add a noise model to all of the motes.
    s.loadNoise("no_noise.txt");

    # Turn on all of the sensors.
    s.bootAll();

    # Add the main channels. These channels are declared in includes/channels.h
    s.addChannel(s.COMMAND_CHANNEL);
    s.addChannel(s.GENERAL_CHANNEL);
    s.addChannel(s.TRANSPORT_CHANNEL);
    # s.addChannel(s.ROUTING_CHANNEL);

    # After sending a ping, simulate a little to prevent collision.

    s.runTime(300);
    s.ping(10, 22, "hi"); s.runTime(20)
    s.ping(22, 10, "hi"); s.runTime(20)
    s.ping(12, 22, "hi"); s.runTime(20)
    s.ping(22, 12, "hi"); s.runTime(20)
    s.testServer(22, port=20);
    s.runTime(60);

    # Extra credit: two competing flows, 10 -> 22 and 12 -> 22.
    # Both routes are 4 hops and share 4 -> 3 -> 18 -> 22 (node 3 is the bottleneck in IPP.nc).
    # Run this twice with the same topology and traffic: useCongestion = 0 (baseline), then = 1.
    s.testClient(10, dest=22, bytesCount=3000);
    s.runTime(1);
    s.testClient(12, dest=22, bytesCount=3000);
    s.runTime(3000);



if __name__ == '__main__':
    main()