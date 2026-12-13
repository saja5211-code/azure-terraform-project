# Cloud Website Deployment: Infrastructure as Code with Terraform and Azure (Containerized)

**Course:** Cloud Computing & DevOps Engineering
**Instructor:** M.Sc. Abdelhakim Rashid
**Repository:** https://github.com/saja5211-code/azure-terraform-project

## Authors

| Name | Student ID | Role |
|---|---|---|
| Israa Tareq Alawami | 5860 | Person 1: website, Docker image, Docker Hub, GitHub Actions plan job |
| Saja Emad Elmansouri | 5211 | Person 2: Terraform provider, remote state, Azure networking |
| Ahlam Mohammad Almansouri | 4974 | Person 3: Azure VM, startup script, GitHub Actions apply job |

## Project Description

We deploy a small website to Microsoft Azure with no manual server setup.

1. The website (HTML and CSS) is packaged as a **Docker image** and published to **Docker Hub**.
2. **Terraform** creates the Azure infrastructure: a resource group, a virtual network, a subnet, a static public IP, a network security group, a network interface and an Ubuntu virtual machine.
3. When the VM starts, a **startup script** installs Docker, pulls our image from Docker Hub and runs it on port 80.
4. **GitHub Actions** automates everything. A Pull Request runs `terraform plan`. A push to `main` runs `terraform apply`, but only after a team member manually approves it.

The website is then available at the public IP address of the virtual machine.

## Architecture

```mermaid
flowchart LR
    Dev[Developer] -->|Pull Request| GH[GitHub repository]
    GH -->|PR: terraform plan| GA[GitHub Actions]
    GH -->|push to main: terraform apply<br/>after manual approval| GA
    GA -->|Azure login with GitHub Secrets| AZ
    GA <-->|remote state| ST[(Azure Blob Storage<br/>tfstate)]
    subgraph AZ[Azure: rg-cloud-website-team]
        VNET[VNet 10.0.0.0/16] --> SUB[Subnet 10.0.1.0/24]
        SUB --> NSG[NSG: allow 22 and 80]
        SUB --> NIC[Network Interface]
        PIP[Static Public IP] --> NIC
        NIC --> VM[Ubuntu 22.04 VM<br/>Docker container on port 80]
    end
    DH[Docker Hub<br/>israa58600/cloud-website] -->|docker pull| VM
    User[Visitor] -->|http://public-ip| PIP
```

## Repository Structure

| File | Purpose |
|---|---|
| `index.html`, `style.css` | The website |
| `Dockerfile` | Builds the website image (Nginx) |
| `.dockerignore` | Keeps Terraform files, secrets and Git data out of the image |
| `providers.tf` | Azure provider and remote backend (state in Azure Blob Storage) |
| `main.tf` | All Azure resources and the VM startup script |
| `variables.tf` | Input variables |
| `outputs.tf` | Outputs (public IP, VM name, ...) |
| `.github/workflows/terraform.yml` | CI/CD pipeline: plan on Pull Request, approved apply on push to main |
| `.gitignore` | Keeps state files, `.terraform/` and `*.tfvars` out of Git |

## The Website

A one-page site served by Nginx. The screen is split into three full-width bands: Vanilla Cream `#F0E7D5`, Midnight Indigo `#212842`, then cream again. Each band shows one team member's name and student ID, together with the project title, a team message and the tools we used. On phones, the layout switches to centered text.

## Docker Instructions

### Dockerfile

