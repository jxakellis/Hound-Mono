-- Add additional dog information fields
ALTER TABLE dogs
  ADD COLUMN dogDateOfBirth DATE DEFAULT NULL,
  ADD COLUMN dogSex VARCHAR(16) DEFAULT NULL,
  ADD COLUMN dogMicrochipNumber VARCHAR(64) DEFAULT NULL,
  ADD COLUMN dogLicenseNumber VARCHAR(64) DEFAULT NULL,
  ADD COLUMN dogRabiesVaccineNumber VARCHAR(64) DEFAULT NULL,
  ADD COLUMN dogIsSpayedOrNeutered TINYINT(1) NOT NULL DEFAULT 0,
  ADD COLUMN dogBreed VARCHAR(32) DEFAULT NULL,
  ADD COLUMN dogNotes VARCHAR(500) DEFAULT NULL;

-- Table to store dog related contacts (vet, insurance, etc.)
CREATE TABLE dogContacts (
  contactId bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  contactUUID char(36) NOT NULL,
  dogUUID char(36) NOT NULL,
  contactType varchar(32) NOT NULL,
  contactName varchar(64) NOT NULL,
  contactPolicyNumber varchar(64) DEFAULT NULL,
  contactAddress1 varchar(128) DEFAULT NULL,
  contactAddress2 varchar(128) DEFAULT NULL,
  contactCity varchar(64) DEFAULT NULL,
  contactState varchar(32) DEFAULT NULL,
  contactZip varchar(16) DEFAULT NULL,
  contactPhone varchar(32) DEFAULT NULL,
  contactEmail varchar(64) DEFAULT NULL,
  contactWebsite varchar(128) DEFAULT NULL,
  contactNotes varchar(500) DEFAULT NULL,
  contactCreated datetime(3) NOT NULL,
  contactCreatedBy char(64) NOT NULL,
  contactLastModified datetime(3) DEFAULT NULL,
  contactLastModifiedBy char(64) DEFAULT NULL,
  contactIsDeleted tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (contactId),
  UNIQUE KEY dc_UN_contactUUID (contactUUID),
  KEY dc_IX_dogUUID (dogUUID),
  CONSTRAINT dc_FK_dogUUID_dogs FOREIGN KEY (dogUUID) REFERENCES dogs (dogUUID) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

DELIMITER //
CREATE TRIGGER BEFORE_UPDATE_dogContacts_VALIDATE
BEFORE UPDATE ON dogContacts
FOR EACH ROW
BEGIN
  IF OLD.contactIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update contact marked as deleted';
  END IF;
END//
DELIMITER ;

-- Table defining available dog contact types and field configuration
CREATE TABLE dogContactType (
  contactTypeId bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  internalValue varchar(32) NOT NULL,
  readableValue varchar(64) NOT NULL,
  policyNumberEnabled tinyint(1) NOT NULL DEFAULT 0,
  addressEnabled tinyint(1) NOT NULL DEFAULT 1,
  phoneEnabled tinyint(1) NOT NULL DEFAULT 1,
  emailEnabled tinyint(1) NOT NULL DEFAULT 1,
  websiteEnabled tinyint(1) NOT NULL DEFAULT 0,
  notesEnabled tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (contactTypeId),
  UNIQUE KEY dct_UN_internalValue (internalValue)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
  
INSERT INTO dogContactType (internalValue, readableValue, policyNumberEnabled)
VALUES ('insurance','Insurance',1),
       ('vet','Vet',0),
       ('groomer','Groomer',0),
       ('sitter','Sitter',0);

-- Add dog walker contact type without address fields
INSERT INTO dogContactType (
  internalValue,
  readableValue,
  policyNumberEnabled,
  addressEnabled
) VALUES ('walker','Walker',0,0);

-- Convert dogContacts.contactType from string to foreign key
ALTER TABLE dogContacts
  ADD COLUMN contactTypeTemp bigint(20) unsigned DEFAULT NULL AFTER dogUUID;

ALTER TABLE dogContacts
  DROP COLUMN contactType,
  CHANGE COLUMN contactTypeTemp contactType bigint(20) unsigned NOT NULL,
  ADD CONSTRAINT dc_FK_contactType_dogContactType FOREIGN KEY (contactType) REFERENCES dogContactType (contactTypeId) ON DELETE RESTRICT ON UPDATE CASCADE;
 
ALTER TABLE dogContacts
  CHANGE COLUMN contactType contactTypeId bigint(20) unsigned NOT NULL,
  DROP FOREIGN KEY dc_FK_contactType_dogContactType,
  ADD CONSTRAINT dc_FK_contactTypeId_dogContactType FOREIGN KEY (contactTypeId) REFERENCES dogContactType (contactTypeId) ON UPDATE CASCADE;
 
 
 -- DB INDEXES AND CONSTRAITS
 
 -- Optimize orphaned transaction lookups from appStoreServerNotifications
CREATE INDEX asns_IX_transInfoAppAccountToken_transInfoTransId
  ON appStoreServerNotifications (transactionInfoAppAccountToken, transactionInfoTransactionId);

-- Enforce valid enumeration values on transactions
ALTER TABLE transactions
  ADD CONSTRAINT t_CHECK_autoRenewStatus CHECK (autoRenewStatus IN (0,1)),
  ADD CONSTRAINT t_CHECK_revocationReason CHECK (revocationReason IS NULL OR revocationReason IN (0,1,2));
 
 -- Enforce boolean fields in app store server notifications
ALTER TABLE appStoreServerNotifications
  ADD CONSTRAINT asns_CHECK_transactionInfoIsUpgraded CHECK (transactionInfoIsUpgraded IN (0,1)),
  ADD CONSTRAINT asns_CHECK_renewalInfoIsInBillingRetryPeriod CHECK (renewalInfoIsInBillingRetryPeriod IN (0,1));

-- Improve retrieval of transactions by originalTransactionId
CREATE INDEX t_IX_originalTransactionId_revocationReason_purchaseDate
  ON transactions (originalTransactionId, revocationReason, purchaseDate);
 
 -- Ensure refresh tokens belong to existing users and optimize revocation lookups
ALTER TABLE refreshTokens
  DROP KEY rt_IX_userId,
  ADD CONSTRAINT rt_FK_userId_users FOREIGN KEY (userId) REFERENCES users (userId) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD KEY rt_IX_userId_revokedAt (userId, revokedAt);
 
 -- Enable website field for professional contact types
UPDATE dogContactType
SET websiteEnabled = 1
WHERE internalValue IN ('insurance', 'vet', 'groomer');
 
-- Add sort order to dog contact types
ALTER TABLE dogContactType
  ADD COLUMN sortOrder smallint(5) unsigned NOT NULL;

UPDATE dogContactType SET sortOrder = 5 WHERE internalValue = 'groomer';
UPDATE dogContactType SET sortOrder = 10 WHERE internalValue = 'insurance';
UPDATE dogContactType SET sortOrder = 15 WHERE internalValue = 'sitter';
UPDATE dogContactType SET sortOrder = 20 WHERE internalValue = 'vet';
UPDATE dogContactType SET sortOrder = 25 WHERE internalValue = 'walker';

ALTER TABLE dogContactType
  ADD UNIQUE KEY dct_UN_sortOrder (sortOrder);
 
 
 -- Reorder dog contact types to: vet, insurance, groomer, sitter, walker
UPDATE dogContactType
SET sortOrder = sortOrder + 100
WHERE internalValue IN ('vet','insurance','groomer','sitter','walker');

UPDATE dogContactType SET sortOrder = 5 WHERE internalValue = 'vet';
UPDATE dogContactType SET sortOrder = 10 WHERE internalValue = 'insurance';
UPDATE dogContactType SET sortOrder = 15 WHERE internalValue = 'groomer';
UPDATE dogContactType SET sortOrder = 20 WHERE internalValue = 'sitter';
UPDATE dogContactType SET sortOrder = 25 WHERE internalValue = 'walker';

-- Add emoji to dog contact types
ALTER TABLE dogContactType
  ADD COLUMN emoji varchar(32) NOT NULL;

UPDATE dogContactType SET emoji = '🛡️' WHERE internalValue = 'insurance';
UPDATE dogContactType SET emoji = '🩺' WHERE internalValue = 'vet';
UPDATE dogContactType SET emoji = '💈' WHERE internalValue = 'groomer';
UPDATE dogContactType SET emoji = '🛋️' WHERE internalValue = 'sitter';
UPDATE dogContactType SET emoji = '🦮' WHERE internalValue = 'walker';

INSERT INTO dogContactType (internalValue, readableValue, sortOrder, emoji) VALUES ('other','Other',30,'📁');

ALTER TABLE dogs
  CHANGE COLUMN dogDateOfBirth dogBirthday DATE DEFAULT NULL,
  CHANGE COLUMN dogMicrochipNumber dogMicrochip VARCHAR(64) DEFAULT NULL;
 
 ALTER TABLE dogs MODIFY COLUMN dogBirthday DATETIME(3) DEFAULT NULL;
ALTER TABLE dogs MODIFY COLUMN dogBirthday DATE DEFAULT NULL;

-- Improve reminder lookup by execution date
CREATE INDEX dr_IX_reminderExecutionDate ON dogReminders (reminderExecutionDate);
CREATE INDEX `dr_IX_dogUUID_reminderIsDeleted` ON dogReminders (`dogUUID`,`reminderIsDeleted`);
 

-- Add Temperature log action type
INSERT INTO logActionType (internalValue, readableValue, emoji, sortOrder, supportsEndDate)
VALUES ('temperature','Temperature','🌡️',72, 0);

-- Add Fahrenheit and Celsius log unit types
INSERT INTO logUnitType (unitSymbol, readableValue, isImperial, isMetric, isUnitMass, isUnitVolume, isUnitLength, sortOrder)
VALUES ('°F','fahrenheit',1,0,0,0,0,17),
       ('°C','celsius',0,1,0,0,0,18);

-- Map Temperature log action to Fahrenheit and Celsius
INSERT INTO mappingLogActionTypeLogUnitType (logActionTypeId, logUnitTypeId)
SELECT lat.logActionTypeId, lut.logUnitTypeId
FROM logActionType lat
JOIN logUnitType lut ON lut.unitSymbol IN ('°F','°C')
WHERE lat.internalValue = 'temperature';

-- Map Custom log action to Fahrenheit and Celsius
INSERT INTO mappingLogActionTypeLogUnitType (logActionTypeId, logUnitTypeId)
SELECT lat.logActionTypeId, lut.logUnitTypeId
FROM logActionType lat
JOIN logUnitType lut ON lut.unitSymbol IN ('°F','°C')
WHERE lat.internalValue = 'custom';

UPDATE logUnitType SET readableValue = '°F' WHERE unitSymbol = '°F';
UPDATE logUnitType SET readableValue = '°C' WHERE unitSymbol = '°C';


ALTER TABLE logUnitType
  ADD COLUMN supportsPlural TINYINT(1) NOT NULL DEFAULT 1 AFTER sortOrder;

UPDATE logUnitType SET supportsPlural = 0 WHERE unitSymbol = '°F';
UPDATE logUnitType SET supportsPlural = 0 WHERE unitSymbol = '°C';


-- Remove all rows
TRUNCATE TABLE `mappingLogActionTypeLogAttributeType`;

-- Re-insert data (ignore mappingId, only action + attribute ids matter)
INSERT INTO `mappingLogActionTypeLogAttributeType` (logActionTypeId, logAttributeTypeId) VALUES
(1,2),
(1,6),
(5,1),
(6,1),
(12,5),
(13,4),
(18,3),
(18,7),
(19,4),
(19,5),
(21,6);

-- Remove all rows and reset AUTO_INCREMENT
TRUNCATE TABLE `mappingLogActionTypeLogUnitType`;

-- Re-insert data (ignore mappingId, only action + unit type ids matter)
INSERT INTO `mappingLogActionTypeLogUnitType` (logActionTypeId, logUnitTypeId) VALUES
(1,2),
(1,3),
(1,4),
(1,5),
(1,10),
(1,16),
(2,6),
(2,9),
(2,10),
(2,11),
(3,15),
(3,16),
(9,12),
(9,13),
(12,1),
(12,6),
(12,7),
(12,8),
(12,14),
(14,2),
(14,3),
(14,4),
(14,5),
(20,1),
(20,2),
(20,3),
(20,4),
(20,5),
(20,6),
(20,7),
(20,8),
(20,9),
(20,10),
(20,11),
(20,12),
(20,13),
(20,14),
(20,15),
(20,16),
(20,17),
(20,18),
(22,17),
(22,18);

-- Add temperature indicator for log unit types
ALTER TABLE logUnitType
  ADD COLUMN isUnitTemperature TINYINT(1) NOT NULL AFTER isUnitLength;

UPDATE logUnitType
SET isUnitTemperature = 1
WHERE unitSymbol IN ('°F', '°C');

UPDATE logUnitType
SET isUnitTemperature = 0
WHERE isUnitTemperature IS NULL;

ALTER TABLE logUnitType
  DROP CONSTRAINT lut_CHECK_isUnitDimension,
  ADD CONSTRAINT lut_CHECK_isUnitDimension CHECK (isUnitMass + isUnitVolume + isUnitLength + isUnitTemperature <= 1);
 
 
 -- Reorder log action type sort order to reflect usage trends while preserving semantic groupings
UPDATE logActionType
SET sortOrder = sortOrder + 200
WHERE logActionTypeId IN (1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22);

UPDATE logActionType SET sortOrder = 5 WHERE logActionTypeId = 4;  -- Pee
UPDATE logActionType SET sortOrder = 10 WHERE logActionTypeId = 5; -- Poo
UPDATE logActionType SET sortOrder = 15 WHERE logActionTypeId = 6; -- Pee & Poo
UPDATE logActionType SET sortOrder = 20 WHERE logActionTypeId = 7; -- Didn't Go Potty
UPDATE logActionType SET sortOrder = 25 WHERE logActionTypeId = 8; -- Accident
UPDATE logActionType SET sortOrder = 30 WHERE logActionTypeId = 1; -- Feed
UPDATE logActionType SET sortOrder = 35 WHERE logActionTypeId = 21; -- Didn't Eat
UPDATE logActionType SET sortOrder = 40 WHERE logActionTypeId = 2; -- Fresh Water
UPDATE logActionType SET sortOrder = 45 WHERE logActionTypeId = 3; -- Treat
UPDATE logActionType SET sortOrder = 55 WHERE logActionTypeId = 9; -- Walk
UPDATE logActionType SET sortOrder = 60 WHERE logActionTypeId = 12; -- Medicine
UPDATE logActionType SET sortOrder = 62 WHERE logActionTypeId = 13; -- Vaccine
UPDATE logActionType SET sortOrder = 64 WHERE logActionTypeId = 19; -- Doctor Visit
UPDATE logActionType SET sortOrder = 66 WHERE logActionTypeId = 17; -- Crate
UPDATE logActionType SET sortOrder = 70 WHERE logActionTypeId = 16; -- Sleep
UPDATE logActionType SET sortOrder = 75 WHERE logActionTypeId = 15; -- Wake Up
UPDATE logActionType SET sortOrder = 80 WHERE logActionTypeId = 18; -- Training Session
UPDATE logActionType SET sortOrder = 85 WHERE logActionTypeId = 10; -- Brush
UPDATE logActionType SET sortOrder = 90 WHERE logActionTypeId = 11; -- Bathe
UPDATE logActionType SET sortOrder = 95 WHERE logActionTypeId = 14; -- Weight
UPDATE logActionType SET sortOrder = 100 WHERE logActionTypeId = 22; -- Temperature
UPDATE logActionType SET sortOrder = 105 WHERE logActionTypeId = 20; -- Custom

-- Convert "Didn't Eat" logs to feed with refused appetite and remove the retired action type
INSERT INTO dogLogAttributeValue (logUUID, logAttributeTypeId, valueType, logAttributeOptionId)
SELECT dl.logUUID,
       appetite.logAttributeTypeId,
       appetite.valueType,
       refusedOption.logAttributeOptionId
FROM dogLogs dl
JOIN logActionType didNotEat
  ON didNotEat.internalValue = 'didNotEat'
 AND dl.logActionTypeId = didNotEat.logActionTypeId
JOIN logAttributeType appetite
  ON appetite.internalValue = 'appetiteAmount'
JOIN logAttributeOption refusedOption
  ON refusedOption.logAttributeTypeId = appetite.logAttributeTypeId
 AND refusedOption.internalValue = 'refused'
LEFT JOIN dogLogAttributeValue existing
  ON existing.logUUID = dl.logUUID
 AND existing.logAttributeTypeId = appetite.logAttributeTypeId
WHERE existing.attributeValueId IS NULL;

UPDATE dogLogAttributeValue dlav
JOIN dogLogs dl
  ON dl.logUUID = dlav.logUUID
JOIN logActionType didNotEat
  ON didNotEat.internalValue = 'didNotEat'
 AND dl.logActionTypeId = didNotEat.logActionTypeId
JOIN logAttributeType appetite
  ON appetite.internalValue = 'appetiteAmount'
JOIN logAttributeOption refusedOption
  ON refusedOption.logAttributeTypeId = appetite.logAttributeTypeId
 AND refusedOption.internalValue = 'refused'
SET dlav.valueType = appetite.valueType,
    dlav.logAttributeOptionId = refusedOption.logAttributeOptionId,
    dlav.valueText = NULL,
    dlav.valueNumber = NULL,
    dlav.valueBoolean = NULL,
    dlav.valueDateTime = NULL
WHERE dlav.logAttributeTypeId = appetite.logAttributeTypeId;

DROP TRIGGER BEFORE_UPDATE_dogLogs_VALIDATE;
UPDATE dogLogs dl
JOIN logActionType didNotEat
  ON didNotEat.internalValue = 'didNotEat'
 AND dl.logActionTypeId = didNotEat.logActionTypeId
JOIN logActionType feed
  ON feed.internalValue = 'feed'
SET dl.logActionTypeId = feed.logActionTypeId,
    dl.logCustomActionName = ''
WHERE dl.logActionTypeId = didNotEat.logActionTypeId;

DELIMITER //
CREATE TRIGGER BEFORE_UPDATE_dogLogs_VALIDATE
BEFORE UPDATE ON dogLogs
FOR EACH ROW
BEGIN
  IF OLD.logIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update log marked as deleted';
  END IF;
END//
DELIMITER ;

UPDATE dogTriggerLogReaction dtlr
JOIN logActionType didNotEat
  ON didNotEat.internalValue = 'didNotEat'
 AND dtlr.logActionTypeId = didNotEat.logActionTypeId
JOIN logActionType feed
  ON feed.internalValue = 'feed'
SET dtlr.logActionTypeId = feed.logActionTypeId,
    dtlr.logCustomActionName = ''
WHERE dtlr.logActionTypeId = didNotEat.logActionTypeId;

DELETE mlatlat
FROM mappingLogActionTypeLogAttributeType mlatlat
JOIN logActionType didNotEat
  ON didNotEat.internalValue = 'didNotEat'
WHERE mlatlat.logActionTypeId = didNotEat.logActionTypeId;

DELETE mlatrat
FROM mappingLogActionTypeReminderActionType mlatrat
JOIN logActionType didNotEat
  ON didNotEat.internalValue = 'didNotEat'
WHERE mlatrat.logActionTypeId = didNotEat.logActionTypeId;

DELETE lat
FROM logActionType lat
WHERE lat.internalValue = 'didNotEat';


-- Rename appetite "Refused" option to "Didn't Eat"
UPDATE logAttributeOption
SET readableValue = 'Didn''t Eat'
WHERE internalValue = 'refused';

-- Support Facebook sign-in identifiers
ALTER TABLE users
  ADD COLUMN facebookSub varchar(64) DEFAULT NULL AFTER googleSub,
  ADD UNIQUE KEY u_UN_facebookSub (facebookSub);

ALTER TABLE users
  DROP CONSTRAINT u_CHECK_sub_userIdentifier,
  ADD CONSTRAINT u_CHECK_sub_userIdentifier CHECK (googleSub IS NOT NULL OR appleSub IS NOT NULL OR facebookSub IS NOT NULL);

-- Optimize incremental sync indexes for dogs and related sub-objects
ALTER TABLE dogs
  DROP INDEX d_IX_dogCreated,
  DROP INDEX d_IX_dogLastModified,
  ADD KEY d_IX_familyId_dogLastModified_dogCreated (familyId, dogLastModified, dogCreated);

ALTER TABLE dogContacts
  ADD KEY dc_IX_dogUUID_contactLastModified_contactCreated (dogUUID, contactLastModified, contactCreated);

ALTER TABLE dogReminders
  DROP INDEX dr_IX_reminderCreated,
  DROP INDEX dr_IX_reminderLastModified,
  ADD KEY dr_IX_dogUUID_reminderLastModified_reminderCreated (dogUUID, reminderLastModified, reminderCreated),
  ADD KEY dr_IX_reminderIsDeleted_reminderCreated (reminderIsDeleted, reminderCreated);

ALTER TABLE dogTriggers
  DROP INDEX dt_IX_triggerCreated,
  DROP INDEX dt_IX_triggerLastModified,
  ADD KEY dt_IX_dogUUID_triggerLastModified_triggerCreated (dogUUID, triggerLastModified, triggerCreated);

ALTER TABLE dogLogs
  DROP INDEX dl_IX_logCreated,
  DROP INDEX dl_IX_logLastModified,
  ADD KEY dl_IX_dogUUID_logLastModified_logCreated (dogUUID, logLastModified, logCreated);

-- Improve transaction link lookups for families and users
ALTER TABLE transactionLinks
  DROP INDEX tl_IX_familyId,
  DROP INDEX tl_IX_userId,
  ADD KEY tl_IX_familyId_userId_transactionId (familyId, userId, transactionId),
  ADD KEY tl_IX_userId_familyId_transactionId (userId, familyId, transactionId);

-- Optimize previous family member history queries
ALTER TABLE previousFamilyMembers
  DROP INDEX pfm_IX_familyId,
  ADD KEY pfm_IX_familyId_familyMemberLeaveDate (familyId, familyMemberLeaveDate);

-- Cover family member joins by family and user
ALTER TABLE familyMembers
  DROP INDEX fm_IX_familyId,
  ADD KEY fm_IX_familyId_userId (familyId, userId);
 
 -- Optimize active transaction lookups by revocation state and chronology
ALTER TABLE transactions
  DROP INDEX t_IX_expiresDate,
  ADD INDEX t_IX_revocationReason_expiresDate_purchaseDate (revocationReason, expiresDate, purchaseDate);
 
 -- Improve reminder scheduling lookups by clustering deleted flag with execution date
ALTER TABLE dogReminders
  DROP INDEX dr_IX_reminderExecutionDate,
  ADD KEY dr_IX_reminderIsDeleted_reminderExecutionDate (reminderIsDeleted, reminderExecutionDate);
 
 
 -- Remove redundant single-column dog scope indexes now covered by existing composite keys
ALTER TABLE dogContacts
  DROP INDEX dc_IX_dogUUID;

ALTER TABLE dogLogs
  DROP INDEX dl_IX_dogUUID;

ALTER TABLE dogReminders
  DROP INDEX dr_IX_dogUUID;

-- Replace dog trigger lookups with a composite index that filters active rows by dog
ALTER TABLE dogTriggers
  DROP INDEX dt_IX_dogUUID,
  ADD KEY dt_IX_dogUUID_triggerIsDeleted (dogUUID, triggerIsDeleted);

-- Replace family lookup index with composite key that clusters active dogs per family
ALTER TABLE dogs
  DROP INDEX d_IX_familyId,
  ADD KEY d_IX_familyId_dogIsDeleted_dogUUID (familyId, dogIsDeleted, dogUUID);
 
 
 -- Improve chronological transaction reads for family subscription queries
ALTER TABLE transactions
  DROP INDEX t_IX_revocationReason_expiresDate_purchaseDate,
  ADD INDEX t_IX_revocationReason_purchaseDate_expiresDate (revocationReason, purchaseDate DESC, expiresDate DESC);

-- Align original transaction lookups with chronological ordering used during ownership resolution
ALTER TABLE transactions
  DROP INDEX t_IX_originalTransactionId_revocationReason_purchaseDate,
  ADD INDEX t_IX_originalTransId_revocationReason_purchaseDate_expiresDate (originalTransactionId, revocationReason, purchaseDate DESC, expiresDate DESC);

-- Remove redundant family head lookup index now covered by existing uniqueness constraint
ALTER TABLE families
  DROP INDEX f_IX_familyHeadUserId;

-- Drop unused trigger auditing indexes that add write overhead without supporting live queries
ALTER TABLE dogTriggers
  DROP INDEX dt_IX_triggerCreatedBy,
  DROP INDEX dt_IX_triggerLastModifiedBy;

-- Replace rarely used reminder indexes with composite filter supporting active reminder scans
ALTER TABLE dogReminders
  DROP INDEX dr_IX_reminderIsDeleted_reminderCreated,
  ADD INDEX dr_IX_reminderIsDeleted_reminderIsEnabled (reminderIsDeleted, reminderIsEnabled);

-- Streamline subscription link lookups by narrowing the family scoping index
ALTER TABLE transactionLinks
  DROP INDEX tl_IX_familyId_userId_transactionId,
  ADD INDEX tl_IX_familyId_transactionId (familyId, transactionId);

 ALTER TABLE previousServerErrors DROP COLUMN errorName;