# Azure Multi-Region Disaster Recovery Project

An end-to-end multi-region Active-Passive Disaster Recovery (DR) architecture built on Microsoft Azure using Terraform (v4.x), GitHub Actions, Azure Traffic Manager, Azure SQL Failover Group, and Azure Managed Grafana (v12).

---

## 🏛️ Architecture Overview

```mermaid
flowchart TD
    User([User / Client Request]) --> TM[Azure Traffic Manager\nPriority Routing Profile]

    subgraph Primary Region ["Primary Region: UAE North"]
        AppA[Primary Web App\nLinux Node.js B1]
        SQLA[(Primary SQL Server & Database\nBasic Tier)]
    end

    subgraph Secondary Region ["Secondary Region: Korea Central"]
        AppB[Secondary Web App\nLinux Node.js B1]
        SQLB[(Secondary SQL Server & Database\nGeo-Replica)]
    end

    TM -- "1. Priority 1 (Default)" --> AppA
    TM -. "2. Automatic Failover (~30s RTO)" .-> AppB

    SQLA == "Active Geo-Replication\n(Failover Group)" ==> SQLB

    Grafana[Azure Managed Grafana v12] -- "Live Monitoring Reader Role" --> AzureMonitor[Azure Monitor]
    AzureMonitor -- Health Data --> AppA
    AzureMonitor -- Health Data --> AppB
```

---

## 📁 Repository Structure

```text
.
├── infra/
│   ├── main.tf                 # Root Terraform manifest (Traffic Manager, SQL FG, Grafana)
│   ├── variables.tf            # Root input variables (Locations, Passwords)
│   ├── outputs.tf              # Infrastructure outputs (URLs, FQDNs, Endpoints)
│   └── modules/
│       └── region/
│           ├── main.tf         # Region App Service Plan (B1) & Web App (Node.js)
│           ├── variables.tf    # Module inputs
│           └── outputs.tf      # Module outputs (app_hostname, app_id, etc.)
└── .github/workflows/
    └── infra.yml              # On-demand Apply & Destroy CI/CD workflow
```

---

## 🛠️ Prerequisites & Setup

### 1. Required Tools
- [Azure CLI (`az`)](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli)
- [Terraform CLI (>= 1.5.0, Provider ~> 4.0)](https://developer.hashicorp.com/terraform/downloads)

Check versions and authenticate:
```bash
az --version
terraform --version
az login
az account show
```

---

## 🔐 GitHub Secrets Configuration

To execute automated deployments via GitHub Actions (`.github/workflows/infra.yml`), add the following secrets under **GitHub Repository → Settings → Secrets and variables → Actions**:

1. **Create Azure Service Principal:**
   ```bash
   az ad sp create-for-rbac --name "dr-project-sp" --role Contributor \
     --scopes /subscriptions/<YOUR_SUBSCRIPTION_ID> --sdk-auth
   ```

2. **Required Secrets:**
   | Secret Name | Description / Value |
   |---|---|
   | `AZURE_CREDENTIALS` | Full JSON output from `az ad sp create-for-rbac` |
   | `AZURE_CLIENT_ID` | `appId` value from Service Principal JSON |
   | `AZURE_CLIENT_SECRET` | `password` value from Service Principal JSON |
   | `AZURE_TENANT_ID` | `tenant` value from Service Principal JSON |
   | `AZURE_SUBSCRIPTION_ID` | Your Azure Subscription ID |
   | `SQL_PASSWORD` | Strong database password (e.g., `P@ssw0rd12345!`) |

---

## 🚀 Deployment Instructions

### Option A: Via GitHub Actions (CI/CD)
1. Go to **Actions** tab in GitHub.
2. Select **Manage DR Infra**.
3. Click **Run workflow** ➔ Select `apply`.
4. Deployment completes in ~10–12 minutes.

### Option B: Local Terraform CLI
```bash
cd infra
terraform init
terraform apply -var="sql_password=P@ssw0rd12345!" -auto-approve
```

---

## 🧪 Chaos Testing & Live Failover Demo

### 1. Test Normal Routing (Primary Region A - UAE North)
```bash
curl http://<TRAFFIC_MANAGER_FQDN>/health
```
**Expected Output:** `Healthy response from primary region`

### 2. Simulate Regional Outage (Chaos Moment)
Stop the Primary Web App process:
```bash
az webapp stop --name <PRIMARY_APP_NAME> --resource-group dr-project-rg
```

### 3. Monitor Automatic Rerouting (Secondary Region B - Korea Central)

**On Windows PowerShell:**
```powershell
while ($true) {
    (Invoke-WebRequest -Uri "http://<TRAFFIC_MANAGER_FQDN>/health" -UseBasicParsing -Headers @{"Host"="<SECONDARY_APP_HOSTNAME>"}).Content
    Start-Sleep -Seconds 3
}
```

**On Linux / macOS:**
```bash
while true; do curl -s http://<TRAFFIC_MANAGER_FQDN>/health; echo ""; sleep 3; done
```

**Expected Output:** `Healthy response from secondary region`

### ⏱️ Measured Failover Performance
- **Probe Detection Window:** 10s interval × 2 failures + 5s timeout = **~25s**
- **Measured RTO (Recovery Time Objective):** **~30 Seconds**

### 4. Restore Primary Region
```bash
az webapp start --name <PRIMARY_APP_NAME> --resource-group dr-project-rg
```

---

## 📊 Live Health Monitoring (Azure Managed Grafana)

1. Open Azure Managed Grafana Workspace ➔ Open Endpoint URL.
2. Ensure **Azure Monitor** data source is connected.
3. Add a **Time Series** metric visualization for `Microsoft.Web/sites`:
   - Query A: `primary-dr-app-wemm9w` (Metric: `Requests`, Aggregation: `Sum`)
   - Query B: `secondary-dr-app-wemm9w` (Metric: `Requests`, Aggregation: `Sum`)
4. Save the dashboard as `"Azure Multi-Region DR Dashboard"`.

---

## ♻️ Tear Down & Cost Control

To prevent unexpected billing, tear down the environment immediately after testing:

### Option A: GitHub Actions
Run workflow **Manage DR Infra** with input `destroy`.

### Option B: Local CLI
```bash
cd infra
terraform destroy -var="sql_password=P@ssw0rd12345!" -auto-approve
```

---

## 📄 Resume Bullets

- *Designed and deployed a multi-region Active-Passive disaster recovery architecture on Azure (UAE North & Korea Central) using Terraform, provisioning dual-region App Services, Azure SQL Failover Groups, and Azure Traffic Manager with Priority routing.*
- *Automated cloud infrastructure lifecycle via GitHub Actions on-demand workflows, enabling cost-effective ephemeral environment deployment and zero-waste teardowns.*
- *Executed chaos engineering tests by simulating regional outages, measuring an automated failover Recovery Time Objective (RTO) of ~30 seconds, validated live via Azure Managed Grafana v12 dashboards.*