```dockerfile
FROM nginx:alpine
COPY index.html style.css /usr/share/nginx/html/
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

- `FROM nginx:alpine` starts from a small, official Nginx web server image.
- `COPY` puts our two website files in the folder Nginx serves.
- `EXPOSE 80` documents that the container listens on port 80.
- `CMD` runs Nginx in the foreground, so the container keeps running.

### Build and test locally

```bash
docker build -t israa58600/cloud-website:latest .
docker run -d --name cloud-website-container -p 8080:80 israa58600/cloud-website:latest
```

Open http://localhost:8080 to see the site. `-p 8080:80` connects port 8080 on the laptop to port 80 inside the container. To stop and remove the container:

```bash
docker rm -f cloud-website-container
```

### Push to Docker Hub

```bash
docker login
docker push israa58600/cloud-website:latest
```

The repository on Docker Hub is **public**, so the Azure VM can download the image without a password.
Image: https://hub.docker.com/r/israa58600/cloud-website

### Verify the published image

```bash
docker rmi israa58600/cloud-website:latest
docker pull israa58600/cloud-website:latest
docker image inspect israa58600/cloud-website:latest --format "{{.Os}}/{{.Architecture}}"
```

The last command must print `linux/amd64`, the platform of the Azure VM.

## Terraform Instructions

### Files

| File | Contents |
|---|---|
| `providers.tf` | Terraform version, the `azurerm` provider and the remote backend |
| `main.tf` | All Azure resources, the common tags and the VM startup script |
| `variables.tf` | Input variables (region, VM size, Docker image, ...) |
| `outputs.tf` | Values printed after `apply` (public IP, VM name, ...) |

### Remote state

Terraform remembers what it created in a **state file**. We keep it in Azure Blob Storage, not on a laptop, so all three team members and GitHub Actions share the same state:

| Setting | Value |
|---|---|
| Resource group | `rg-cloud-website-tfstate` |
| Storage account | `stcloudwebstate01` |
| Container | `tfstate` |
| State file | `cloud-website.tfstate` |

This storage is created **once, by hand**, before the first `terraform init`:

```bash
az group create --name rg-cloud-website-tfstate --location <region>
az storage account create --name stcloudwebstate01 --resource-group rg-cloud-website-tfstate --sku Standard_LRS
az storage container create --name tfstate --account-name stcloudwebstate01
```

### Commands

```bash
terraform init        # download the provider and connect to the remote state
terraform fmt         # format the code
terraform validate    # check the code for errors
terraform plan        # preview the changes (changes nothing)
terraform apply       # create or update the resources
terraform output      # show the outputs, e.g. vm_public_ip
terraform destroy     # delete everything (only at the end of the project)
```

In the team, `plan` and `apply` run in **GitHub Actions** (see below), not on our laptops.

### Variables

| Variable | Default | Purpose |
|---|---|---|
| `location` | `belgiumcentral` | Azure region |
| `resource_group_name` | `rg-cloud-website-team` | Resource group name |
| `vm_size` | `Standard_B2als_v2` | VM size |
| `admin_username` | `azureuser` | Linux admin user |
| `docker_image` | `israa58600/cloud-website:latest` | Image the VM runs |
| `environment` | `production` | Value of the `Environment` tag |
| `ssh_public_key` | *(none, comes from the `SSH_PUBLIC_KEY` secret)* | Public key for SSH login |

### Outputs

| Output | Meaning |
|---|---|
| `vm_public_ip` | Public IP address of the website |
| `vm_name` | Name of the VM |
| `resource_group_name` | Name of the resource group |
| `docker_image` | Image running on the VM |
| `nic_id` | ID of the network interface |

## Azure Resources

All resources are in the resource group `rg-cloud-website-team`, in **Belgium Central**.

| # | Resource | Name | Configuration |
|---|---|---|---|
| 1 | Resource Group | `rg-cloud-website-team` | Holds all project resources |
| 2 | Virtual Network | `vnet-cloud-website` | Address space `10.0.0.0/16` |
| 3 | Subnet | `subnet-cloud-website` | `10.0.1.0/24` |
| 4 | Public IP | `pip-cloud-website` | Static, Standard SKU |
| 5 | Network Security Group | `nsg-cloud-website` | Allows inbound TCP **22** (SSH) and **80** (HTTP); linked to the subnet |
| 6 | Network Interface | `nic-cloud-website` | In the subnet, with the public IP |
| 7 | Linux Virtual Machine | `vm-cloud-website` | Ubuntu 22.04 LTS, `Standard_B2als_v2`, SSH key login only (no password) |

Every resource gets the same tags: `Project = cloud-website`, `Environment = production`, `Name = cloud-website-team`.

**About the VM size and region:** the plan asked for `Standard_B1s`. Azure returned `SkuNotAvailable` (no free capacity) for B1s in Austria East and Italy North, and our Azure for Students subscription only allows a few regions. We therefore deployed in **Belgium Central** with **`Standard_B2als_v2`**, a small B-series size that had free capacity there. Changing back is one line: the `vm_size` default in `variables.tf`.

## VM Startup Script

The VM receives a **cloud-init** script through `custom_data` in `main.tf`. Azure runs it automatically the first time the VM starts:

```yaml
#cloud-config
package_update: true
packages:
  - docker.io
