**Overview**

Indexes are **special lookup tables** that the database search engine can use to speed up data retrieval. 

Simply put, **an index is a pointer to data in a table.**

**Creating**

Basic Syntax

* CREATE INDEX index\_name ON table\_name;

Single-Column Indexes

* Created based on only one table column  
* CREATE INDEX index\_name ON table\_name (column\_name);

Unique Indexes

* Not only for performance but data integrity (no duplicate values)  
* CREATE UNIQUE INDEX index\_name ON table\_name (column\_name);

Composite Indexes

* Created based on two or more columns  
* CREATE INDEX index\_name ON table\_name (column1, column2);

Implicit Indexes

* Automatically created by database server when an object is created  
* Automatically created for primary key constraints and unique constraints

**Dropping**

Basic Syntax

* Take care when dropping index because performance may slow down or improve  
* DROP INDEX index\_name

**Usage Guidelines**  
Intended to enhance database performance but…

Avoid indexes when:

* Small table  
* Frequent, large batch update or insert operations on table  
* Large amount of NULL values in table  
* Columns frequently manipulated in table