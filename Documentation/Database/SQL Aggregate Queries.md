Calculations performed on multiple rows of a table are called aggregates.

**Count:** 

* Takes name of a column and counts the number of non-empty values. Does not count NULL values unless ‘\*’ wildcard is used  
* SELECT COUNT(\*) FROM table\_name;  
  * returns total number of columns  
* SELECT COUNT(DISTINCT column) FROM table\_name;  
  * returns number of unique values from the column

**Sum:**

* Adds all the values of a certain column  
* SELECT SUM(column) FROM table\_name;

**Max / Min:**

* Shows highest and lowest values in a column  
* SELECT MAX/MIN(column) FROM table\_name;

**Average:**

* Averages the values on a column  
* SELECT AVG(column) FROM fake\_apps;

**Round:** 

* Rounds values, takes two parameters  
* SELECT ROUND (column, INTEGER) FROM table\_name;  
  * INTEGER is the number of decimal places to round the output to, 0 means 13&10 \-\> 12.0, 1 means 13&10 \-\> 11.5, 2 means 13&10 \-\> 11.50  
* SELECT name, ROUND(price, 1\) AS ‘Price’ FROM fake\_apps;

**Group By:**

* Creates a list of unique combinations from a set of rows, “summarizes the rows”.  Replaces the need of using a lot of WHERE statements. Byproduct of this operation is grouping tends to be sorted (not guaranteed).  
* SELECT price, COUNT(\*) FROM fake\_apps GROUP BY price;  
  * Returns two columns, unique prices and the count of apps at each unique price. Ordered in ascending(lowest price to highest).  
* SELECT category, COUNT(downloads) FROM fake\_apps GROUP BY category;  
  * Returns every distinct category and then the sum of all downloads for the given category.

**Group By (Calculation):**

* Sometimes want to group by a calculation done on a column, SQL lets us use column reference(s) to make this easier.  
  * 1 is the first column selected  
  * 2 is the second column selected  
  * etc  
* Take these two statements, both are equivalent  
  * SELECT ROUND(imdb\_rating), COUNT(name) FROM movies GROUP BY ROUND(imdb\_rating) ORDER BY ROUND(imdb\_rating);  
  * SELECT ROUND(imdb\_rating), COUNT(name) FROM movies GROUP BY 1 ORDER BY 1;  
* SELECT category, price, avg(downloads) FROM fake\_apps GROUP BY 1, 2;  
  * This statement returns all distinct categories with all their distinct prices then the average downloads of each.   
  * Example query results: Books, 0.0, 11926.5; Books, 0.99, 27709.5; Books, 1.99, 21770.3; Business, 14.99, 214.3, etc.

**Having:**

* Similar to Group By except Having allows you to filter which groups to include and which to exclude  
* Comes after Group By but before Order By and Limit  
* SELECT year, genre, COUNT(name) FROM movies GROUP BY 1, 2 HAVING COUNT(name) \> 10;