**POP vs Class-Based**  
**Pros and Cons**

**Classes**

* God-object, tight coupling  
* Subclassing can lead to type explosion  
* Inheritance not supported by value types

**POP**

* No side effects  
* Flexible design  
* Works with classes and value types  
* Useful features

**What is protocol-oriented programming?**

**What is a Protocol?**  
A protocol describes, to conforming types, the method and property requirements they need to implement. Default behavior can be implemented so conforming types don’t need to write in the code every time, but protocols can’t be instantiated. Protocols are blueprints rather than fully functional types.

**Protocol Orientation**  
Instead of modeling based on main entities and the relationships between them, you rely on protocols and protocol implementations. The system is modeled with protocols

**Why Protocols?**

* Protocols serve as better abstractions than classes  
* A system modeled off classes implies inheritance  
  * Inheritance is great and has been around for a long time until you hit its restrictions  
    * Multiple inheritance is prohibited in swift, thus if a subclass needs needs functionality from a different superclass, it doesn’t work. Therefore functionality is added to the base class, bloating it.  
    * Inheritance doesn’t work for value types. Severe limitation since value types have become first-class citizens in swift.   
* Protocols solves the limitations of classes above  
  * Any type can inherit multiple protocols  
  * Value types and classes can conform