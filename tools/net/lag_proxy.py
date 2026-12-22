#!/usr/bin/env python3
"""Pretends to be a bad mobile connection (D-043): passes UDP between phones and
the game server with delay, jitter and loss, and can cut a phone off for a while.

  tools/net/lag_proxy.py --listen=7777 --to=7787 --delay=60 --jitter=10 --loss=1
  ... --cut-client=2 --cut=14:9    the 2nd phone loses its connection 14 s after
                                   it first connects, for 9 s (all its sockets)
Delay is one way, in ms. Phones are told apart by order of arrival; connections
made while a cut is on belong to the phone that was cut.
"""
import argparse, heapq, random, select, socket, time

ap = argparse.ArgumentParser()
ap.add_argument("--listen", type=int, default=7777)
ap.add_argument("--to", type=int, default=7787)
ap.add_argument("--delay", type=float, default=60)
ap.add_argument("--jitter", type=float, default=0)
ap.add_argument("--loss", type=float, default=0, help="percent")
ap.add_argument("--cut-client", type=int, default=0)
ap.add_argument("--cut", default="0:0", help="start:length in seconds")
args = ap.parse_args()
cut_from, cut_len = (float(x) for x in args.cut.split(":"))

front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", args.listen))
clients = {}  # phone address -> socket to the server
backs = {}    # that socket -> phone address
first_seen = {}
victims = set()
queue, order = [], 0


def cut_on(now):
    return any(first_seen[v] + cut_from <= now < first_seen[v] + cut_from + cut_len for v in victims if v in first_seen)


def later(now, sock, data, dest):
    global order
    if random.random() * 100 < args.loss:
        return
    order += 1
    due = now + max(0.0, args.delay + random.uniform(-args.jitter, args.jitter)) / 1000
    heapq.heappush(queue, (due, order, sock, data, dest))


while True:
    wait = max(0.0, queue[0][0] - time.monotonic()) if queue else 0.2
    ready, _, _ = select.select([front, *backs], [], [], min(wait, 0.2))
    now = time.monotonic()
    for sock in ready:
        try:
            data, addr = sock.recvfrom(65536)
        except ConnectionError:
            continue
        if sock is front:
            if addr not in clients:
                during_cut = cut_on(now)
                back = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                back.connect(("127.0.0.1", args.to))
                clients[addr] = back
                backs[back] = addr
                if during_cut:
                    victims.add(addr)
                else:
                    first_seen[addr] = now
                    if len(first_seen) == args.cut_client:
                        victims.add(addr)
                print(f"phone connection {len(clients)} from port {addr[1]}{' (cut off)' if during_cut else ''}", flush=True)
            if not (addr in victims and cut_on(now)):
                later(now, clients[addr], data, None)
        elif not (backs[sock] in victims and cut_on(now)):
            later(now, front, data, backs[sock])
    while queue and queue[0][0] <= time.monotonic():
        _, _, sock, data, dest = heapq.heappop(queue)
        try:
            sock.sendto(data, dest) if dest else sock.send(data)
        except ConnectionError:
            pass
