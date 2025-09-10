import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LIMIT, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { type NotYetCreatedDogsRow } from '../../../main/types/rows/DogsRow.js';
import { getAllDogsForFamilyId } from '../../get/dogs/getDogs.js';
import { formatKnownString, formatDate } from '../../../main/format/formatObject.js';

async function createDogForFamilyId(databaseConnection: Queryable, dog: NotYetCreatedDogsRow): Promise<void> {
  const notDeletedDogs = await getAllDogsForFamilyId(databaseConnection, dog.familyId, false, false, undefined);

  if (notDeletedDogs.length >= LIMIT.NUMBER_OF_DOGS_PER_FAMILY) {
    throw new HoundError(`Dog limit of ${LIMIT.NUMBER_OF_DOGS_PER_FAMILY} exceeded`, createDogForFamilyId, ERROR_CODES.FAMILY.LIMIT.DOG_TOO_LOW);
  }

  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    `INSERT INTO dogs
      (
        familyId,
        dogUUID,
        dogName,
        dogDateOfBirth,
        dogSex,
        dogMicrochipNumber,
        dogLicenseNumber,
        dogRabiesVaccineNumber,
        dogIsSpayedOrNeutered,
        dogBreed,
        dogNotes,
        dogCreated,
        dogCreatedBy
        )
        VALUES (
          ?,
          ?,
          ?,
          ?,
          ?,
          ?,
          ?,
          ?,
          ?,
          ?,
          ?,
          UTC_TIMESTAMP(3),
          ?
          )`,
    [
      dog.familyId,
      formatKnownString(dog.dogUUID, LENGTH.DOG.UUID),
      formatKnownString(dog.dogName, LENGTH.DOG.NAME),
      formatDate(dog.dogDateOfBirth),
      formatKnownString(dog.dogSex, LENGTH.DOG.SEX),
      formatKnownString(dog.dogMicrochipNumber, LENGTH.DOG.MICROCHIP_NUMBER),
      formatKnownString(dog.dogLicenseNumber, LENGTH.DOG.LICENSE_NUMBER),
      formatKnownString(dog.dogRabiesVaccineNumber, LENGTH.DOG.RABIES_VACCINE_NUMBER),
      dog.dogIsSpayedOrNeutered,
      formatKnownString(dog.dogBreed, LENGTH.DOG.BREED),
      formatKnownString(dog.dogNotes, LENGTH.DOG.NOTES),
      dog.dogCreatedBy,
    ],
  );
}

export { createDogForFamilyId };
