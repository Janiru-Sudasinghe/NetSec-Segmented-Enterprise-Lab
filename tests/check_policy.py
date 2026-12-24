#!/usr/bin/env python3
"""First-match simulation of the pfSense rule tables. It checks rule order and intent,
not a live firewall (no proxy, NAT or state handling)."""
import csv
import ipaddress as ip
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "configs/pfsense"
NETS = {"LAN": ["10.0.0.0/24"], "LAN2": ["192.168.3.0/24"], "DMZ": ["172.16.0.0/24"],
        "ADMIN": ["192.168.3.6/32"], "LB": ["10.0.0.10/32"], "SERVER_A": ["10.0.0.6/32"],
        "PRIVATE": ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"],
        "FW_LAN": ["10.0.0.254/32"], "FW_LAN2": ["192.168.3.254/32"], "FW_DMZ": ["172.16.0.1/32"],
        "FIREWALL": ["10.0.0.254/32", "192.168.3.254/32", "172.16.0.1/32"], "any": ["0.0.0.0/0"]}

# name, interface, source, destination, protocol, port, intended result
TESTS = [
    ("Client to load balancer HTTP", "LAN2", "192.168.3.6", "10.0.0.10", "tcp", 80, "pass"),
    ("Client direct to web server HTTP", "LAN2", "192.168.3.6", "10.0.0.8", "tcp", 80, "block"),
    ("Admin backup SSH to Server A", "LAN2", "192.168.3.6", "10.0.0.6", "tcp", 22, "pass"),
    ("Other client SSH to Server A", "LAN2", "192.168.3.50", "10.0.0.6", "tcp", 22, "block"),
    ("Admin SSH to DMZ", "LAN2", "192.168.3.6", "172.16.0.100", "tcp", 22, "pass"),
    ("Other client to firewall GUI", "LAN2", "192.168.3.50", "192.168.3.254", "tcp", 443, "block"),
    ("Client internet HTTPS", "LAN2", "192.168.3.50", "203.0.113.10", "tcp", 443, "pass"),
    ("Client internet FTP", "LAN2", "192.168.3.50", "203.0.113.10", "tcp", 21, "block"),
    ("DMZ to web server", "DMZ", "172.16.0.100", "10.0.0.6", "tcp", 80, "block"),
    ("DMZ SSH to client", "DMZ", "172.16.0.100", "192.168.3.6", "tcp", 22, "block"),
    ("DMZ internet HTTPS", "DMZ", "172.16.0.100", "203.0.113.10", "tcp", 443, "pass"),
    ("Server to client zone HTTPS", "LAN", "10.0.0.6", "192.168.3.6", "tcp", 443, "block"),
]


def inside(addr, name):
    return any(ip.ip_address(addr) in ip.ip_network(n) for n in NETS[name])


def decide(rules, iface, src, dst, proto, port):
    for r in rules:
        if (r["interface"] == iface and inside(src, r["source"]) and inside(dst, r["destination"])
                and (r["protocol"] == "any" or proto in r["protocol"].split("/"))
                and r["port"] in ("any", str(port))):
            return r["action"]
    return "block"


def run(filename):
    rules = list(csv.DictReader((ROOT / filename).open()))
    passed = 0
    print(f"== {filename}")
    for name, *packet, want in TESTS:
        got = decide(rules, *packet)
        passed += got == want
        print(f"{'PASS' if got == want else 'FAIL'}  {name}: wanted {want}, got {got}")
    print(f"{passed}/{len(TESTS)}\n")
    return passed == len(TESTS)


run("rules-as-built.csv")
raise SystemExit(0 if run("rules-hardened.csv") else 1)
