**Update non-sudo node to stable**   
nvm install \--lts

**Update sudo node to stable**   
*(if npm not installed)* sudo apt install npm  
sudo npm cache clean \-f  
sudo npm install \-g n  
sudo n stable 

**Run node project**  
**cd into folder** (where package.json is)  
cd /home/jxakellis/Documents/Hound/Server/Node  
**Run project (have to run as sudo in order to access correct node version and to have access to certs/keys for HTTPS)**  
sudo npm run scriptName

**Install Package**  
npm install packageName *(-D flag development dependency, \-g flag global dependency)*

**Uninstall Package**  
npm uninstall packageName

*(if that doesn’t work)*  
remove node\_module file  
remove package-lock.json  
remove whatever from package.json  
run npm install *(to reinstall manually deleted packages)*

**Manifest FIle (store important info about project/package)**  
This is important for when you share code, so dependencies are synced across devices

* Manifest file: package.json  
* Create:  
  * npm init (step by step)  
  * npm init \-y (everything default)  
* package-lock.json: documents the exact version of ALL dependencies (even the dependencies of your dependcies), so that in the future everything will be the right version

Once installed package: const \_ \= require(‘packageName’)

**Types of Depenendencies**   
regular: used in development and publishing of app  
development: used in development but not required for publishing

**Dependency Script**  
Makes the package perform specific functions (edit this package.json)

* “start”: runs after npm start  
* “install”: runs after package instillation  
* “customName”: 

**Invoke Script**

* npm scriptName (standard script name)  
  * npm start  
* npm run scriptName (custom script name)  
  * npm run custom

**GitHub Dependency Management**  
You don’t want to upload your dependencies to GitHub (bloats)

To make github ignore files:

* Make .gitignore file  
* Add file path of files to .gitignore (.e.g. /node\_modules)

If downloaded project, to install dependendcies:

* npm install (while on package.json file)

**Error: “listen EADDRINUSE: address already in use”**

We try to kill everything node related or on that port

* Get Node Processes:  
  * ps aux \| grep node  
* Kill Specific Process:  
  * kill \-9 nodeProcessPID  
* Kill All Node Processes:  
  * killall \-9 node  
* Kill All Port 5000 Processes:  
  * lsof \-n \-i4TCP:5000 \| grep LISTEN \| tr \-s ' ' \| cut \-f 2 \-d ' ' \| xargs kill \-9