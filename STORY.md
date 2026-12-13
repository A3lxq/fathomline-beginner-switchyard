# Case File 2: Switchyard

Case File 1's chart server was the easy part. What it confirmed is
worse: Fathomline's shoreside IT network was never segmented from
anything, and the chart server was just the first thing sitting on
it unguarded.

**Teodor Ibarra** moves on to the network gear itself -- the
switchyard management agent every core switch in the shoreside stack
answers to over SNMP. It isn't wide open; whoever set it up at least
changed the community string from the factory defaults. They just
didn't change it to anything hard to guess.

A short brute force gets in. The switch's own system description,
contact, and location fields give up more than they should on their
own -- and the agent exposes a pair of monitoring scripts over SNMP
itself, one of which happily hands back a full config backup, leaked
maintenance credential included. The same bad habit as the chart
server: one password, reused everywhere, including the switchyard
host's own SSH login.

Two boxes down, and the pattern repeating each time is the real
finding. Whatever broke on the night of the crossing, it's starting
to look less like bad luck and more like Fathomline simply never
having drawn a line between its ships and its office network at all.
