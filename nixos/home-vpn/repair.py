"""Keeps the VPN to Oracle alive when the home address changes."""
import ipaddress
import json
import os
import subprocess
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import oci

ADDRESS_SERVICES = ("https://checkip.amazonaws.com", "https://api.ipify.org")
ADDRESS_RECORD = "home-address"
PERMANENT, TEMPORARY = "cloudlab-home", "home-temporary"
GONE = ("TERMINATING", "TERMINATED")
RECHECK_SECONDS, WORKFLOW_RETRY_SECONDS, PATIENCE_SECONDS = 600, 3600, 600
WORKFLOW = "https://api.github.com/repos/Akshay-s-Lab/cloudlab/actions/workflows/terraform.yml/dispatches"

CREDENTIALS = Path(os.environ["CREDENTIALS_DIRECTORY"])
STATE = Path(os.environ["STATE_DIRECTORY"]) / "state.json"
FAILING = STATE.with_name("failing-since")


def public_address():
    answers = set()
    for url in ADDRESS_SERVICES:
        try:
            with urllib.request.urlopen(url, timeout=8) as response:
                answers.add(str(ipaddress.IPv4Address(response.read().decode().strip())))
        except (OSError, ValueError):
            return None
    return answers.pop() if len(answers) == 1 else None


class Tenancy:
    def __init__(self, settings):
        self.settings = settings
        self.compartment = settings["compartment"]
        self.client = oci.core.VirtualNetworkClient({
            "tenancy": settings["tenancy"], "user": settings["user"], "fingerprint": settings["fingerprint"],
            "region": settings["region"], "key_file": str(CREDENTIALS / "api-key")})

    def records(self):
        return self.client.list_cpes(self.compartment).data

    def connections(self):
        addresses = {record.id: record.ip_address for record in self.records()}
        found = self.client.list_ip_sec_connections(self.compartment).data
        return [(c, addresses.get(c.cpe_id)) for c in found if c.lifecycle_state not in GONE]

    def record_address(self, address):
        records = [r for r in self.records() if r.display_name == ADDRESS_RECORD]
        if not any(r.ip_address == address for r in records):
            self.create_record(address, ADDRESS_RECORD)
        for record in records:
            if record.ip_address != address:
                self.client.delete_cpe(record.id)

    def create_record(self, address, name):
        return self.client.create_cpe(oci.core.models.CreateCpeDetails(
            compartment_id=self.compartment, display_name=name, ip_address=address)).data.id

    def create_temporary(self, address):
        models = oci.core.models
        gateway = next(d.id for d in self.client.list_drgs(self.compartment).data
                       if d.display_name == self.settings["gateway"] and d.lifecycle_state == "AVAILABLE")
        tunnels = []
        for name, network in self.settings["tunnels"].items():
            home, oracle = ipaddress.ip_network(network).hosts()
            tunnels.append(models.CreateIPSecConnectionTunnelDetails(
                display_name=name, routing="BGP", ike_version="V2", shared_secret=self.settings["secret"],
                oracle_initiation="RESPONDER_ONLY",
                bgp_session_config=models.CreateIPSecTunnelBgpSessionDetails(
                    customer_bgp_asn=str(self.settings["asn"]), customer_interface_ip=f"{home}/30",
                    oracle_interface_ip=f"{oracle}/30"),
                phase_two_config=models.PhaseTwoConfigDetails(
                    is_custom_phase_two_config=True, encryption_algorithm="AES_256_GCM", is_pfs_enabled=True,
                    pfs_dh_group="GROUP20", lifetime_in_seconds=3600)))
        return self.client.create_ip_sec_connection(models.CreateIPSecConnectionDetails(
            compartment_id=self.compartment, cpe_id=self.create_record(address, TEMPORARY), drg_id=gateway,
            display_name=TEMPORARY, static_routes=["192.168.0.0/16"], cpe_local_identifier=self.settings["identity"],
            cpe_local_identifier_type="HOSTNAME", tunnel_configuration=tunnels)).data

    def endpoints(self, connection):
        names = {str(next(ipaddress.ip_network(network).hosts())): name for name, network in self.settings["tunnels"].items()}
        found = {}
        for tunnel in self.client.list_ip_sec_connection_tunnels(connection.id).data:
            home = tunnel.bgp_session_info and tunnel.bgp_session_info.customer_interface_ip
            if home and home.split("/")[0] in names and tunnel.vpn_ip:
                found[names[home.split("/")[0]]] = tunnel.vpn_ip
        return found if len(found) == len(names) else None

    def is_up(self, connection):
        return any(t.status == "UP" for t in self.client.list_ip_sec_connection_tunnels(connection.id).data)

    def pick(self, address):
        self.record_address(address)
        current = [c for c, at in self.connections() if at == address and c.lifecycle_state == "AVAILABLE"]
        for name in (PERMANENT, TEMPORARY):
            for connection in current:
                if connection.display_name == name and (endpoints := self.endpoints(connection)):
                    return connection, endpoints
        if not any(c.display_name == TEMPORARY and at == address for c, at in self.connections()):
            print(f"{self.settings['name']}: creating temporary tunnels", flush=True)
            self.create_temporary(address)
        for _ in range(30):
            time.sleep(2)
            for connection, at in self.connections():
                if connection.display_name == TEMPORARY and at == address and connection.lifecycle_state == "AVAILABLE":
                    if endpoints := self.endpoints(connection):
                        return connection, endpoints
        raise SystemExit(f"{self.settings['name']}: Oracle did not finish the temporary tunnels")

    def remove_temporary(self, keep):
        for connection, _ in self.connections():
            if connection.display_name == TEMPORARY and connection.id != keep.id:
                self.client.delete_ip_sec_connection(connection.id)
        used = {connection.cpe_id for connection, _ in self.connections()}
        for record in self.records():
            if record.display_name == TEMPORARY and record.id not in used:
                self.client.delete_cpe(record.id)


