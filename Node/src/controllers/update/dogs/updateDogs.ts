import type { NotYetUpdatedDogsRow } from '../../../main/types/rows/DogsRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatKnownString, formatDate, formatUnknownString } from '../../../main/format/formatObject.js';
import { LENGTH } from '../../../main/config/constants.js';

async function updateDogsLastModified(
  databaseConnection: Queryable,
  userId: string,
  dogUUIDs: string[],
): Promise<void> {
  const uniqueUUIDs = new Set<string>();
  dogUUIDs.forEach((dogUUID) => {
    if (dogUUID !== undefined && dogUUID !== null && userId !== undefined && userId !== null && !uniqueUUIDs.has(dogUUID)) {
      uniqueUUIDs.add(dogUUID);
    }
  });

  const promises: Promise<unknown>[] = [];
  uniqueUUIDs.forEach((dogUUID) => {
    promises.push(
      databaseQuery(
        databaseConnection,
        `UPDATE dogs
        SET dogLastModified = UTC_TIMESTAMP(3), dogLastModifiedBy = ?
        WHERE dogUUID = ?`,
        [userId, dogUUID],
      ),
    );
  });

  await Promise.all(promises);
}

async function updateSingleDog(databaseConnection: Queryable, userId: string, dog: NotYetUpdatedDogsRow): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogs
    SET dogName = ?,
      dogDateOfBirth = ?,
      dogSex = ?,
      dogMicrochipNumber = ?,
      dogLicenseNumber = ?,
      dogRabiesVaccineNumber = ?,
      dogIsSpayedOrNeutered = ?,
      dogBreed = ?,
      dogNotes = ?,
      dogLastModified = UTC_TIMESTAMP(3), dogLastModifiedBy = ?
    WHERE dogUUID = ?`,
    [
      formatKnownString(dog.dogName, LENGTH.DOG.NAME),
      formatDate(dog.dogDateOfBirth),
      formatUnknownString(dog.dogSex, LENGTH.DOG.SEX),
      formatUnknownString(dog.dogMicrochipNumber, LENGTH.DOG.MICROCHIP_NUMBER),
      formatUnknownString(dog.dogLicenseNumber, LENGTH.DOG.LICENSE_NUMBER),
      formatUnknownString(dog.dogRabiesVaccineNumber, LENGTH.DOG.RABIES_VACCINE_NUMBER),
      dog.dogIsSpayedOrNeutered,
      formatUnknownString(dog.dogBreed, LENGTH.DOG.BREED),
      formatUnknownString(dog.dogNotes, LENGTH.DOG.NOTES),
      userId,
      dog.dogUUID,
    ],
  );
}

export { updateSingleDog, updateDogsLastModified };
