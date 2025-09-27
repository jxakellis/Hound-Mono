import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LENGTH } from '../../../main/config/constants.js';
import { formatKnownString } from '../../../main/format/formatObject.js';

type UpdateUserProfileOptions = {
  userFirstName?: string
  userLastName?: string
};

type UpdateUserProfileResult = {
  userFirstName?: string
  userLastName?: string
};

async function updateUserProfileForUserId(
  databaseConnection: Queryable,
  userId: string,
  options: UpdateUserProfileOptions,
): Promise<UpdateUserProfileResult> {
  const updates: Array<Promise<unknown>> = [];
  const result: UpdateUserProfileResult = {};

  if (options.userFirstName !== undefined) {
    const sanitizedFirstName = formatKnownString(options.userFirstName, LENGTH.USER.FIRST_NAME);
    updates.push(databaseQuery(
      databaseConnection,
      `UPDATE users
      SET userFirstName = ?
      WHERE userId = ?`,
      [sanitizedFirstName, userId],
    ));
    result.userFirstName = sanitizedFirstName;
  }

  if (options.userLastName !== undefined) {
    const sanitizedLastName = formatKnownString(options.userLastName, LENGTH.USER.LAST_NAME);
    updates.push(databaseQuery(
      databaseConnection,
      `UPDATE users
      SET userLastName = ?
      WHERE userId = ?`,
      [sanitizedLastName, userId],
    ));
    result.userLastName = sanitizedLastName;
  }

  if (updates.length === 0) {
    return result;
  }

  await Promise.all(updates);
  return result;
}

export { updateUserProfileForUserId };
