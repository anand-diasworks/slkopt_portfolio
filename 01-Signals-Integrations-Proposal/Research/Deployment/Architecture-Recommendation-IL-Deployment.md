# Architecture Recommendation — Integration Layer (IL) Deployment on Azure

**Project:** Signals Integration (`#SignalsIntegration`) — IBKR Integration
**Author:** Dias.Works (Architect)
**Date:** 29 October 2026
**Document status:** DRAFT — for review
**Classification:** Internal draft → client-facing after review

---

## Review workflow

| Step | Reviewer | Role | Purpose | Status | Date | Comments |
|------|----------|------|---------|--------|------|----------|
| 1 | Tech Lead (Dias.Works) | First review | Validate technical accuracy, especially items marked **[VERIFY]**; confirm the observed ACI error | ⏳ Pending | | |
| 2 | Client Architect (SleekOptions) | Second review | Agree platform choice, ops ownership, security posture, cost | ⏳ Pending | | |
| 3 | Decision | Architect + Client Architect | Record the selected option and next steps (§9) | ⏳ Pending | | |

> Items marked **[VERIFY]** are based on Azure platform behaviour that should be confirmed in the SleekOptions subscription before the client review.

---

## 1. Context

| Item | Current state |
|------|---------------|
| Deploy location | Azure |
| Form | Docker container |
| Image content | IL executable code + IBKR Client Portal Gateway + config files (single image) |
| Azure Container Registry (ACR) | Set up (`sleekoptionsibkrgateway`) |
| Image | Created and pushed |
| Azure Container Instances (ACI) | Container group created |

**Problem**
- Any IL code fix, redeploy, or config change requires Azure to **recreate the container**.
- Attempts to **modify the container or push a new image** to the existing container group are **refused by ACI**.

**Questions this note answers**
1. What is the root cause of the refusal?
2. Is a VM the only alternative to a Docker container deployment?
3. What are the possible solutions, and which do we recommend?

**Inputs reviewed**
- `Azure-ACIvsVM.md` — tech lead recommendation (move from ACI to a Docker VM)
- `DockerVM-CostAndSetup-ClientRequest.html` — tech lead's cost, setup and access request
- `Research/Tech-Approach-Multi-Account-Gateway-Containers.md` — multi-account roadmap

---

## 2. Short answer

- **A VM is not the only option.** The refusal comes from how ACI works and how the image is packaged. Docker itself is not the problem.
- Three other paths also work: **Azure Container Apps (ACA)**, **App Service for Containers**, and a **fixed ACI setup**.
- The tech lead's direction to move off ACI is sound. A Docker VM is a reasonable near-term choice, subject to the security corrections in §4.

---

## 3. Root cause of the refusal

Two causes compound each other.

### 3.1 ACI container groups are largely immutable
- A running ACI container cannot be edited. The only "update" is a **redeploy of the same container group name with a full spec**.
- Some properties **cannot change on redeploy**: OS type, CPU, memory, GPU, restart policy, network/IP configuration, and ports **[VERIFY exact list]**. If the new request differs in any of these, Azure refuses and requires delete-and-recreate.
- **Secure environment variables cannot be read back** after creation, so every imperative redeploy needs all secrets re-entered.
- **Likely trigger:** re-running `az container create` without exactly matching the live group's CPU, memory, ports and restart policy. The CLI defaults then differ from the deployed values, and the update is refused.

### 3.2 Packaging: code, gateway and config in one image
- Any code fix **or** config change means a new image, which means a redeploy.
- Every redeploy also **restarts the IBKR Gateway**, which drops the authenticated session and forces a re-login.
- Config baked into the image cannot be edited, so environment variables are the only lever, and those are locked too.

**Conclusion:** ACI is not malfunctioning. It is designed for immutable, mostly stateless workloads. This image is a stateful gateway with baked-in config, so it is a poor fit as packaged.

> **Action for Tech Lead:** attach the **exact Azure error text** from the refused operation (§10, Q1). It confirms which immutable property triggered the refusal.

---

## 4. Review of the tech lead's recommendation

The direction is supported. A few points need correction or should be added before the client sees them.

