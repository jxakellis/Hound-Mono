# **SSH into Instance**

ssh \-i /path/to/certificate/ targetUser@IPv4AddressOrIPv4DNS

**developmentHoundInstance**  
ssh \-i /Users/jonathanxakellis/Hound/Certificates/developmentHoundInstance.cer ubuntu@3.23.242.120

**productionHoundInstance**  
ssh \-i /Users/jonathanxakellis/Hound/Certificates/productionHoundInstance.cer ubuntu@3.16.247.48

# **Clone and Update with GIT** 

Outbound port 22 must be open for all IPs to SSH clone from git

**Clone with Bash**  
sudo bash "/home/ubuntu/parent\_dir/Hound-Mono/EC2 Scripts/clone-repo.sh"

**Update with Bash**  
sudo bash "/home/ubuntu/parent\_dir/Hound-Mono/EC2 Scripts/update-repo.sh"

**Clone directly with Git**  
sudo git \-C /home/ubuntu/parent\_dir/ clone git@github.com:jxakellis/Hound-Mono.git

# **SCP Files**

**Template**

scp \-i /path/to/certificate/ \-r /path/to/clone/from/ ubuntu@18.116.202.30:/path/to/clone/to/

**developmentHoundInstance Bash**

scp \-i /Users/jonathanxakellis/Hound/Certificates/developmentHoundInstance.cer /Users/jonathanxakellis/Hound/Hound-Server/Bash/cloneRepo.sh ubuntu@3.23.242.120:/home/ubuntu/parent\_dir/

**productionHoundInstance Bash**

scp \-i /Users/jonathanxakellis/Hound/Certificates/productionHoundInstance.cer /Users/jonathanxakellis/Hound/Hound-Server/Bash/cloneRepo.sh ubuntu@3.16.247.48:/home/ubuntu/parent\_dir/

# **Manage PM2**

**cd into folder**   
cd /home/jxakellis/Documents/Hound.nosync/Server/Node  
**Check for existing pm2 processes**  
sudo pm2 list

**Delete existing pm2 processes**  
sudo pm2 stop processNumber  
sudo pm2 delete processNumber

sudo pm2 stop server.config.js  
sudo pm2 delete server.config.js

**Run individual pm2**  
sudo pm2 start ‘NPMScript’  
sudo pm2 start ‘sudo npm \--prefix ./Development run productionServerDevelopmentDatabase’  
sudo pm2 start ‘sudo npm \--prefix ./Production run productionServerProductionDatabase’

**Run ecosystem pm2**  
sudo pm2 start server.config.js  
**Save PM2**  
sudo pm2 save —force

**Start/Stop/Restart/Reload/Delete PM2**

yourCommand \= start \|\| stop \|\| restart \|\| reload \|\| delete  
**cd into folder**   
cd /home/jxakellis/Documents/Hound.nosync/Server/Node  
**Individual PM2 process**  
sudo pm2 list  
sudo pm2 yourCommand processNumber  
**All PM2 processes**  
sudo pm2 yourCommand all  
**Ecosystem PM2 file**  
sudo pm2 yourCommand development.config.js  
sudo pm2 yourCommand production.config.js

# **Update Linux**

sudo bash "/home/ubuntu/parent\_dir/Hound-Mono/EC2 Scripts/update-linux.sh"

# **CloudWatch & Alarms**

## **EC2 Alarms**

1. Enable Detailed Monitoring (1-minute intervals)  
2. Create IAM Role for CloudWatch  
   1. [https\://us-east-1.console.aws.amazon.com/iam/home?region=us-east-2\#/roles/create](https://us-east-1.console.aws.amazon.com/iam/home?region=us-east-2#/roles/create)   
   2. Trusted Entity: AWS Service \-\> EC2  
   3. Permissions: CloudWatchAgentServerPolicy & AWSXRayWriteOnlyAccess  
   4. Name: EC2CloudWatchAgentRole  
   5. Create  
   6. Then, Modify EC2 Instance(s) IAM Role & Select EC2CloudWatchAgentRole  
3. Install CloudWatch

**\# 0\) Stop & disable the agent (ignore errors if not running)**  
sudo systemctl stop amazon-cloudwatch-agent \|\| true  
sudo systemctl disable amazon-cloudwatch-agent \|\| true

**\# 1\) (Optional) Remove collectd if it was installed earlier**  
sudo apt-get remove \-y collectd collectd-core \|\| true

**\# Remove any existing config files the service might read**  
sudo rm \-f /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json  
sudo rm \-f /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.toml  
sudo rm \-f /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.d/\*.json 2\>/dev/null \|\| true  
sudo rm \-f /opt/aws/amazon-cloudwatch-agent/bin/config.json 2\>/dev/null \|\| true

**\# 3\) (Re)install the agent (safe to re-run)**  
cd /tmp  
wget \-q https\://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb \-O amazon-cloudwatch-agent.deb  
sudo dpkg \-i \-E ./amazon-cloudwatch-agent.deb  
**\# If dpkg reports dependencies, fix them:**  
sudo apt-get install \-f \-y

**\# Write corrected config (adds required diskio.measurement \+ resources)**  
sudo tee /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \> /dev/null \<\<'JSON'  
{  
  "agent": {  
    "metrics\_collection\_interval": 60,  
    "logfile": "/opt/aws/amazon-cloudwatch-agent/logs/amazon-cloudwatch-agent.log",  
    "debug": false  
  },  
  "metrics": {  
    "append\_dimensions": {  
      "AutoScalingGroupName": "\${aws:AutoScalingGroupName}",  
      "ImageId": "\${aws:ImageId}",  
      "InstanceId": "\${aws:InstanceId}",  
      "InstanceType": "\${aws:InstanceType}"  
    },  
    "metrics\_collected": {  
      "cpu": {  
        "resources": \["\*"\],  
        "measurement": \["cpu\_usage\_user"\],   
        "totalcpu": true,  
        "metrics\_collection\_interval": 60  
      },  
      "mem": {   
        "measurement": \["mem\_used\_percent"\],   
        "metrics\_collection\_interval": 60   
      },  
      "disk": {  
        "resources": \["\*"\],  
        "measurement": \["used\_percent"\],  
        "ignore\_file\_system\_types": \["sysfs","devtmpfs","overlay"\],  
        "metrics\_collection\_interval": 60  
      }  
    }  
  },  
  "logs": {  
    "logs\_collected": {  
      "files": {  
        "collect\_list": \[  
          {  
            "file\_path": "/var/log/syslog",  
            "log\_group\_name": "/ec2/\$(hostname)/syslog",  
            "log\_stream\_name": "{instance\_id}"  
          }  
        \]  
      }  
    }  
  }  
}  
JSON

**\# 5\) Fetch config & start the agent (ensures the service uses the new file)**  
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \\  
  \-a fetch-config \-m ec2 \\  
  \-c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \-s

**\# 6\) Enable on boot & verify**  
sudo systemctl enable amazon-cloudwatch-agent  
sudo systemctl status amazon-cloudwatch-agent \--no-pager

**\# 7\) Quick log tail**  
tail \-n 80 /opt/aws/amazon-cloudwatch-agent/logs/amazon-cloudwatch-agent.log