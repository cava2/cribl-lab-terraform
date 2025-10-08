# Validation

```aiignore
cd terraform/envs/dev

# Reconfigure backend (only needed once after backend change)
terraform init -reconfigure

# Create/select the cohort workspace
terraform workspace list
terraform workspace new cohort-01
terraform workspace select cohort-01
```
```aiignore
# My dev.cohort-01.tfvars

region    = "eu-west-2"
vpc_cidr  = "10.42.0.0/16"

user_cidrs = ["0.0.0.0/0"]
ssh_cidrs  = ["0.0.0.0/0"]

students = {
  ma = { name = "Mahir Ali", index = 1 }
  al = { name = "Ali",       index = 2 }
}

```


```aiignore
# Validate & plan
terraform validate
terraform plan -var-file="dev.cohort-01.tfvars"

# Apply
terraform apply -var-file="dev.cohort-01.tfvars"
```

## Output

```aiignore
Apply complete! Resources: 68 added, 0 changed, 0 destroyed.                                                                                                                                                                        
                                                                                                                                                                                                                                    
Outputs:                                                                                                                                                                                                                            
                                                                                                                                                                                                                                    
efs_dns_per_student = {                                                                                                                                                                                                             
  "al" = "fs-03a14d9ea6a234109.efs.eu-west-2.amazonaws.com"
  "ma" = "fs-01bcf558439861081.efs.eu-west-2.amazonaws.com"
}
haproxy_eip_ips = {
  "al" = "13.42.176.111"
  "ma" = "51.24.53.187"
}
haproxy_key_name = "cribl--haproxy-key"
haproxy_private_key = <sensitive>
haproxy_public_ips = {
  "al" = ""
  "ma" = ""
}
leaders_ips = {
  "al" = [
    "10.42.34.149",
    "10.42.35.176",
  ]
  "ma" = [
    "10.42.18.216",
    "10.42.19.148",
  ]
}
student_private_subnets = {
  "al" = [
    "subnet-0474bef4cc9dc8d00",
    "subnet-0c11a2d09097b55e1",
  ]
  "ma" = [
    "subnet-0f1eb0ef120e2ba81",
    "subnet-0230ba3004854489c",
  ]
}
student_public_subnets = {
  "al" = "subnet-0f7b11f54d1d0a421"
  "ma" = "subnet-04bd8c0776f74e88b"
}
student_summary = {
  "al" = {
    "efs_dns" = "fs-03a14d9ea6a234109.efs.eu-west-2.amazonaws.com"
    "haproxy_eip" = "13.42.176.111"
    "leader_ips" = [
      "10.42.34.149",
      "10.42.35.176",
    ]
    "worker_ip" = "10.42.34.48"
  }
  "ma" = {
    "efs_dns" = "fs-01bcf558439861081.efs.eu-west-2.amazonaws.com"
    "haproxy_eip" = "51.24.53.187"
    "leader_ips" = [
      "10.42.18.216",
      "10.42.19.148",
    ]
    "worker_ip" = "10.42.18.33"
  }
}
vpc_id = "vpc-07db4f3cfb6f8719d"
worker_private_ips = {
  "al" = "10.42.34.48"
  "ma" = "10.42.18.33"
}
```
### One VPC has been created per cohort
![img.png](Screenshots/img.png)

### VPC RESOURCE MAP, SUBNETS AND ROUTE ASSOCIATIONS
![img_1.png](Screenshots/img_1.png)
![img_2.png](Screenshots/img_2.png)

### EC2 INSTANCES (Running, Four per student)
![img_3.png](Screenshots/img_3.png)

### 1 EFS PER STUDENT
![img_4.png](Screenshots/img_4.png)

### SSH KEY HAS BEEN CREATED IN terraform/envs/dev/keys FOLDER an
![img_1.png](Screenshots/img_6.png)

### ENABLED SSH AGENT FORWARDING
```aiignore
#Start the service (if not already running): 
Start-Service ssh-agent
Set-Service -Name ssh-agent -StartupType Automatic

#**Add your key to the Windows agent:**
ssh-add C:\path\to\cribl-haproxy-key.pem

#Connect to the HAProxy with the -A flag:
ssh -A ec2-user@<haproxy-public-ip>
```

### Connected to HAProxy EC2
![img_2.png](Screenshots/img_7.png)

## Cribl Stream High-Availability Deployment

The Cribl Stream distributed environment consists of:

- Two Leaders (Primary + Failover) using NFS to share a lease.
- Workers which communicate with the leader via port 4200, through a load balancer
- A load balancer in front of the UI, we chose HAProxy

Things to note: Worker communicates with the leader through the load balancer, the load balancer is the one that monitors the leaders heartbeat and decides which leader to send traffic to.

The machine being used to build this is a Amazon Linux 2023 on EC2 machine.

USEFUL IPs (example):

