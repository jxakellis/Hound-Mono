**Overview**

A view is a SQL statement / query that is stored in the database with a name

Views allow you to:

* Structure data in a way that users or classes of users find natural or intuitive.  
* Restrict access to the data in such a way that a user can see and (sometimes) modify exactly what they need and no more.  
* Summarize data from various tables which can be used to generate reports.

**Creating**

Views can be created from a single table, multiple tables, or another view (just like regular queries)

Basic Syntax

* CREATE VIEW view\_name AS \*SQL QUERY\*  
* CREATE VIEW view\_name AS SELECT column1, column2 FROM table\_name WHERE condition;

WITH CHECK OPTION

* Prevents you from executing an insert or update to a view that does not comply with the views definition (qualifications specified in the WHERE clause)  
* CREATE VIEW view\_name AS SELECT column1, column2 FROM table\_name WHERE column17 IS NOT NULL WITH CHECK OPTION;  
  * Data cannot be updated or inserted into the view if column17 is null

**Updating, Inserting, Deleting**

A view can only be updated, inserted to, or deleted under certain conditions:

* The SELECT clause may not contain   
  * the keyword DISTINCT  
  * summary functions  
  * set functions  
  * set operators  
  * ORDER BY clause  
  * GROUP BY clause  
  * HAVING clause  
* The FROM clause may not contain multiple tables.  
* The WHERE clause may not contain subqueries.  
* Calculated columns may not be updated.  
* All NOT NULL columns from the base table must be included in the view in order for the INSERT query to function.

If above is satisfied then can be updated

* Example: UPDATE CUSTOMER\_VIEW SET AGE \= 35 WHERE name \= ‘Ramesh’;  
* Example: DELETE FROM CUSTOMER\_VIEW WHERE age \= 22;  
* This will update the underlying base table CUSTOMERS and reflect in the view itself

DROP VIEW view\_name;