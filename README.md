# Fathomline -- Switchyard

![banner](banner.jpeg)

**Difficulty: Beginner tier.** The second box of **Fathomline**, a new
8-tier network-protocol-exploitation game -- a separate ladder from
[The Halcyon Protocol](https://github.com/A3lxq?tab=repositories&q=synnefo-)
series, telling one escalating security engagement against a regional
ferry/cargo shipping operator whose shoreside IT network and ships'
own operational-technology network were never properly segmented.

This box: SNMP community-string brute force against a network
switch's management agent, a pair of monitoring scripts exposed over
SNMP's own `NET-SNMP-EXTEND-MIB` leaking a config backup and a reused
maintenance credential, an SSH foothold via password reuse, and a
sudo/GTFOBins (`env`) privilege escalation. 10 real flags, no decoys.

> "Whoever set this up at least knew enough to change the community
> string from 'public.' Just not enough to pick one that wouldn't
> fall to a ten-word list." — see [`STORY.md`](STORY.md) for the full
> case file.

## Running it

This box is built and provisioned per-team by
[ctf-orchestrator](https://github.com/A3lxq/CTF-orchestrator) (Docker
or Kubernetes backend) -- this repo holds the box's own source
(`docker/Dockerfile`, `docker/entrypoint.sh`, the per-team
`CTF_SECRET`/HMAC flag scheme) which the orchestrator pulls in as a git
submodule under its own `boxes-src/fathomline-beginner-switchyard/`.

To build and run it standalone for testing:
```bash
cd docker
docker build -t ctf-boxes/fathomline-beginner-switchyard:latest -f Dockerfile ..
docker run -d -e CTF_SECRET=<any-string> -p 161:161/udp -p 22:22 \
    ctf-boxes/fathomline-beginner-switchyard:latest
```

SNMP is UDP -- query it with `snmpget`/`snmpwalk`/`snmpbulkwalk` (the
`snmp` package) once you've found the community string; brute force it
with `onesixtyone` or similar against a short wordlist.

## Flag format

`HLC{xxxxxxxxxx}` -- submit exactly as found.

## Rules

- No decoy flags: everything matching the flag format is real and counts.
- Some things in this box are honeypots -- red herrings that cost you time,
  not flags. Nothing shaped like a flag is fake.
- Don't attack this box over a shared or public network.

## More

- [`STORY.md`](STORY.md) -- the in-universe case file
