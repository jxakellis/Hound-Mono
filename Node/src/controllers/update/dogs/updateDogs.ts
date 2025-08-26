import type { NotYetUpdatedDogsRow } from '../../../main/types/rows/DogsRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatKnownString } from '../../../main/format/formatObject.js';
import { LENGTH } from '../../../main/config/constants.js';

async function updateSingleDog(databaseConnection: Queryable, dog: NotYetUpdatedDogsRow): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogs
    SET dogName = ?, dogLastModified = UTC_TIMESTAMP(3), dogLastModifiedBy = ?
    WHERE dogUUID = ?`,
    [
      formatKnownString(dog.dogName, LENGTH.DOG.NAME),
      dog.dogLastModifiedBy,
      dog.dogUUID,
    ],
  );
}

export { updateSingleDog };