| Statement in tech lead docs | Assessment | Correction / addition |
|---|---|---|
| "ACI can't update a running container" | Partly true | A redeploy with the same name works if only mutable properties change. `az container restart` re-pulls the image if the tag was updated, which gives a no-recreate path for code-only changes **[VERIFY]**. |
| "Credentials must be re-entered each time" | True for imperative redeploys only | A YAML/Bicep template plus Azure Key Vault removes this. |
| "No real logs/shell access on ACI" | Overstated | `az container logs`, `az container attach`, `az container exec` and Log Analytics integration exist. Access is limited, not absent. |
| VM update is "no recreate needed" | Inaccurate wording | `docker stop / rm / run` is a recreate, just a simpler one. Prefer `docker compose pull && docker compose up -d`. |
| Cost "about $30/month" | Incomplete | Add OS disk and a static public IP (a few dollars a month). The bigger hidden cost is **ops time**: OS patching, hardening, monitoring and backups move to the team. |
| Open inbound port **5000** publicly | **Security risk — must change** | Once logged in, the IBKR Client Portal Gateway API is effectively unauthenticated; anyone who can reach it can act on the brokerage session. The IL runs alongside the gateway, so the gateway should **never be public**. Bind it to localhost or a private network and configure the gateway `ips` allow-list in `conf.yaml`. |
| Open port 22 (SSH) to the internet | Risk | Restrict SSH by source IP, or use **Azure Bastion**. |
| Share the SSH **private key** with the dev team | Not recommended | Add the developer's **public key** to the VM instead. No private keys are exchanged. |
| Share **ACR admin username/password** | Not recommended | Grant the VM's **managed identity** the **AcrPull** role and disable the ACR admin user. |

---

## 5. Solution options