- **Leader‑A**: 10.42.18.216

- **Leader‑B (Failover)**: 10.42.19.148

- **HAProxy**: 18.170.17.145

- **Worker‑1**: 10.42.18.33

`ssh ec2-user@10.42.18.216`

## Install the active and failover leader nodes (Same steps for both)

### Verify Mount
![img_9.png](Screenshots/img_9.png)
```aiignore
[root@ip-10-42-18-216 ~]# mount | grep cribl
127.0.0.1:/ on /opt/cribl-efs type nfs4 (rw,relatime,vers=4.1,rsize=1048576,wsize=1048576,namlen=255,hard,noresvport,proto=tcp,port=20820,timeo=600,retrans=2,sec=sys,clientaddr=127.0.0.1,local_lock=none,addr=127.0.0.1,_netdev)
```

```aiignore
sudo -i
cd ~

#Install Git
sudo dnf install -y git


#Install Cribl, check for architecture
# Can be https://cdn.cribl.io/dl/latest-x64 or url=https://cdn.cribl.io/dl/latest-arm64
uname -m

# Pull down the Cribl Binary and Un-tar it
curl -Lso - $(curl https://cdn.cribl.io/dl/latest-x64) | sudo tar zxvC /opt/

# curl https://cdn.cribl.io/dl/latest-x64
# This first call queries the Cribl CDN. It returns a URL pointing to the latest 
# available x64 `.tar.gz` build of Cribl Stream or Edge.
# Flags:
	-L: Follow any HTTP redirects
        
    -s: Silent mode (no progress bar)
        
    -o: Output to stdout instead of saving to a file


#| sudo tar zxvC /opt/

# This unpacks the streamed archive directly into `/opt/`
    
# Flags:
    
    - `z`: Decompress with gzip  
    - `x`: Extract the archive
    - `v`: Verbose (shows file names)
    - `C /opt/`: Change to `/opt/` before extracting
      
# sudo` ensures you have the right permissions to write to `/opt/`

# Set the Cribl Home Directory
echo 'export CRIBL_HOME="/opt/cribl"' | sudo tee -a ~/.bashrc
source ~/.bashrc
echo $CRIBL_HOME

# Create a Cribl User
sudo adduser cribl
sudo passwd cribl

# Add Cribl User to the sudo group
# sudo usermod -aG sudo cribl or sudo usermod -aG wheel cribl
# Amazon Linux 2023 the right admin group is `wheel` (not `sudo`).
sudo usermod -aG wheel cribl

# Local install dir
sudo chown -R cribl:cribl /opt/cribl

# The mounted share
sudo chown -R cribl:cribl /opt/cribl-efs

# Generate the Cribl SystemD Service File
sudo /opt/cribl/bin/cribl boot-start enable -m systemd -u cribl
```
```aiignore
# Creates a directory named `cribl.service.d` under the systemd unit path. 
# This directory is where you place override files `override.conf` to customise how the`cribl.service` behaves.

sudo mkdir /etc/systemd/system/cribl.service.d

# Create and edit the `override.conf`
sudo systemctl edit cribl

[Service]
AmbientCapabilities=CAP_NET_BIND_SERVICE
TimeoutSec=600
Environment="CRIBL_DIST_MASTER_FAILOVER_VOLUME=/opt/cribl-efs"
Environment="CRIBL_DIST_MODE=leader"
Environment="CRIBL_DIST_MASTER_RESILIENCY=failover"
Environment="CRIBL_DIST_MASTER_FAILOVER_MISSED_HB_LIMIT=3"
Environment="CRIBL_DIST_MASTER_FAILOVER_PERIOD=5s"
LimitNOFILE=65536
LimitNPROC=65536 

# Press CTRL+x, then y, then hit enter, to save once you’ve add the above
sudo vi /etc/sysctl.conf

# At the bottom of the file, add the following to set a higher file limit
fs.file-max = 500000

# Check System-Wide File Limit
cat /proc/sys/fs/file-max

# Increase User-Level File Descriptor Limit
sudo vi /etc/security/limits.conf

# Add the following to the new file
cribl   soft   nofile   65536
cribl   hard   nofile   65536

# Enable the SystemD file to start on boot
sudo systemctl enable cribl

# Start Cribl
sudo systemctl start cribl

# Check for errors
cd /opt/cribl/log/
tail -20f cribl.log

#Go to the settings app and add your License
#Click Global > Licensing > Add License

# Return to your leader instance
sudo systemctl restart cribl

```
![img_10.png](Screenshots/img_10.png)
![img_11.png](Screenshots/img_11.png)

Now that both leaders are up and running...

### Configuring the HAProxy

```aiignore
# Install HAProxy
sudo -i
dnf install -y haproxy
systemctl enable --now haproxy

# Configure HAProxy (UI on :9000 → leaders :9000; workers on :4200 → leaders :4200)
cat >/etc/haproxy/haproxy.cfg <<'HAP'
global
  log /dev/log local0
  maxconn 20000
  daemon

