import type { DogContactsRow } from './DogContactsRow.js';
import { type DogLogsRow } from './DogLogsRow.js';
import { type DogRemindersRow } from './DogRemindersRow.js';
import type { DogTriggersRow } from './DogTriggersRow.js';

const dogsColumns = `
d.dogId,
d.dogUUID,
d.familyId,
d.dogName,
DATE_FORMAT(d.dogBirthday, '%Y-%m-%d') AS dogBirthday,
d.dogSex,
d.dogMicrochip,
d.dogLicenseNumber,
d.dogRabiesVaccineNumber,
d.dogIsSpayedOrNeutered,
d.dogBreed,
d.dogNotes,
d.dogCreated,
d.dogCreatedBy,
d.dogLastModified,
d.dogLastModifiedBy,
d.dogIsDeleted
`;

type DogsRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    dogId: number
    dogUUID: string
    familyId: string
    dogName: string
    dogBirthday: string | null | undefined
    dogSex: string | null | undefined
    dogMicrochip: string | null | undefined
    dogLicenseNumber: string | null | undefined
    dogRabiesVaccineNumber: string | null | undefined
    dogIsSpayedOrNeutered: number
    dogBreed: string | null | undefined
    dogNotes: string | null | undefined
    dogCreated: Date
    dogCreatedBy: string
    dogLastModified: Date | null | undefined
    dogLastModifiedBy: string | null | undefined
    dogIsDeleted: number
};

type DogsRowWithSubObjects = DogsRow & {
  // added w/ separate queries
  dogLogs: DogLogsRow[]
  dogReminders: DogRemindersRow[]
  dogTriggers: DogTriggersRow[]
  dogContacts: DogContactsRow[]
}

type NotYetCreatedDogsRow = Omit<DogsRow, 'dogId' | 'dogIsDeleted' | 'dogCreated' | 'dogLastModified' | 'dogLastModifiedBy'>;
type NotYetUpdatedDogsRow = Omit<DogsRow, 'dogIsDeleted' | 'dogCreated' | 'dogCreatedBy' | 'dogLastModified'>;

export {
  type DogsRow,
  type DogsRowWithSubObjects,
  type NotYetCreatedDogsRow,
  type NotYetUpdatedDogsRow,
  dogsColumns,
};
