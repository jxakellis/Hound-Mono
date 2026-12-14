Storing everything in one table can make our table big and unmanageable

**Instead of having one table with** 

* order\_id  
* customer\_id  
* customer\_name  
* customer\_address  
* subscription\_id  
* subscription\_description  
* subscription\_monthly\_price  
* subscription\_length  
* purchase\_date

**Make three tables**

* Orders  
  * order\_id  
  * customer\_id  
  * subscription\_id  
  * purchase\_date  
* Subscriptions  
  * subscription\_id  
  * description  
  * price\_per\_month  
  * subscription\_length  
* Customers  
  * customer\_id  
  * customer\_name  
  * address

**Inter Joining:**

* Data matching two tables  
* Only includes rows that match ON condition. Any rows that don’t form a match are dropped entirely from the result table.  
* SELECT \* FROM orders JOIN customers ON order.customer\_id \= customers.customer\_id;  
  * \* selects all columns from combined table  
  * JOIN says combine info from orders with customers  
  * ON says match order table’s customer\_id column with customers table’s customer\_id column  
  * table\_name.column\_name syntax makes sure the right table is specified as column names are often repeated.

Example: Inter joining the tables below

| C1 | C2 |
| :---- | :---- |
| A | B |
| Q | W |
| X | Y |

| C2 | C3 |
| :---- | :---- |
| B | C |
| E | R |
| Y | Z |

Result

| C1 | C2 | C3 |
| :---- | :---- | :---- |
| A | B | C |
| X | Y | X |

**Left Joining:**

* Data machine two tables  
* Keeps all rows from the first table regardless of whether there is a matching row in the second table  
* SELECT \* FROM table1 LEFT JOIN table2 ON table1.c2 \= table2.c2;  
* SELECT \* FROM newspaper LEFT JOIN online ON newspaper.id \= online.id WHERE online.id IS NULL;  
  * Joins the subscribers from the newspaper and online tables based on id  
  * Returns a result set of newspapers subscribers who do not have an online subscriptions (because of ‘WHERE [online.id](http://online.id) is NULL’ meaning that newspaper subscribers has no info for online)

Example: Left joining the tables below

| C1 | C2 |
| :---- | :---- |
| A | B |
| Q | W |
| X | Y |

| C2 | C3 |
| :---- | :---- |
| B | C |
| E | R |
| Y | Z |

Result

| C1 | C2 | C3 |
| :---- | :---- | :---- |
| A | B | C |
| Q | W |  |
| X | Y | X |

**Cross Joining:**

* Joins two tables to make all possible combinations (cartesian product), no ON statement.  
* SELECT \* from table1 CROSS JOIN table2;  
* SELECT month, COUNT(\*) FROM newspaper CROSS JOIN months WHERE start\_month \<= month AND end\_month \>= month GROUP BY month;  
  * months is a table the contains the numbers 1 through 12, assume it is all one year for simplicity's sake  
  * SELECT returns the given month and the number of subscribers for it  
  * WHERE statement makes it so only months where a user is subscribed are returned   
  * GROUP BY iterates through the 12 months so the count for each is returned

**Union:** 

* Stack one dataset on top of the other  
* Tables must have same number of columns  
* Columns must have the same data types in the same order as the first table  
* Duplicate rows (where all columns are EXACT SAME) are excluded, only one copy omitted  
  * Result set: A \+ B \- (A intersect B)  
* SELECT \* FROM table1 UNION SELECT \* FROM table2;

Example: Union the tables below

| name | favorite\_color |
| :---- | :---- |
| John | Green |
| Tim | Blue |

| name | favorite\_color |
| :---- | :---- |
| Bob | Yellow |

Result

| name | favorite\_color |
| :---- | :---- |
| John | Green |
| Tim | Blue |
| Bob | Yellow |

**With:**

* Perform a separate query within another query  
* This query is put inside of () and given a name, allowing it to function as if its a table  
* previous\_results alias used to reference columns from query inside of a with clause  
* WITH **previous\_query** as *(SELECT customer\_id, COUNT(subscription\_id) AS 'subscriptions' FROM orders GROUP BY customer\_id)* SELECT customers.customer\_name, previous\_query.subscriptions FROM customers JOIN previous\_query ON customers.customer\_id \= previous\_query.customer\_id;  
  * previous\_query is defined from the query within the (), which is *italicized*   
  * previous\_query result table links customer\_id to their count of subscriptions  
  * We join the two tables on customer\_id, properly linking them via primary and foreign key  
  * We display the customer name (from customers) and respective subscription count (from previous\_query)