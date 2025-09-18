
# CODEX

## EVALUATE EXISTING MANAGER AND TESTS

Your task:
- Review, fix, and improve the following class: xxx
- You need to ensure that all the existing test cases written correctly
- You need to ensure that all the existing test cases tests for valid things
- You need to ensure that all the test cases test and catch the edge cases
- You need to add test cases to check more scenarios if important ones are missing
- You need to verify the underlying class / enum / data strucutre / etc. that the test are actually testing. For reference, in order to add these tests files, i had to rework the underlying files to make them more testable. this could have broken stuff. review all of the underlying code to make sure it is good and well. If it isn't or there are logical shortfalls, fix them
- find any BUGs (normally labeled with a specific // BUG comment) and fix them

HERE IS THE ORIGINAL PROMPT. USE THIS AS CONTEXT FOR WHAT YOUR GOAL IS TO ACHIEVE
- Hound's frontend swift code lacks tests for a lot of intrastructure and the infrastructure itself isn't very testable'
- Write isolated tests and decoupled tests
- This means that the given component needs to be able to be tested on its own in an isolated way (for example, in offline mode amanger, we hook into the api calls, networking, etc... to make it NOOP so we can purely test offline mode manager itself and nothing else)
- This means you need to not only write isolated tests, but also possible change existing code and split it up into different parts so that the underlying class or code can actually be tested (plenty of code is tightly coupled and unable to be tested at all)

ANY CODE YOUR WRITE MUST FOLLOW STANDARD HOUND CODE CONVENTIONS. THIS MEANS YOU MUST WRITE CODE IN HOUNDS STYLE, TONE, AND FORMATTING. IF YOU ADD COMMENTS, THEY SHOULD BE EITHER TO EXPLAIN NICHE/CONFUSING CONCEPTS TO ADD GENUINE VALUE (NO SURFACE LEVEL COMMENTS THAT ARENT HELPFUL TO A DEVELOPER) OR FOLLOW STANDARD HOUND STYLE CONVETION (E.G. IN SWIFT CODE THERE ARE STANDARD MARKs TO USE). DONT USE MAGIC NUMBERS, USE CONSTANTS. REMEMBER, LOOK AT OTHER HOUND FILES IN ORDER TO FOLLOW STANDARD CONVENTIONS.

## EVALUATE CURRENT TESTS

Your task:
- Review, evaluate, and potentially fix the tests for xxx
- You first need to understand this class. What is its ultimate objective and what its trying to accomplish (not simply what the code says). What is its purpose
- After that, you ned to validate all of the existing test cases. Do they check for logical things? Explore and verify the underlying source that the our tests are testing. 
- You need to ensure the tests expecting the right outcome (e.g. expecting nil/not nil, a true/false value, the correct number value). If there is an assert statement, ensure what we are checking for actually makes sense and the assert isnt checking for something that is illogical
- Are the values they checking for make logical sense?
- You need to ensure that all the test cases written correctly
- You need to ensure that all the test cases tests for valid things
- You need to ensure that all the test cases test and catch the edge cases
- You need to ensure that all the expected values for tests cases are static where required. Dynamic computation of results can also be faulty and is not best test practice
- You need to add test cases to check more scenarios if important ones are missing


ANY CODE YOUR WRITE MUST FOLLOW STANDARD HOUND CODE CONVENTIONS. THIS MEANS YOU MUST WRITE CODE IN HOUNDS STYLE, TONE, AND FORMATTING. IF YOU ADD COMMENTS, THEY SHOULD BE EITHER TO EXPLAIN NICHE/CONFUSING CONCEPTS TO ADD GENUINE VALUE (NO SURFACE LEVEL COMMENTS THAT ARENT HELPFUL TO A DEVELOPER) OR FOLLOW STANDARD HOUND STYLE CONVETION (E.G. IN SWIFT CODE THERE ARE STANDARD MARKs TO USE). DONT USE MAGIC NUMBERS, USE CONSTANTS. REMEMBER, LOOK AT OTHER HOUND FILES IN ORDER TO FOLLOW STANDARD CONVENTIONS.

## WRITE NEW TESTS AND REFORMAT EXISTING MANAGERS

Your task:
- Hound’s frontend Swift code currently lacks automated tests for much of its critical infrastructure. At the moment, many components are only validated through manual testing, which is insufficient. We need deterministic, automated test coverage.
- Identify areas of the codebase that implement critical functionality, especially those prone to edge cases or logical errors
- Write isolated, decoupled tests for these components. Each test should validate a single class/manager/extension/component in isolation. For example, in OfflineModeManager, network calls are mocked as NOOP so the manager can be tested independently of external systems.
- Refactor existing code when necessary to enable proper testability. Some code may be tightly coupled and will need to be split into smaller, testable units.
- Focus in-depth on one component at a time rather than spreading effort thinly across the codebase. The goal is to ensure correctness and resilience for each chosen area before moving on.

DO ALL OF THESE TASKS. ANY CODE YOUR WRITE MUST FOLLOW STANDARD HOUND CODE CONVENTIONS. THIS MEANS YOU MUST WRITE CODE IN HOUNDS STYLE, TONE, AND FORMATTING. IF YOU ADD COMMENTS, THEY SHOULD BE EITHER TO EXPLAIN NICHE/CONFUSING CONCEPTS TO ADD GENUINE VALUE (NO SURFACE LEVEL COMMENTS THAT ARENT HELPFUL TO A DEVELOPER) OR FOLLOW STANDARD HOUND STYLE CONVETION (E.G. IN SWIFT CODE THERE ARE STANDARD MARKs TO USE). DONT USE MAGIC NUMBERS, USE CONSTANTS. REMEMBER, LOOK AT OTHER HOUND FILES IN ORDER TO FOLLOW STANDARD CONVENTIONS.
