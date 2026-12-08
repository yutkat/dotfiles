#!/bin/bash
set -euo pipefail # Exit on error, undefined vars, and pipeline failures
IFS=$'\n\t'       # Stricter word splitting

# Preserve Docker embedded DNS NAT rules before flushing nat.
DOCKER_DNS_RULES=$(iptables-save -t nat | grep "127\.0\.0\.11" || true)

# Flush existing rules and delete existing ipsets
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X
iptables -t mangle -F
iptables -t mangle -X
ipset destroy allowed-domains 2>/dev/null || true

if [ -n "$DOCKER_DNS_RULES" ]; then
	echo "Restoring Docker DNS rules..."
	iptables -t nat -N DOCKER_OUTPUT 2>/dev/null || true
	iptables -t nat -N DOCKER_POSTROUTING 2>/dev/null || true
	echo "$DOCKER_DNS_RULES" | xargs -L 1 iptables -t nat
fi

# Drop all non-loopback IPv6 traffic so IPv6 cannot bypass IPv4 rules.
if command -v ip6tables >/dev/null 2>&1 && ip6tables -L >/dev/null 2>&1; then
	ip6tables -F
	ip6tables -X
	ip6tables -P INPUT DROP
	ip6tables -P FORWARD DROP
	ip6tables -P OUTPUT DROP
	ip6tables -A INPUT -i lo -j ACCEPT
	ip6tables -A OUTPUT -o lo -j ACCEPT
fi

# First allow DNS and localhost before any restrictions
# Allow outbound DNS
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT
# Allow inbound DNS responses
iptables -A INPUT -p udp --sport 53 -j ACCEPT
# Allow localhost
iptables -A INPUT -i lo -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT

# Create ipset with CIDR support
ipset create allowed-domains hash:net

# Fetch GitHub meta information and aggregate + add their IPv4 ranges
# (includes .git for SSH to GitHub without allowing arbitrary port 22 egress).
echo "Fetching GitHub IP ranges..."
gh_ranges=$(curl -fsS https://api.github.com/meta)
if [ -z "$gh_ranges" ]; then
	echo "ERROR: Failed to fetch GitHub IP ranges"
	exit 1
fi

if ! echo "$gh_ranges" | jq -e '.web and .api and .git' >/dev/null; then
	echo "ERROR: GitHub API response missing required fields"
	exit 1
fi

echo "Processing GitHub IPs..."
while read -r cidr; do
	if [[ ! "$cidr" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}/[0-9]{1,2}$ ]]; then
		echo "ERROR: Invalid CIDR range from GitHub meta: $cidr"
		exit 1
	fi
	echo "Adding GitHub range $cidr"
	ipset add -exist allowed-domains "$cidr"
done < <(echo "$gh_ranges" | jq -r '(.web + .api + .git)[] | select(contains(":") | not)' | aggregate -q)

# Resolve and add other allowed domains (aligned with home-manager/egress-hosts.nix).
for domain in \
	"registry.npmjs.org" \
	"api.anthropic.com" \
	"pypi.org" \
	"files.pythonhosted.org" \
	"crates.io" \
	"static.crates.io" \
	"plugins.dprint.dev"; do
	echo "Resolving $domain..."
	ips=$(dig +noall +answer A "$domain" | awk '$4 == "A" {print $5}')
	if [ -z "$ips" ]; then
		echo "ERROR: Failed to resolve $domain"
		exit 1
	fi

	while read -r ip; do
		if [[ ! "$ip" =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
			echo "ERROR: Invalid IP from DNS for $domain: $ip"
			exit 1
		fi
		echo "Adding $ip for $domain"
		ipset add -exist allowed-domains "$ip"
	done < <(echo "$ips")
done

# Get host IP from default route
HOST_IP=$(ip route | grep default | cut -d" " -f3)
if [ -z "$HOST_IP" ]; then
	echo "ERROR: Failed to detect host IP"
	exit 1
fi

HOST_NETWORK=$(echo "$HOST_IP" | sed "s/\.[0-9]*$/.0\/24/")
echo "Host network detected as: $HOST_NETWORK"

# Set up remaining iptables rules
iptables -A INPUT -s "$HOST_NETWORK" -j ACCEPT
iptables -A OUTPUT -d "$HOST_NETWORK" -j ACCEPT

# Set default policies to DROP first
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT DROP

# First allow established connections for already approved traffic
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Then allow only specific outbound traffic to allowed domains
iptables -A OUTPUT -m set --match-set allowed-domains dst -j ACCEPT

echo "Firewall configuration complete"
echo "Verifying firewall rules..."
if curl --connect-timeout 5 https://example.com >/dev/null 2>&1; then
	echo "ERROR: Firewall verification failed - was able to reach https://example.com"
	exit 1
else
	echo "Firewall verification passed - unable to reach https://example.com as expected"
fi

# Verify GitHub API access
if ! curl --connect-timeout 5 https://api.github.com/zen >/dev/null 2>&1; then
	echo "ERROR: Firewall verification failed - unable to reach https://api.github.com"
	exit 1
else
	echo "Firewall verification passed - able to reach https://api.github.com as expected"
fi
