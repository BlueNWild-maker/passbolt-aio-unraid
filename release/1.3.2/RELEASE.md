# 1.3.2 candidate

Standard reverse proxy via the published Unraid host port, optional strict source-IP mode (existing `proxy` unchanged), reduced startup noise and additional host-port integration tests. No manual client TLS certificates. Local TLS setup unchanged. Restrict the HTTP backend at the network/firewall; never expose it to the Internet. Candidate only until exact image, security and source checks complete. CA name prefill needs real Unraid verification; XML already supplies `Passbolt-AIO`.
