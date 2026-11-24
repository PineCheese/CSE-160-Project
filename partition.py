from TestSim import TestSim

def main():
    # Get simulation ready to run.
    s = TestSim();

    # Before we do anything, lets simulate the network off.
    s.runTime(1);

    # Load the the layout of the network.
    s.loadTopo("line.topo");

    # Add a noise model to all of the motes.
    s.loadNoise("no_noise.txt");

    # Turn on all of the sensors.
    s.bootAll();

    s.addChannel(s.ROUTING_CHANNEL);

    # After sending a ping, simulate a little to prevent collision.
    s.runTime(1);
    s.ping(2, 3, "Hello, World");
    s.runTime(2);
    

    s.runTime(40);                        
    for n in s.moteids:
        s.routeDMP(n);                    
        s.runTime(1);
    s.runTime(5);

    #Remove 2-3 link
    s.removeLink(2,3);
    s.removeLink(3,2);

    s.runTime(40);                        
    for n in s.moteids:
        s.routeDMP(n);                    
        s.runTime(1);
    s.runTime(5);

    #Add back 2-3 link
    s.addLink(2,3, -54.0);
    s.addLink(3,2, -54.0);

    s.runTime(40);                        
    for n in s.moteids:
        s.routeDMP(n);                    
        s.runTime(1);
    s.runTime(5);

if __name__ == '__main__':
    main()
