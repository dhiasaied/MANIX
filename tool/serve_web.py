"""Serves build/web on localhost: python tool/serve_web.py [port]"""
import functools, http.server, pathlib, sys

root = pathlib.Path(__file__).resolve().parent.parent / "build" / "web"
port = int(sys.argv[1]) if len(sys.argv) > 1 else 5380


class Server(http.server.ThreadingHTTPServer):
    request_queue_size = 64


print(f"MANIX on http://localhost:{port}")
Server(("127.0.0.1", port), functools.partial(http.server.SimpleHTTPRequestHandler, directory=root)).serve_forever()
