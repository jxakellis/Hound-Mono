**Why Use Generics?**

* Remove repetitive code  
* Simplifies code

**Using Generics**

**Write generic function**  
func functionName\<T\>(var1: T, var2: T) \-\> Bool{  
	return var1 \== var2  
	//error with this code, what if var1 and var2 aren’t able to be \==?, see below  
}  
\*\*T can be any placeholder name, e.g. A,a,apple,APPLE 

**Constrain placeholder type**  
func functionName\<T: Equatable\>(var1: T, var2: T) \-\> Bool{  
	return var1 \== var2  
	//now var1 and var2 must be equatable (i.e. able to be evaluated with \==) so func will work  
}

**Generic Types**

**Using generic types**  
struct StructName\<T\>{  
	var variableExample: T

	init(\_ value: T){  
		variableExample \= value  
	}	  
}

let structObject \= StructName\<Double\>(Double.pi)  
\*\*Most cases can skip placeholder type, compiler can infer

let structObjectTwo \= StructName(Double.pi)

**Constrain placeholder type**  
struct StructName\<T: Equatable\>{  
}

**Associated Type**

**Using associated types**

protocol Taggable{  
	associatedtype Content

	var tag: String { get }

	var data: Content { get }

	init(tag: String, data: Content)  
}

struct TaggedDouble: Taggable {  
	var tag: String  
	var data: Double  
}

struct GenericTagged\<T\>: Taggable {  
	var tag: String  
	var data: T  
}

let taggedInteger \= GenericTagged\<Integer\>(tag: “one”, data: 1\)

**Constrain placeholder types**  
protocol Example {  
	associatedtype AssocType: Equatable  
	var tag: String { get }  
	var data: AssocType { get }  
	init(tag: String, data: AssocType)  
}

struct GenericTagged\<T: Equatable\>: Example {  
	var tag: String  
	var data: T  
}  
