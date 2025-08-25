import { type FamiliesRow } from './FamiliesRow.js';
import { type PreviousFamilyMembersRow } from './PreviousFamilyMembersRow.js';
import { type TransactionsRow } from './TransactionsRow.js';
import { type UserConfigurationRow } from './UserConfigurationRow.js';
import { type PrivateUsersRow, type PublicUsersRow } from './UsersRow.js';

type PrivateUsersWithConfigRow = PrivateUsersRow & UserConfigurationRow

type FamilyInformation = FamiliesRow & {
    familyMembers: PublicUsersRow[]
    previousFamilyMembers: PreviousFamilyMembersRow[]
    familyActiveSubscription: TransactionsRow
}

export {
  type PrivateUsersWithConfigRow,
  type FamilyInformation,
};
