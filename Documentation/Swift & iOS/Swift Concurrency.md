**Concurrency**   
(Moving work off the main thread for a responsive app)

**Best Practice**

don’t perform long-running tasks on the main thread  
move non-UI tasks to a background thread

**Grand Central Dispatch**

provides high-level concurrency constructs  
works with dispatch queues

**Dispatch Queues**

**Types:**

* Concurrent Queue:  
  * Doesn’t wait for a task to finish before starting the next one  
* Serial Queue:  
  * Executes tasks one at a time 

**Different Cases:**

* Concurrent Queue and Async Task:  
  * The control returns immediately to the caller. The concurrent queue may execute other tasks in parallel to the currently submitted one.  
* Concurrent Queue and Sync Task:  
  * The caller waits until the task completes. The concurrent queue may execute other tasks, too.  
* Serial Queue and Async Task:  
  * The control returns immediately to the caller. The currently submitted task is the only one running on the serial queue.  
* Serial Queue and Sync Task:  
  * The caller waits for the task to finish. The currently submitted task is the only one running on the serial queue.

**Custom Concurrent Queues**

Instead of relying on shared global queues (e.g. DispatchQueue.global()), you can use a dedicated, custom concurrent queue. Custom queues are preferred over global queues if we need to serialize them or implement techniques like readers, writer, lock.

**Deadlocks**

Code being executed:  
**override** **func** viewDidLoad() {  
        **super**.viewDidLoad()  
          
        DispatchQueue.main.sync {  
            print("Sync call on the main queue")  
        }  
          
        **code**  
    }

Description:  
First, the sync method submits the block to the main queue for execution. The main queue is serial, that is, it only executes one block at a time. The sync called means that the control is not returned to the caller until the submitted block completes. This is achieved by blocking the current queue which happens to be the main queue. So the execution will wait in the view did load method. The new block is supposed to execute in a future iteration of the run loop. When we submitted the new task, the main queue had been executing a task that involved calling the view did load method. Now the queue is blocked, so it never finishes the task that was running. Thus, it can't start executing the next block. The main thread remains blocked. We can fix the problem easily by submitting the task asynchronously. 