# wait 25 to around 50s, dump tables; cut link 2-3, wait 25 to around 50s, dump; restore it, wait 40 to around 80s, dump.
# Expected: 1->4 via 2 cost 3 and 4->1 via 3 cost 3 in the 1st and 3rd dump,
# no route between the two halves (INF or missing) in the 2nd dump.
# "TTL2" pings (path is 3 hops): must expire at node 3 ("IP: DROP TTL expired") and never be delivered.
#! /usr/bin/python
# Loss and packet lifetime test: 4-node line 1-2-3-4 (topo/line.topo, links -54 dBm), lossy radio.
# Noise: noise/lossy_noise.txt, uniform -80..-58 dBm (created below the first time), TOSSIM seed 160.
# Boot: bootAll (all nodes start at about the same time). On this line, runTime(1) is about 2 s of simulated time.
#
# Part 1  wait 25 (~50 s), dump tables; cut link 2-3, wait 25 (~50 s), dump; restore it, wait 40 (~80 s), dump.
#         Expected: 1->4 via 2 cost 3 and 4->1 via 3 cost 3 in the 1st and 3rd dump,
#         no route between the two halves (INF or missing) in the 2nd dump.
# Part 2  "TTL2" pings (path is 3 hops): must expire at node 3 ("IP: DROP TTL expired") and never be delivered.
#
# Run:    python lossTtlTest.py > out.txt
# Read:   grep -n "=====\|Routing table\|VALID\|INF" out.txt      (the three tables)
#         grep "TTL expired\|PING from\|PING_REPLY" out.txt        (part 2)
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