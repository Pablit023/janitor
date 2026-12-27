"""Servidor de salas de mentira, para probar los códigos de sala sin internet ni clave.

Habla el protocolo de NodeTunnel 1.2.0 (https://github.com/NodeTunnel/relay-server, MIT) y aplica
sus mismos límites, para saber si el juego cabe en el servidor gratuito.

    python tools/relay_sim.py --port 8099 --delay 0.1 --loss 0.01 --seconds 60

El juego se conecta a él con `-- --relay=127.0.0.1:8099`.
"""

import argparse
import heapq
import random
import select
import socket
import struct
import time

(AUTHENTICATE, CLIENT_AUTHENTICATED, CREATE_ROOM, JOIN_ROOM, CONNECTED_TO_ROOM, PEER_JOINED, PEER_LEFT, GAME_DATA,
 FORCE_DISCONNECT, ERROR_PACKET, REQ_ROOMS, GET_ROOMS, UPDATE_ROOM, JOIN_RES, PEER_JOIN_ATTEMPT, LEAVE,
 KICK_PEER) = range(17)
UNRELIABLE, _, RELIABLE, ACK = range(4)
CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ123456789"
KEEPALIVE = b"\x03"
VERSION = "1.2.0_beta"
CLIENT_BYTES_PER_SECOND = 65536
WINDOW = 0.25
OVERHEAD = 32
MAX_VIOLATIONS = 20
IDLE_SECONDS = 8.0
RESEND_SECONDS = 0.1


def text(value):
    data = value.encode()
    return struct.pack(">i", len(data)) + data


def read_text(data):
    size = struct.unpack(">i", data[:4])[0]
    return data[4:4 + size].decode(), data[4 + size:]


class Client:
    def __init__(self, number, address):
        self.number, self.address = number, address
        self.next_seq, self.expected = 0, 0
        self.sent, self.early = {}, {}
        self.heard = time.monotonic()
        self.authenticated, self.room, self.peer = False, None, 0
        self.window_start, self.window_used, self.violations = 0.0, 0, 0
        self.kinds = [0, 0, 0, 0]
        self.total, self.peak, self.second, self.second_used, self.dropped = 0, 0, 0, 0, 0


