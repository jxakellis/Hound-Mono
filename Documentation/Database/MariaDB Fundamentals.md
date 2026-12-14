**Creating Admin Account**

sudo mysql \-u root  
CREATE USER 'admin'@'%' IDENTIFIED BY ’password’;  
GRANT ALL PRIVILEGES ON \*.\* TO 'admin'@'%' WITH GRANT OPTION;  
USE mysql;  
DELETE FROM user WHERE user \= ‘’; (deletes anonymous users)  
FLUSH PRIVILEGES;  
exit;

**Starting & Stopping**

**Brew**  
brew services list

* List all managed services fdbr the current user (or root).

brew services run marian

* Run the service formula without registering to launch at login (or boot).

brew services start mariadb

* Start the service formula immediately and register it to launch at login (or boot).

brew services stop mariadb

* Stop the service formula immediately and unregister it from launching at login (or boot).

brew services restart mariadb

* Stop (if necessary) and start the service formula immediately and register it to launch at login (or boot).

brew services cleanup

* Remove all unused services.

**Start / Stop Server**  
mysql.server start  
mysql.server stop  
mysql.server

* shows commands

**if pid error**

* shutdown; (sql statement)

OR   
ps \-e \| grep mysql

* lists current mysql processes

kill \-9 pidNumber

* kills target mysql process, find pidNumber right before “ttys001”

**Login**  
sudo mariadb \-u root

**Execute Script**  
source filePath (not parenthesis)  
e.g. source /Users/jonathanxakellis/Library/DBeaverData/workspace6/General/Scripts/Truncate and Insert Defaults.sql;

**Other (once logged in)**  
show databases;