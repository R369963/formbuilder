#!/usr/bin/env python3
"""
Ozonetech Landing Page Server Runner
Launches a local HTTP server and opens Ozonetech single-page landing site in the default browser.
"""

import http.server
import socketserver
import webbrowser
import threading
import os
import sys
import time

PORT = 8080
DIRECTORY = "web"

def get_workspace_dir():
    # Return absolute path of current workspace folder
    return os.path.dirname(os.path.abspath(__file__))

def start_server(port, directory_path):
    os.chdir(directory_path)
    handler = http.server.SimpleHTTPRequestHandler
    
    # Allow port reuse to prevent "address already in use" errors during quick restarts
    socketserver.TCPServer.allow_reuse_address = True
    
    with socketserver.TCPServer(("", port), handler) as httpd:
        print(f"🚀 Ozonetech Dev Server running at http://localhost:{port}/")
        print("💡 Press Ctrl+C to stop the server cleanly.")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server cleanly...")
            sys.exit(0)

def main():
    workspace = get_workspace_dir()
    web_dir = os.path.join(workspace, DIRECTORY)
    
    if not os.path.exists(web_dir):
        print(f"❌ Error: Directory '{DIRECTORY}' not found at {web_dir}")
        sys.exit(1)
        
    print("✨ Starting Ozonetech Premium Landing Page...")
    
    # Start the server thread
    server_thread = threading.Thread(target=start_server, args=(PORT, web_dir), daemon=True)
    server_thread.start()
    
    # Give the server a moment to start
    time.sleep(1)
    
    # Open the default web browser
    url = f"http://localhost:{PORT}/index.html"
    print(f"🌐 Opening default web browser to: {url}")
    webbrowser.open(url)
    
    # Keep main thread alive
    try:
        while True:
            time.sleep(1)
    except KeyboardInterrupt:
        print("\nShutting down server cleanly...")
        sys.exit(0)

if __name__ == "__main__":
    main()
