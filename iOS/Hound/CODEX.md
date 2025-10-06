# 🤖 CODEX PROMPTS

## GENERAL
ANY CODE YOUR WRITE MUST FOLLOW STANDARD HOUND CODE CONVENTIONS. THIS MEANS YOU MUST WRITE CODE IN HOUNDS STYLE, TONE, AND FORMATTING. IF YOU ADD COMMENTS, THEY SHOULD BE EITHER TO EXPLAIN NICHE/CONFUSING CONCEPTS TO ADD GENUINE VALUE (NO SURFACE LEVEL COMMENTS THAT ARENT HELPFUL TO A DEVELOPER) OR FOLLOW STANDARD HOUND STYLE CONVETION (E.G. IN SWIFT CODE THERE ARE STANDARD MARKs TO USE). REMEMBER, LOOK AT OTHER HOUND FILES IN ORDER TO FOLLOW STANDARD CONVENTIONS.

## SQL BASED
If you have to make changes to SQL, do this by adding new lines to the bottom of the expisting Development Modifications.sql script. Do NOT edit any of the other sql files. Do NOT edit any of the existing sql lines in Development Modifications.sql. If you have to make changes, that is done by adding new lines to the bottom of the file.

## HAVE CODEX WRITE CODEX PROMPTS

Task:

I want you to brainstorm the following feature:

xxx

The idea is that i have a very narrow idea for this feature. It will be more expansive. The idea is that you should research through all of Hound's frontend and backend to understand what is currently implemented and available.

Next, your deliverable item is a prompt I can use for codex:
- The prompt should descibe WHAT the feature is and WHAT it'll do and it'll work
- It should NOT describe the specific HOW to implement functionality (e.g. don't mention adding code to specific files or classes)
- Instead, it should be a bullet point style list. It should first outline the goal of the feature, then each bullet point should specific additonal behavior, funcionality, how it should how, what cases to consider. Codex can figure out how to implement it.
- It simply needs guidelines on what it is even trying to implement.
- Do NOT reference any specific files or pieces of code. It should ONLY be a text response, outline goals, what the feature its, what it'll do, what requirements it had

Research through all of Hound to generate this

## EVALUATE CURRENT TESTS FOR XXX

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

## STANDARDIZE FORMAT FOR FILE

Your Task:
- Fix the following file(s): XXX
- In Hound, we have standard ways to format the order of files. There is a set order that different groups of things come in. (For example, we typically have MARK Elements come before MARK main)
- Further, we have a standard amount of comments in Hound. It is not a lot, but we add some to clarify things that are not immediately apparent or intuitive
- Research this standard format and understand it. FInd all files associated with the target files above. Fix them so they do not violate the standard format.
