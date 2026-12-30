# hello.py PORT COPIES: answers "Hello, world" for as long as somebody asks.
import asyncio
import os
import socket
import sys

ANSWER = b"HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 13\r\n\r\nHello, world\n"


async def talk(reader, writer):
    have = b""
    try:
        while got := await reader.read(4096):
            have += got
            if have.endswith(b"\r\n\r\n"):
                writer.write(ANSWER)
                await writer.drain()
                have = b""
    except ConnectionError:
        pass
    writer.close()


async def main(listener):
    server = await asyncio.start_server(talk, sock=listener, backlog=4096)
    async with server:
        await server.serve_forever()


listener = socket.create_server(("127.0.0.1", int(sys.argv[1])), backlog=4096)
listener.setblocking(False)
for _ in range(int(sys.argv[2]) - 1):
    if os.fork() == 0:
        break
asyncio.run(main(listener))
