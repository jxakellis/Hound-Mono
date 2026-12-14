\\(“text”) inserts string into string, e.g. print(“hello \\(“world”)) prints hello world

**Variables**

var ex \= “data”  
print(“Example”) \- print & new line  
let ex2 \= “data” \- constant, can’t be changed, like using final in java  
var ex3:String? \- ex3 can be nil or a string, have to check  
var ex4:String\! \- ex4 can be nil or string but promises that it is not a nil so can be used as such but if it is nil then crashes.  
var ex5:String \- ex5 not fully initialized, can be string or nil, this only works if its value is set in the initializer.

**Computed Property**  
var name:String { — Value depends on data returned by code inside  
	if someVariable \!= nil{  
		return someVariable — name equal to someVariable  
	}  
	else {  
		return “No data”  
	}  
}

**Lazy Var**  
a variable that is only created when is is first requested

lazy var blahBlah 

**Data Types**

var ex \= “data” \- automatically chooses data type  
var ex2:String \= “data” \- forces data type to be String, throws error if not  
String(nonString) \- converts nonString to String (if possible)

**Logic**

**If Statement**  
if condition{  
}  
else if condition2 {  
}  
else{  
}

**Switch Statement**  
switch value to consider{  
	case value1:  
		some code  
	case value2, value 3:  \- comma acts as \|\|  
		some code  
	default:  
		some code  
}

**Loops**

**return** ends the entire function  
**break** ends the entire loop  
**continue** proceeds to the next iteration of the loop

for **index** in **lower…upper** { \- inclusive, 1…3 does 1,2,3  
}  
while condition { \- checks while first before loop  
}  
repeat { \- executes loop then checks while

} while condition 

**Functions**

func name(){  
}

func name() \-\> DataType{  
	return data  
}

func name(arg1 variable1:DataType, arg2 var2:DataType){  
}

\*\*If argumentLabel is left blank, then pulls argument label from the variableName, if “\_” is used then no label and only data separated by commas

e.g. func addTwoNumbers(arg1 num1:Int, arg2 num2:Int) \-\> Int{  
	return num1+num2  
}  
print(addTwoNumbers(arg1: 5, arg2: 6))   — prints 11

**Classes**

class name{  
}

**Inheritance**	  
class name : superClass{  
	override func functionFromParent(){  
		new functionFromParent code  
	}  
}

super.exampleFunction — If a function is overriden in a subclass, it can still be called in the form present in the super class using super. then the function name

**Initialization**  
class Person{  
	var name \= “”  
	var age \= 0  
	  
	init(name:String, a:Int){  
		self.name \= name  
		age \= a  
	}  
}  
var joe \= Person(name: “Joe”, a: 33\)

\*\*If argumentLabel is left blank, then pulls argument label from the variableName, if “\_” is used then no label and only data separated by commas

\*\*\*If the variableName to init is the same as the var inside the class, use self.variableName to set the var to the class

\*\*\*\*Can have multiple init in one class

**Designated Initializer vs Convenience initializer**  
class name {  
	var variable:String?  
	var variable2:Int?  
	  
	init(){ — If no initializer is used when constructing object, then this is used automatically  
		variable \= “data”  
		variable2 \= 10  
	}  
	convenience init(customVariable:String){ —- If an initializer is specified when constructing the object then the convenience init is called instead of plain init  
		self.init()  
		variable \= customVariable  
	}  
}  

**Optionals**

var example:String?  — Can stand on its own, initializes example but its value is currently nil, can be set to a String

if let variable \= class.variable{ — If class.variable is not equal to nil, then variable is set to its value & proceeds inside if statement  
}

print(class.variable\!) — Force unwraps class.variable, if that variable is empty / nil then throws an error, but it skips using that chunk of code above

if class.variable \!= nil{ — checks to see if class.variable is nil  
}

**Arrays**

var  arr \= \[“data”, “data2”\]()  
var arr2 \= \[String\]() —empty array that can store only Strings

arr \+= \[“data3”, “data4”\]  
arr\[0\] \= “data1”  
arr.count  
arr.remove(at: INDEX)

 \*If you do arr. Xcode shows all the possible function calls, if you type some amount it also shows what function calls you can do with that, e.g. arr.re \-\> arr.remove(at: ), arr.removeAll(), etc.

for item in arr{ — loops through entire array ‘arr’, at each index sets item equal to the data contained in that index of arr  
}

**Dictionaries** 

**\*\*Basically JSON / java mapping { }**

var ex \= Dictionary\<KEYDATATYPE, VALUEDATATYPE\>()  
var ex2 \= \[KEYDATATYPE:VALUEDATATYPE\]()

\*\*ex & ex2 are the same

ex\[“ORD”\] \= “O’Hare International Airport”

\*\*\*To change the value of the key repeat code above, or set to nil to remove

for (theKey, theValue) in ex{ — For each couple (key value pair) in ex sets theKey equal to the key and theValue equal to the value, basically loops through ex  
}