defaults
  log     global
  mode    http
  option  dontlognull
  timeout connect 5s
  timeout client  60s
  timeout server  60s

# Cribl UI: 9000 -> leaders' 9000; only route to active (health=200)
frontend cribl_ui
  bind *:9000
  option httpclose
  option forwardfor
  default_backend cribl_ui_be

backend cribl_ui_be
  mode http
  option httpchk GET /health
  http-check expect status 200
  server leader1 10.0.3.200:9000 check
  server leader2 10.0.8.141:9000 check backup

# Workers: 4200/TCP -> leaders' 4200, prefer leader1
listen cribl_cluster
  mode tcp
  bind *:4200
  option tcp-check
  timeout client  2h
  timeout server  2h
  server leader1 10.0.3.200:4200 check
  server leader2 10.0.8.141:4200 check backup
HAP

systemctl restart haproxy
systemctl status haproxy --no-pager
```

![img_12.png](Screenshots/img_12.png)

1. HAProxy started successfully.
2. Config files loaded correctly from /etc/haproxy/haproxy.cfg and /etc/haproxy/conf.d/.
3. It’s ready to accept traffic (e.g., on port 9000 or 4200).

## ONE LAST STEP IS TO ADD LICENSE


In this case we access UI through HAProxy in the browser:
http://51.24.53.187:9000/

username=admin

password=admin

Register Product

Go to Cribl Stream - Manage
Go to the settings app and add your License
Click **Global > Licensing > Add License**

```
# Return to your leader instance
sudo systemctl restart cribl
```

If you go to monitoring/system/leaders you should find both leaders active, one as primary and the other as standby.
If the primary goes down the standby leader will take over.

![img_13.png](Screenshots/img_13.png)

## Install the worker nodes

```
sudo -i
uname -m
sudo dnf install git -y

curl -Lso - $(curl https://cdn.cribl.io/dl/latest-arm64) | sudo tar zxvC /opt
or
curl -Lso - $(curl https://cdn.cribl.io/dl/latest-x64) | sudo tar zxvC /opt

sudo adduser cribl
sudo passwd cribl

sudo usermod -aG wheel cribl
sudo chown -R cribl:cribl /opt/cribl 

sudo su cribl

sudo /opt/cribl/bin/cribl boot-start enable -m systemd -u cribl

sudo mkdir /etc/systemd/system/cribl.service.d

```

Finding your AUTH token:

1.  Log in to a leaders UI
2.  Under Stream, click Manage
3.  On the left hand side, click Workers
4.  Add/Update Worker Node
5.  Linux -> Add
6.  Look into the script box and copy everything between token= and &. 
 **(not including** `token=` **and** `&user` themselves!)
7.  Copy the AUTH token

```
# Create and edit the override.conf
sudo systemctl edit cribl

# Add the folowing to the override file
[Service]
AmbientCapabilities=CAP_NET_BIND_SERVICE CAP_DAC_READ_SEARCH CAP_SYS_PTRACE
Environment="CRIBL_HOME=/opt/cribl"
Environment="CRIBL_DIST_MODE=worker"
Environment="CRIBL_DIST_LEADER_URL=tcp://<YOUR-AUTH-TOKEN>@<YOUR-CRIBL-ENDPOINT>:4200?group=<GROUP_NAME>"

#IN MY CASE (Pointing to HA:
Environment="CRIBL_DIST_LEADER_URL=tcp://JLZcFKWcWCk0lUVDHiMDXHKX86D8YP7B@10.0.11.12:4200?group=default"


```

Replace YOUR-AUTH-TOKEN with the token u just copied.
Replace YOUR-CRIBL-ENDPOINT with the private ip of the HAProxy @10.0.11.12:4200
Replace GROUP_NAME with the name of the worker group you want to use.


```
# Editing sysctl
sudo vi /etc/sysctl.conf

net.core.rmem_max = 26214400   
net.core.rmem_default = 26214400 
net.core.netdev_max_backlog = 4096
vm.max_map_count = 262144
vm.dirty_ratio = 40
fs.file-max = 500000
net.ipv4.tcp_max_syn_backlog = 4096
net.ipv4.tcp_fin_timeout = 30
net.ipv4.tcp_rmem = 4096 87380 4194304
fs.aio-max-nr = 1048576
kernel.shmmax = 68719476736
vm.swappiness = 10
fs.inotify.max_user_watches = 524288
```
```aiignore
sudo sysctl -p
sudo systemctl daemon-reload
sudo systemctl enable cribl
sudo systemctl start cribl
systemctl status cribl --no-pager

# Check logs for errors
cd /opt/cribl/log/
tail -100f /opt/cribl/log/cribl.log | grep "connect"
```
![img.png](Screenshots/img_14.png)

