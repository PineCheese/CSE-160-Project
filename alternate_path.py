from TestSim import TestSim

def main():
    # Get simulation ready to run.
    s = TestSim();

    # Before we do anything, lets simulate the network off.
    s.runTime(1);

    # Load the the layout of the network.
    s.loadTopo("alternate_path.topo");

    # Add a noise model to all of the motes.
    s.loadNoise("no_noise.txt");

    # Turn on all of the sensors.
    s.bootAll();

    s.addChannel(s.ROUTING_CHANNEL);

    # After sending a ping, simulate a little to prevent collision.
    

    s.runTime(100);                        
    for n in s.moteids:
        s.routeDMP(n);                    
        s.runTime(1);
    s.runTime(5);

    #Remove 2-4 link
    s.removeLink(2,4);
    s.removeLink(4,2);

    s.runTime(100);                        
    for n in s.moteids:
        s.routeDMP(n);                    
        s.runTime(1);
    s.runTime(5);

    #Add back 2-4 link
    s.addLink(2,4, -54.0);
    s.addLink(4,2, -54.0);

    s.runTime(100);                        
    for n in s.moteids:
        s.routeDMP(n);                    
        s.runTime(1);
    s.runTime(5);


if __name__ == '__main__':
    main()
