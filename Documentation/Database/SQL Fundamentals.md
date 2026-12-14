**SQL Overview**  
**Terminology**

**Relational Database:** Organizes information into one or more tables  
**Table:** Collection of data organized into rows and columns  
**Column:** Set of data values of a particular type  
**Row:** Single record in a table  
**Primary Key:** A column that uniquely identifies each row of a table (e.g. *customer\_id* in *customers* table)

* Value cannot be NULL  
* Value must be unique, can’t repeat (two customers can’t have same customer\_id)  
* A table can’t have more than one primary key column

**Foreign Key:** The primary key for one table that appears in a different table (e.g. *orders* table has order\_id (P.K.), customer\_id (F.K.), subscription\_id (F.K.), and purchase\_date.)

**Example:** Celebs Database, SELECT \* FROM celebs;  
Celebs is the table  
Column îs data value types, id, name, and age  
Row is the actual data, first row is id of 1, name of Justin Bieber, and age of 22

**Statements**

Text recognized as a valid command  
   
**Example:** CREATE TABLE table\_name (  
  			 column\_1 data\_type,   
			 column\_2 data\_type,   
 		         column\_3 data\_type  
			);

* CREATE TABLE is a clause. **Clauses (aka commands)** perform specific tasks and (by convention) are written in capitals.  
* table\_name is the name of the table that the command is applied to  
* (column\_1 data\_type,  column\_2 data\_type,  column\_3 data\_type) is a parameter. **Parameter** is a list of columns, data types, or values used as argument for the clause.

**Create**  
Create new table from scratch in the database

**Example:** CREATE TABLE celebs (  
 	       	   id INTEGER,   
		   name TEXT,   
		   age INTEGER  
		   );

* CREATE TABLE means create new table  
* celebs is the table name  
* ( id INTEGER, name TEXT, age INTEGER) is list of parameters defining each column  
  * id is first column with type INTEGER  
  * name is second column with type TEXT  
  * age is third column with type INTEGER

**Insert**   
Inserts a new row into a table  
**Example:** INSERT INTO celebs(id, name, age) VALUES (1, ‘Justin Bieber’, 22);

* INSERT INTO is clause to add row(s)  
* celebs is the table  
* (id, name, age) is a parameter to identify the columns that are being inserted into  
* VALUES identifies the data being inserted  
* (1, ‘Justin Bieber’, 22\) is a parameter

**Select**  
Fetches data from database  
**Example:** SELECT name FROM celebs;

* SELECT is a clause to query data  
* name specifies the column to query data from (\* allows you to select all columns)  
* FROM celebs specifies the table

Select statements always **return a new table** called the **result set**

**Usages:**  
Selecting Columns

* SELECT name FROM celebs;  
* SELECT columnA, columnB FROM celebs;  
* SELECT \* FROM celebs;

**Alter**  
https\://www\.tutorialspoint.com/sql/sql-alter-command.htm  
Adds a new column to a table, can also remove or modify

**Example:** ALTER TABLE celebs ADD COLUMN twitter\_handle TEXT;

* ALTER TABLE is a clause to make changes  
* celebs is table name  
* ADD COLUMN clause to add new column  
* twitter\_handle is column name and TEXT is data type

Rows that existed before the new column was added have **NULL (**∅**)** values for twitter\_handle

**Update**   
Edits a row in a table, cannot delete or add  
   
**Example:** UPDATE celebs SET twitter\_handle \= ‘@taylorswift13’ WHERE id \= 4;

* UPDATE is clause to edit row  
* celebs is table name  
* SET indicates row to edit  
  * twitter\_handle specifies name of column to be updated  
  * @taylorswift13 is new value to be inserted  
* WHERE indicates which row(s) to update

**Delete**  
Deletes one or more rows from a table

**Example:** DELETE FROM celebs WHERE twitter\_handle IS NULL;

* DELETE FROM is clause  
* celebs is table name  
* WHERE is clause to select rows to delete  
* IS NULL is a condition, returning true when value is null

**Constraints**  
Specifies how a column can be used. Can be used to tell the database to reject inserted data that doesn’t adhere to constraints.

**Example:** CREATE TABLE celebs (  
		     id INTEGER PRIMARY KEY,   
  		     name TEXT UNIQUE,  
		     date\_of\_birth TEXT NOT NULL,  
 		     date\_of\_death TEXT DEFAULT 'Not Applicable'  
		);

* **PRIMARY KEY** makes row uniquely identifiable. Attempts to insert a row that has an identical value to the value of a primary key row will result in a constraint violation.  
* **UNIQUE** columns have a different value for every row. Similar to primary key but a table can have unlimited UNIQUE columns.  
* **NOT NULL** means column must have a specified value, violations will result in a constrain violation and new row will not be inserted  
* **DEFAULT** is an additional argument, if an inserted row does not specify a value for that column then it assumes this value