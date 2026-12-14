**Configure Instance**

- Create unique security group  
- Create unique key pair  
- Assign availability zone to exactly same as database (us-east-2c)  
- Assign minimum amount of storage as possible (\~10 GBs)  
- Assign minimum processing required (\~t2.medium)

**Create Instance**  
**Make Key Pair Immutable**  
chmod 400 /path/to/certificate.pem  
**SSH Into Instance**  
ssh \-t /path/to/certificate.pem ubuntu@0.0.0.0  
**Update apt**  
sudo apt update  
**Install NPM**   
sudo apt install npm  
**Install Sudo Node LTS**  
sudo npm cache clean \-f  
sudo npm install \-g n  
sudo n stable  
**Install NVM\***  
curl \-o- https\://raw.githubusercontent.com/nvm-sh/nvm/v0.39.1/install.sh \| bash  
\*disconnect and re-ssh into instance of nvm command isn’t recognized  
**Install Non-Sudo Node LTS**  
nvm install –lts  
**Check Node Version**  
node \-v  
sudo node \-v  
(both should be the stable LTS build, as of 10/22/2022 it’s v16.18.0)  
**Install Latest PM2 Version**  
sudo npm install pm2@latest \-g  
**Make PM2 Launch on System Startup**  
sudo pm2 startup systemd  
(to remove: pm2 unstartup systemd)  
**Setup Startup Script**  
sudo env PATH=\$PATH:/home/ubuntu/.nvm/versions/node/v16.18.0/bin /usr/local/lib/node\_modules/pm2/bin/pm2 startup systemd \-u ubuntu \--hp /home/ubuntu  
**Enable Startup Script**  
sudo systemctl enable pm2-ubuntu  
**Save PM2 Processes (so upon reboot, it knows what processes to start up)**  
sudo pm2 save –force  
**Generate Key for Git Clone**  
sudo ssh-keygen \-t rsa \-C “GitHub" \-b 4096   
(copy pasting this command might not work, type in if problems)  
**Retrieve Public Key**  
sudo cat /root/.ssh/id\_rsa.pub   
(something similar should output: ssh-rsa AAAAxxxxxYMapw== GitHub)  
**Create GitHub SSH key**   
Go to GitHub’s website and create a new SSH key. Paste output from the above step when it asks for a key  
**Add Key to SSH-Agent**  
sudo su  
eval \`ssh-agent \-s\`  
ssh-add \~/.ssh/id\_rsa  
exit  
**Verify GitHub connection**  
ssh \-vT [git@github.com](mailto:git@github.com)  
**Make Folder to Host Clone**  
cd /home/ubuntu/  
mkdir parent\_dir  
**SCP and Git Cloning**  
[https\://docs.google.com/document/d/1oWGMiHvEKnpiKrlPGjAcE3\_FMNnm5\_HdvQ4coZ6kBRY/edit?usp=sharing](https://docs.google.com/document/d/1oWGMiHvEKnpiKrlPGjAcE3_FMNnm5_HdvQ4coZ6kBRY/edit?usp=sharing)   
**Allow EC2 to Connect to RDS**  
AWS RDS \-\> Databases \-\> targetDatabase  
“Actions”  
“Setup EC2 Connection”  
Select EC2 Instance  
Follow Steps  
**Create Elastic IP**  
Go to AWS EC2 Page  
Select “Elastic IPs” from sidebar  
“Allocate Elastic IP address”  
Once allocated, select elastic IP from “Elastic IPs” page  
Under “Actions”, associate that elastic IP with an EC2 instance  
**Add Elastic IP to DNS**  
Elastic IP is static, therefore it’s a constant way to reference the EC2 instance  
**Copy productionIndicator.txt**  
If production AWS EC2 Instance, copy productionIndicator.txt into parent\_dir  
**Change EC2 Protection Configuration**  
targetInstance \-\> Actions \-\> Instance Settings \-\> Enable Protections  
**Update Linux**  
sudo bash /home/ubuntu/parent\_dir/Hound-Server/Bash/updateLinux.sh