runcmd:
  - systemctl enable docker
  - systemctl start docker
  - docker pull israa58600/cloud-website:latest
  - docker run -d --restart unless-stopped -p 80:80 israa58600/cloud-website:latest
```

| Line | What it does |
|---|---|
| `package_update` + `packages: docker.io` | Updates Ubuntu and installs Docker |
| `systemctl enable/start docker` | Starts Docker now and after every reboot |
| `docker pull` | Downloads our image from Docker Hub |
| `docker run -d -p 80:80` | Runs the website in the background on port 80 |
| `--restart unless-stopped` | Starts the container again automatically if it stops or the VM reboots |

About 3–5 minutes after `apply`, the site is ready at `http://<vm_public_ip>`.

## GitHub Actions (CI/CD)

The workflow file is `.github/workflows/terraform.yml`. It has two jobs.

### 1. Terraform Plan (runs on every Pull Request to `main`)

| Step | What it does |
|---|---|
| Checkout code | Downloads the repository onto the GitHub runner |
| Setup Terraform | Installs Terraform |
| `terraform init` | Downloads the Azure provider and connects to the remote state in Azure Blob Storage |
| `terraform fmt -check` | Fails if the code is not formatted correctly |
| `terraform validate` | Checks that the configuration is valid |
| `terraform plan` | Shows what would be created, changed or destroyed, **without changing anything** |
| Comment on PR | Posts the plan result as a comment on the Pull Request, so reviewers can read it before merging |

### 2. Terraform Apply (runs on push to `main`)

- The job uses the protected GitHub **Environment `production`**, which has required reviewers. The job **waits** until a team member clicks **Approve and deploy**.
- After approval, it runs `terraform apply -auto-approve` and creates or updates the Azure resources.

### Secrets

Azure login uses a service principal stored in **GitHub Secrets**. No credentials are written in the code:
`AZURE_CLIENT_ID`, `AZURE_CLIENT_SECRET`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, and `SSH_PUBLIC_KEY` for the VM login key.
The workflow maps them to the `ARM_*` environment variables that the Terraform Azure provider reads.

### Team workflow

Nobody pushes directly to `main`. Each person works on a branch (`person1-docker`, `person2-terraform`, `person3-vm`) and opens a Pull Request. The plan runs on the PR, a teammate reviews it, and after merging, the apply waits for manual approval.

## Screenshots

### 1. Docker image build successful (terminal)
![Docker build](screenshots/01-docker-build.png)

### 2. Docker image pushed to Docker Hub
![Docker Hub](screenshots/02-docker-hub.png)

### 3. `terraform plan` output (terminal)
![terraform plan](screenshots/03-terraform-plan.png)

