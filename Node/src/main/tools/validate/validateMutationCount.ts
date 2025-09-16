import { LIMIT } from '../../config/constants.js';
import { ERROR_CODES, HoundError } from '../../config/errors.js';

function validateMutationCount(
  count: number,
  sourceFunction: { name: string },
  debugInfo?: string,
): void {
  if (count <= LIMIT.NUMBER_OF_MUTATION_OBJECTS_PER_REQUEST) {
    return;
  }

  const debug = debugInfo ?? `count=${count}`;
  throw new HoundError(
    `Too many objects supplied for a single request. Limit is ${LIMIT.NUMBER_OF_MUTATION_OBJECTS_PER_REQUEST}`,
    sourceFunction,
    ERROR_CODES.VALUE.INVALID,
    undefined,
    debug,
  );
}

export { validateMutationCount };