| # | Option | How it solves the problem | Trade-offs | Fit |
|---|--------|---------------------------|------------|-----|
| 1 | **Fix ACI** | Keep a full YAML/Bicep spec so redeploys change only the image tag. Mount config from an Azure File share. Secrets in Key Vault. `az container restart` after pushing the same tag. Caddy/nginx sidecar for TLS. | Every change still restarts the whole group, including the gateway session. No port remapping except via a sidecar. Clunky for container-per-customer. | Short-term patch only |
| 2 | **Azure Container Apps (ACA)** | `az containerapp update` changes image and env without recreate (revisions). Free managed cert and custom domain. Ingress 443 → target port 5000. Key Vault secret references, log streaming, exec. | Must pin **min = max = 1 replica**, no scale-to-zero, or the IBKR session is lost, so cost is roughly always-on. Ingress forwards plain HTTP, so the gateway may need `listenSsl: false` **[VERIFY]**. A revision change restarts all containers in the app. | **Best managed option** |
| 3 | **App Service (Web App for Containers)** | Image and app-setting changes without recreate. Managed cert and custom domain. `WEBSITES_PORT=5000`. Deployment slots. | Same single-instance and session caveats. Less flexible than ACA for many per-customer containers. | Viable alternative |
| 4 | **Docker VM** (tech lead's choice) | Full control: Compose, editable config files, `docker logs`, cron restart, Caddy for clean HTTPS. Fits the Docker-API launcher in the multi-account tech approach. | Team owns OS patching, hardening, monitoring, backups. Single point of failure. | **Best near-term fit** for the multi-account roadmap |
| 5 | **AKS** | Full orchestration; one pod per customer. | Overkill for current scale and ops capacity. | Future only |

### 5.1 Option comparison

| Criterion | Fix ACI | ACA | App Service | Docker VM | AKS |
|-----------|:------:|:---:|:-----------:|:---------:|:---:|
| Update without recreate | ◐ | ● | ● | ● | ● |
| Editable config | ◐ | ● | ● | ● | ● |
| Clean HTTPS / custom domain | ◐ | ● | ● | ● | ● |
| Logs / troubleshooting | ◐ | ● | ● | ● | ● |
| Ops burden on team (lower is better) | Low | Low | Low | **High** | High |
| Fit for container-per-customer | ○ | ◐ | ○ | ● | ● |
| Approx. cost (1 gateway, always-on) | ~$35–55 | ~always-on | ~App Service plan | ~$30 + disk/IP | High |

● good · ◐ partial · ○ weak. Costs are indicative (East US, late 2026); confirm with the Azure pricing calculator.

---

## 6. Packaging changes (apply regardless of platform)

These fix the redeploy pain at the source.

1. **Split the IL and the IBKR Gateway into separate containers** (Compose on a VM, or separate apps on ACA). An IL code fix then does not kill the gateway session or force a re-login. On ACI this does not help, because a group update restarts every container in it.
2. **Externalise config.** Mount a file share or volume, or use app settings. No config in the image.
3. **Externalise secrets.** Key Vault or managed identity. No secrets in the image or `.env` committed anywhere.
4. **Use immutable version tags** (for example `il:1.4.2`, `gw:10.x`) instead of `:latest`, so rollback is a one-line change.
5. **Keep the gateway private.** Only the IL talks to it.

### Target shape (Docker VM example)

```
 Internet ──443──▶ [ Caddy (TLS, custom domain) ] ──▶ [ IL container ]
                                                        │  (private network only)
                                                        ▼
                                              [ IBKR Gateway container :5000 ]
                                                        │
                                                        ▼
                                                   IBKR (paper)
   Config: mounted volume      Secrets: Key Vault / managed identity
   Images: ACR via AcrPull     Port 5000 and 22: NOT public
```

---

## 7. Security baseline (all options)

- IBKR Gateway reachable **only from the IL** (localhost or private network); `ips` allow-list configured.
- No public port 5000. SSH restricted by source IP or via Azure Bastion.
- ACR pull via **managed identity (AcrPull)**; ACR admin user disabled.
- Secrets in **Key Vault**; nothing in images or source control.
- Named access, least privilege, access logging, in line with the NDA security and change-control requirements.
- Paper account only for the current test cycles; real money is a separate decision.

---

## 8. Recommendation

1. **Agree with the tech lead's move off ACI.** Adopt a **Docker VM (Standard B2s, Ubuntu 22.04)** as the near-term platform. It aligns with the planned container-per-customer launcher (Option B in the multi-account tech approach). Apply the security corrections in §4 and §7.
2. **Managed alternative:** if SleekOptions prefers not to own OS patching and hardening, use **Azure Container Apps** with a single pinned replica, after verifying the gateway's TLS behaviour behind ACA ingress.
3. **On any platform**, implement the packaging changes in §6. Splitting the IL from the gateway and externalising config and secrets is the real fix for the redeploy pain.

---

## 9. Decision record (to complete after reviews)

| Field | Value |
|-------|-------|
| Selected option | |
| Rationale | |
| Ops owner (patching / monitoring) | |
| Security exceptions (if any) | |
| Agreed by (Dias.Works) | |
| Agreed by (SleekOptions) | |
| Date | |

---

## 10. Open questions for review

**For the Tech Lead (first review)**
1. What is the exact Azure error message from the refused update?
2. Was the redeploy done with `az container create` (imperative) or a YAML/Bicep template? Which properties differed from the live group?
3. Does `az container restart` re-pull the updated image tag in our subscription? **[VERIFY]**
4. Can the IL and the IBKR Gateway be split into two containers without code changes (IL calling the gateway by hostname instead of localhost)?
5. Can the gateway run with `listenSsl: false` behind a TLS-terminating proxy, and is the `ips` allow-list configured?

**For the Client Architect (second review)**
6. Who will own OS patching, hardening, monitoring and backups if we choose a VM?
7. Is a custom domain (for example `gateway.sleekoptions.com`) available for a trusted certificate?
8. Preferred secret store: Key Vault, or another standard?
9. Is a managed platform (ACA / App Service) preferred over a VM, given the ops trade-off?
10. Expected number of customer accounts in the next 6–12 months (drives VM vs ACA vs AKS for container-per-customer)?
11. Any network constraints (VNet integration, private endpoints, allowed regions)?

---

## 11. References

- `Research/Deployment/Azure-ACIvsVM.md` — tech lead recommendation
- `Research/Deployment/DockerVM-CostAndSetup-ClientRequest.html` — VM cost, setup and access request
- `Research/Tech-Approach-Multi-Account-Gateway-Containers.md` — multi-account, container-per-customer approach
- `Testing/Test-Plan-Paper-Trading-Progression.md` — test plan (Production paper testing)

---

*Prepared by Dias.Works (Architect). Draft for Tech Lead review, then Client Architect review. Items marked [VERIFY] to be confirmed in the SleekOptions Azure subscription. Cost figures are indicative.*