def router(endpoints=None):
    lines = "".join(f"{name} {address}\n" for name, address in sorted((endpoints or {}).items()))
    answer = subprocess.run(
        ["ssh", "-T", "-i", CREDENTIALS / "router-key", "-o", "BatchMode=yes", "-o", "ConnectTimeout=5",
         "-o", f"UserKnownHostsFile={os.environ['ROUTER_KNOWN_HOSTS']}", os.environ["ROUTER"]],
        input=lines, text=True, stdout=subprocess.PIPE, check=True, timeout=60).stdout
    return dict(line.split() for line in answer.splitlines())


def start_workflow():
    if not (CREDENTIALS / "github-token").exists():
        raise SystemExit("temporary tunnels are in use: run the Cloudlab Terraform workflow")
    request = urllib.request.Request(WORKFLOW, data=b'{"ref":"main"}', headers={
        "Authorization": f"Bearer {(CREDENTIALS / 'github-token').read_text().strip()}",
        "Accept": "application/vnd.github+json", "User-Agent": "home-vpn"})
    urllib.request.urlopen(request, timeout=15).close()
    print("started the Cloudlab workflow", flush=True)


def main():
    address = public_address()
    if not address:
        return
    state = json.loads(STATE.read_text()) if STATE.exists() else {}
    now = time.time()
    if state.get("address") == address and state.get("settled") and now - state["checked"] < RECHECK_SECONDS:
        return
    if state.get("address") != address:
        print(f"home address is now {address}", flush=True)
        state = {"address": address}

    tenancies = [Tenancy(settings) for settings in json.loads((CREDENTIALS / "settings").read_text())]
    with ThreadPoolExecutor() as pool:
        choices = list(pool.map(lambda tenancy: tenancy.pick(address), tenancies))
    picked = [(tenancy, *choice) for tenancy, choice in zip(tenancies, choices)]
    endpoints = {name: at for _, _, found in picked for name, at in found.items()}
    if router() != endpoints:
        print("pointing the router at the new tunnels", flush=True)
        router(endpoints)

    for _ in range(20):
        up = [tenancy.is_up(connection) for tenancy, connection, _ in picked]
        if all(up):
            break
        time.sleep(3)
    if not all(up):
        raise SystemExit("the tunnels did not come up")
    for tenancy, connection, _ in picked:
        tenancy.remove_temporary(keep=connection)

    permanent = all(connection.display_name == PERMANENT for _, connection, _ in picked)
    if not permanent and now - state.get("workflow", 0) > WORKFLOW_RETRY_SECONDS:
        start_workflow()
        state["workflow"] = now
    if permanent and not state.get("settled"):
        print("Terraform's tunnels are in use", flush=True)
    STATE.write_text(json.dumps({**state, "settled": permanent, "checked": now}))


try:
    main()
    FAILING.unlink(missing_ok=True)
except (Exception, SystemExit) as error:
    if not FAILING.exists():
        FAILING.touch()
    if time.time() - FAILING.stat().st_mtime > PATIENCE_SECONDS:
        raise
    print(f"trying again: {error}", flush=True)