### 4. `terraform apply` output (terminal)
Output of the approved `terraform apply` job (run #10, after merging PR #8): 8 resources created, and the outputs including the VM public IP.
![terraform apply](screenshots/04-terraform-apply.png)

### 5. GitHub Actions: successful plan on a Pull Request
![Plan on PR](screenshots/05-actions-plan-pr.png)

### 6. GitHub Actions: approved apply
The `Terraform Apply` job succeeded after approval in the `production` environment.
![Approved apply](screenshots/06-actions-approved-apply.png)

### 7. Containerized website in the browser (`http://<VM-IP>`)
![Website](screenshots/07-website-browser.png)

### 8. Azure Portal: resource group and resources
![Azure Portal](screenshots/08-azure-portal.png)

## Step-by-Step Solution

### Step 1: Build the website and the Docker image

1. Write `index.html` and `style.css` (the page shows the three team names and IDs).
2. Write the `Dockerfile` (Nginx, port 80) and `.dockerignore`.
3. Build and test locally:

   ```bash
   docker build -t israa58600/cloud-website:latest .
   docker run -d --name cloud-website-container -p 8080:80 israa58600/cloud-website:latest
   ```

4. Open http://localhost:8080 and check the page, then remove the test container: `docker rm -f cloud-website-container`.

### Step 2: Push the image to Docker Hub

```bash
docker login
docker push israa58600/cloud-website:latest
```

Make the Docker Hub repository **public**, so the VM can pull it without a login.

### Step 3: Prepare Azure

1. Log in: `az login`.
2. Create the remote state storage once (resource group, storage account and `tfstate` container; see *Remote state*).
3. Create a service principal for GitHub Actions:

   ```bash
   az ad sp create-for-rbac --name sp-cloud-website --role Contributor --scopes /subscriptions/<SUBSCRIPTION_ID>
   ```

   It prints `appId` (client ID), `password` (client secret) and `tenant`.
4. Create an SSH key pair for the VM: `ssh-keygen -t rsa -b 4096`.

### Step 4: Add the GitHub Secrets

In the repository: **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | Value |
|---|---|
| `AZURE_CLIENT_ID` | `appId` of the service principal |
| `AZURE_CLIENT_SECRET` | `password` of the service principal |
| `AZURE_TENANT_ID` | `tenant` |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |
| `SSH_PUBLIC_KEY` | Contents of the `.pub` key file |

### Step 5: Create the protected environment (manual approval)

**Settings → Environments → New environment → `production`**, tick **Required reviewers** and add the team members. The apply job uses this environment, so it waits for an approval.

### Step 6: Write the Terraform code

1. `providers.tf`: the `azurerm` provider and the `azurerm` backend for the remote state.
2. `variables.tf`: region, resource group name, VM size, admin user, Docker image, environment and SSH key.
3. `main.tf`: resource group, VNet, subnet, static public IP, NSG (22 and 80), NIC, the Ubuntu 22.04 VM and the cloud-init script in `custom_data`.
4. `outputs.tf`: public IP, VM name, resource group, Docker image and NIC ID.
5. Check the code locally:

   ```bash
   terraform init
   terraform fmt
   terraform validate
   ```

### Step 7: Write the GitHub Actions workflow

Create `.github/workflows/terraform.yml` with the `terraform-plan` job (Pull Requests) and the `terraform-apply` job (push to `main`, environment `production`). See *GitHub Actions (CI/CD)*.

### Step 8: Open a Pull Request (terraform plan)

```bash
git checkout -b person1-docker
git add .
git commit -m "Describe the change"
git push -u origin person1-docker
```

Open a Pull Request to `main`. The **Terraform Plan** job runs `init`, `fmt -check`, `validate` and `plan`, then posts the plan as a comment on the PR (Screenshot 5).

### Step 9: Merge and approve (terraform apply)

1. A teammate reviews the plan and merges the Pull Request.
2. The push to `main` starts the **Terraform Apply** job, which waits at the `production` environment.
3. A reviewer opens the run in the **Actions** tab, clicks **Review deployments**, ticks `production` and clicks **Approve and deploy** (Screenshot 6).
4. Terraform creates the resources and prints the outputs, including `vm_public_ip` (Screenshot 4).

### Step 10: Verify the deployment

1. Wait 3–5 minutes for cloud-init to install Docker and start the container.
2. Open `http://<vm_public_ip>` in a browser (Screenshot 7).
3. In the Azure Portal, open the resource group `rg-cloud-website-team` and check the resources and their tags (Screenshot 8).
4. Optional SSH check: `ssh azureuser@<vm_public_ip>` then `sudo docker ps` shows the running container.

### Step 11: Clean up (end of the project)

Run `terraform destroy` (or delete the resource group) to stop the Azure costs.