class Relay:
    def __init__(self, options):
        self.options = options
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.socket.bind(("127.0.0.1", options.port))
        self.socket.setblocking(False)
        self.clients, self.rooms, self.queue = {}, {}, []
        self.count, self.order, self.started = 0, 0, time.monotonic()

    def push(self, data, address):
        """Sale con el retraso (y las pérdidas) que se hayan pedido."""
        if random.random() < self.options.loss:
            return
        self.order += 1
        heapq.heappush(self.queue, (time.monotonic() + self.options.delay, self.order, data, address))

    def send(self, client, data, reliable=True):
        now, size = time.monotonic(), len(data) + OVERHEAD
        if now - client.window_start > WINDOW:
            client.window_start, client.window_used = now, 0
        if client.window_used and client.window_used + size > CLIENT_BYTES_PER_SECOND * WINDOW:
            client.dropped += 1
            client.violations += reliable
            return
        client.window_used += size
        client.kinds[0 if reliable else 2] += 1
        client.kinds[1 if reliable else 3] += size
        client.total += size
        if int(now) != client.second:
            client.peak = max(client.peak, client.second_used)
            client.second, client.second_used = int(now), 0
        client.second_used += size
        if not reliable:
            self.push(bytes([UNRELIABLE]) + data, client.address)
            return
        packet = bytes([RELIABLE]) + struct.pack(">I", client.next_seq) + data
        client.sent[client.next_seq] = [now, packet]
        client.next_seq += 1
        self.push(packet, client.address)

    def error(self, client, message):
        self.send(client, bytes([ERROR_PACKET]) + struct.pack(">i", 401) + text(message))

    def drop(self, client, reason=""):
        if self.clients.pop(client.address, None) is None:
            return
        if reason:
            self.error(client, reason)
            self.send(client, bytes([FORCE_DISCONNECT]))
        self.report(client, reason or "sale")
        room = self.rooms.get(client.room)
        if room is None:
            return
        if client.peer == 1:
            del self.rooms[client.room]
            for other in [c for c in room.values() if c is not client]:
                other.room = None
                self.drop(other, "Host left the room")
            return
        del room[client.peer]
        for other in room.values():
            self.send(other, bytes([PEER_LEFT]) + struct.pack(">i", client.peer))

    def report(self, client, reason):
        seconds = max(time.monotonic() - self.started, 1.0)
        print(f"[relay] jugador {client.peer} ({reason}): {client.total / seconds / 1024:.1f} KB/s de media, "
              f"pico {client.peak / 1024:.1f} KB/s, {client.dropped} paquetes tirados; "
              f"fiables {client.kinds[0]} ({client.kinds[1] // 1024} KB), sueltos {client.kinds[2]} ({client.kinds[3] // 1024} KB)", flush=True)

    def handle(self, client, data, reliable):
        kind, rest = data[0], data[1:]
        if kind == LEAVE:
            self.drop(client)
        elif not client.authenticated:
            if kind == AUTHENTICATE:
                key, rest = read_text(rest)
                version, _ = read_text(rest)
                if version != VERSION or (self.options.key and key != self.options.key):
                    self.drop(client, f"App token {key} is not allowed.")
                else:
                    client.authenticated = True
                    self.send(client, bytes([CLIENT_AUTHENTICATED]))
        elif client.room is None:
            if kind == CREATE_ROOM:
                code = self.options.code or "".join(random.choices(CODE_CHARS, k=5))
                self.rooms[code] = {1: client}
                client.room, client.peer = code, 1
                client.last_peer = 1
                print(f"[relay] sala {code}", flush=True)
                self.send(client, bytes([CONNECTED_TO_ROOM]) + text(code) + struct.pack(">i", 1))
            elif kind == JOIN_ROOM:
                code, rest = read_text(rest)
                metadata, _ = read_text(rest)
                if code not in self.rooms:
                    self.error(client, "Room not found")
                    return
                self.send(self.rooms[code][1], bytes([PEER_JOIN_ATTEMPT]) + struct.pack(">Q", client.number) + text(metadata))
        else:
            self.handle_in_room(client, kind, rest, reliable)

    def handle_in_room(self, client, kind, rest, reliable):
        room = self.rooms[client.room]
        if kind == GAME_DATA:
            target = room.get(struct.unpack(">i", rest[:4])[0])
            if target is not None:
                self.send(target, bytes([GAME_DATA]) + struct.pack(">i", client.peer) + rest[4:], reliable)
        elif kind == JOIN_RES:
            number = struct.unpack(">Q", rest[:8])[0]
            _, rest = read_text(rest[8:])
            joiner = next((c for c in self.clients.values() if c.number == number), None)
            if joiner is None:
                return
            if not struct.unpack(">i", rest[:4])[0]:
                self.error(joiner, "Room host denied entry")
                return
            client.last_peer += 1
            joiner.room, joiner.peer = client.room, client.last_peer
            room[joiner.peer] = joiner
            self.send(joiner, bytes([CONNECTED_TO_ROOM]) + text(client.room) + struct.pack(">i", joiner.peer))
            self.send(client, bytes([PEER_JOINED]) + struct.pack(">i", joiner.peer))
        elif kind == KICK_PEER and client.peer == 1:
            target = room.get(struct.unpack(">i", rest[:4])[0])
            if target is not None and target is not client:
                self.drop(target, "Kicked by host")

    def receive(self, packet, address):
        client = self.clients.get(address)
        if client is None:
            self.count += 1
            client = self.clients[address] = Client(self.count, address)
        client.heard = time.monotonic()
        if packet[0] == ACK:
            client.sent.pop(struct.unpack(">I", packet[1:5])[0], None)
        elif packet[0] == UNRELIABLE:
            if packet[1:] != KEEPALIVE:
                self.handle(client, packet[1:], False)
        else:
            seq = struct.unpack(">I", packet[1:5])[0]
            self.push(bytes([ACK]) + packet[1:5], address)
            if seq >= client.expected:
                client.early[seq] = packet[5:]
            while client.expected in client.early:
                data = client.early.pop(client.expected)
                client.expected += 1
                self.handle(client, data, True)

    def run(self):
        next_cleanup = 0.0
        while time.monotonic() - self.started < self.options.seconds:
            select.select([self.socket], [], [], 0.002)
            try:
                while True:
                    packet, address = self.socket.recvfrom(65535)
                    if packet:
                        self.receive(packet, address)
            except (BlockingIOError, ConnectionResetError):
                pass
            now = time.monotonic()
            while self.queue and self.queue[0][0] <= now:
                _, _, data, address = heapq.heappop(self.queue)
                self.socket.sendto(data, address)
            for client in list(self.clients.values()):
                for entry in client.sent.values():
                    # El servidor de verdad reenvía a los 100 ms, pase lo que pase con el retraso.
                    if now - entry[0] > RESEND_SECONDS:
                        entry[0] = now
                        self.push(entry[1], client.address)
            if now >= next_cleanup:
                next_cleanup = now + 2.0
                for client in list(self.clients.values()):
                    if client.violations > MAX_VIOLATIONS:
                        self.drop(client, "Session limit reached")
                    elif now - client.heard > IDLE_SECONDS:
                        self.drop(client, "Connection timed out due being idle")
                    client.violations = max(client.violations - 1, 0)
        for client in list(self.clients.values()):
            self.report(client, "fin")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=8099)
    parser.add_argument("--delay", type=float, default=0.0, help="segundos de retraso de cada paquete que reparte")
    parser.add_argument("--loss", type=float, default=0.0, help="parte de los paquetes que se pierden, de 0 a 1")
    parser.add_argument("--seconds", type=float, default=60.0)
    parser.add_argument("--key", default="", help="única clave válida; vacío, vale cualquiera")
    parser.add_argument("--code", default="", help="código fijo para la sala")
    Relay(parser.parse_args()).run()
