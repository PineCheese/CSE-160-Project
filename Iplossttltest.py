# wait 25 to around 50s, dump tables; cut link 2-3, wait 25 to around 50s, dump; restore it, wait 40 to around 80s, dump.
# Expected: 1->4 via 2 cost 3 and 4->1 via 3 cost 3 in the 1st and 3rd dump,
# no route between the two halves (INF or missing) in the 2nd dump.
# "TTL2" pings (path is 3 hops): must expire at node 3 ("IP: DROP TTL expired") and never be delivered.

import os
import sys
from TestSim import TestSim

def say(text):
    print("\n===== " + text + " =====")
    sys.stdout.flush()

def dump(s):
    for n in s.moteids:
        s.routeDMP(n)
        s.runTime(1)
    s.runTime(3)

def make_noise():
    if not os.path.exists("noise/lossy_noise.txt"):
        f = open("noise/lossy_noise.txt", "w")
        x = 160
        for i in range(1000):
            x = (1103515245 * x + 12345) % (2 ** 31)
            f.write("%d\n" % (-80 + (x >> 8) % 23))
        f.close()

def main():
    make_noise()
    s = TestSim()
    s.t.randomSeed(160)
    s.runTime(1)
    s.loadTopo("line.topo")
    s.loadNoise("lossy_noise.txt")
    s.bootAll()
    s.addChannel(s.ROUTING_CHANNEL)
    s.addChannel(s.GENERAL_CHANNEL)

    say("PART 1: routes converge on the lossy radio")
    s.runTime(25)
    dump(s)

    say("PART 1: link 2-3 removed")
    s.r.remove(2, 3)
    s.r.remove(3, 2)
    s.runTime(25)
    dump(s)

    say("PART 1: link 2-3 restored")
    s.r.add(2, 3, -54.0)
    s.r.add(3, 2, -54.0)
    s.runTime(40)
    dump(s)

    say("PART 2: ping with TTL 2 (path is 3 hops), must expire at node 3")
    for i in range(3):
        s.ping(1, 4, "TTL2")
        s.runTime(10)

    say("DONE")

if __name__ == '__main__':
    main()