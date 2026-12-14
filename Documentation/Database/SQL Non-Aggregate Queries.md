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

**COMPLETE SELECT QUERY**  
SELECT DISTINCT column, AGG\_FUNC(*column\_or\_expression*), …  
FROM mytable  
    JOIN another\_table  
      ON mytable.column \= another\_table.column  
    WHERE *constraint\_expression*  
    GROUP BY column  
    HAVING *constraint\_expression*  
    ORDER BY *column* ASC/DESC  
    LIMIT *count* OFFSET *COUNT*;

**ALIASES**

* Returns result set with the column name being renamed to aliasName, not affecting the table/database.  
* SELECT column AS ‘alias’ FROM table;   
* SELECT columnA AS ‘aliasA’, columnB AS ‘aliasB’ FROM table;

**DISTINCT**

* Filters out duplicate values, only returns unique values  
* (NON DISTINCT) // SELECT tools FROM inventory;  
  * Hammer  
  * Nails  
  * Nails  
  * Nails  
* (DISTINCT) // SELECT DISTINCT tools FROM inventory;  
  * Hammer  
  * Nails

**WHERE**

* Filter result set to only obtain values that match parameter  
* SELECT \* FROM movies WHERE imdb\_rating \> 8;  
* SELECT columnA, columnB FROM table WHERE columnA \> columnB;  
  * Returns all rows where the value in x column is bigger than the value in the y column  
* SELECT columnA, columnB FROM table WHERE condition1 (and/or) condition2;

**LIKE**

* Compares similar values  
* SELECT \* FROM table WHERE column LIKE ’Se\_en’;  
  * \_ is wild card, so Seven, Se7en, Se\>en, Sefen, etc. will be matched  
* SELECT \* FROM table WHERE column LIKE ‘A%’;  
  * % is wildcard that matches zero or more missing letters in the pattern  
  * ‘A%’ would match A, Apple, Alephant, Ad.   
  * ‘%A’ would match magmA, agmA, A, dhfhashA  
  * ‘%A%’ would match keyboard, wall, apple, magma  
* Add \\ to actually search for \_ or %

**NULL**

* Can’t use \= or \!= to compare for null  
* IS NULL  
* IS NOT NULL  
* SELECT \* FROM table WHERE column IS NOT NULL;

**BETWEEN**

* Used in a WHERE clause to filter result set within a certain range  
* SELECT \* FROM movies WHERE year BETWEEN 1990 AND 1999;  
* SELECT \* FROM movies WHERE year BETWEEN ‘A’ AND ‘J’;  
  * Includes movies with names that begin with A up to J, a movie called J would be included but now Jaws.

**AND**

* Combines multiple conditions, all true  
* SELECT \* FROM movies WHERE year BETWEEN 1990 AND 1999 AND genre \= ‘romance’;

**OR**

* Combines multiple conditions, any true  
* SELECT \* FROM movies WHERE year \> 2014 OR genre \= ‘action’;

**ORDER BY**

* Sorts results  
* SELECT \* FROM movies ORDER BY name;  
* SELECT \* FROM movies WHERE imdb\_rating \> 8 ORDER BY year DESC;  
  * DESC descending  
  * ASC ascending  
* Column ORDER BY’d doesn’t even have to be one we are displaying

**LIMIT**

* Limits amount of results  
* SELECT \* FROM movies LIMIT 10;  
  * Returns first 10 results

**CASE**

* Create different outputs (if-then logic)

SELECT name,  
 CASE  
  WHEN imdb\_rating \> 8 THEN 'Fantastic'  
  WHEN imdb\_rating \> 6 THEN 'Poorly Received'  
  ELSE 'Avoid at All Costs'  
 END  
FROM movies;

* Change ‘END’ to ‘END AS ‘Review’ to rename column