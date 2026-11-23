Recommendation: move the IBKR gateway from Azure Container Instances (ACI) to a small Docker VM

After working through the deployment, I'd recommend we host the gateway on a small Linux Docker VM instead of the current ACI setup. Reasons:

1. Updates are painful on ACI. ACI can't update a running container. Every time we ship a code fix, the whole container has to be deleted and recreated from scratch, and all the settings (including credentials) must be re-entered each time. On a Docker VM, an update is a single pull-and-restart with no re-setup.

2. Config isn't editable on ACI. Environment variables and ports are locked once the container is created. Any change means a full recreate. On a VM, config lives in a file we can edit and reload instantly.

3. Clean HTTPS URL is hard on ACI. The gateway runs on port 5000 with a self-signed certificate, so the URL needs ":5000" and shows a browser "not secure" warning. ACI can't remap ports or easily add a trusted certificate. On a VM we can serve a clean https://... URL (no port) with a proper trusted certificate (using a custom domain + free Let's Encrypt).

4. No real access for troubleshooting on ACI. We can't get proper logs/shell access to diagnose issues quickly. A VM gives full docker logs / shell access.

5. Cost is about the same. A 2 vCPU / 4 GB VM (Standard B2s) is roughly $30/month — comparable to the current always-on ACI (~$35–55/month). So we gain a lot of operational simplicity for no real extra cost. (East US estimates, late 2026.)