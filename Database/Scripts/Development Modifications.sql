CREATE TABLE IF NOT EXISTS refreshTokens (
  refreshTokenId CHAR(36) PRIMARY KEY,
  userId CHAR(64) NOT NULL,
  tokenHash CHAR(64) NOT NULL,
  createdAt DATETIME(3) NOT NULL,
  expiresAt DATETIME(3) NOT NULL,
  revokedAt DATETIME(3) NULL,
  replacedBy CHAR(36) NULL,
  userAgent VARCHAR(255) NULL,
  ip VARBINARY(16) NULL,
  INDEX IX_userId (userId),
  INDEX IX_tokenHash (tokenHash)
);

ALTER TABLE users ADD COLUMN sub CHAR(21) NULL;
ALTER TABLE users MODIFY COLUMN sub CHAR(21) NULL AFTER userIdentifier;
ALTER TABLE users MODIFY COLUMN userIdentifier VARCHAR(64) NULL;

ALTER TABLE previousUsers ADD COLUMN sub CHAR(21) NULL;
ALTER TABLE previousUsers MODIFY COLUMN sub CHAR(21) NULL AFTER userIdentifier;
ALTER TABLE previousUsers MODIFY COLUMN userIdentifier VARCHAR(64) NULL;

ALTER TABLE users
ADD CONSTRAINT CHECK_sub_userIdentifier
CHECK (sub IS NOT NULL OR userIdentifier IS NOT NULL);
ALTER TABLE previousUsers
ADD CONSTRAINT CHECK_sub_userIdentifier
CHECK (sub IS NOT NULL OR userIdentifier IS NOT NULL);

ALTER TABLE users ADD COLUMN userEmailVerified tinyint(1) NOT NULL DEFAULT(0);
ALTER TABLE users MODIFY COLUMN userEmailVerified tinyint(1) NOT NULL DEFAULT(0) AFTER userEmail;
ALTER TABLE previousUsers ADD COLUMN userEmailVerified tinyint(1) NOT NULL DEFAULT(0);
ALTER TABLE previousUsers MODIFY COLUMN userEmailVerified tinyint(1) NOT NULL DEFAULT(0) AFTER userEmail;



-- prev resp migrate

ALTER TABLE previousRequests
  ADD COLUMN IF NOT EXISTS responseStatus SMALLINT NULL,
  ADD COLUMN IF NOT EXISTS responseDate   DATETIME(3) NULL,
  ADD COLUMN IF NOT EXISTS responseBody   VARCHAR(500) NULL;
 
 CREATE INDEX IF NOT EXISTS IX_responseStatus ON previousRequests (responseStatus);

UPDATE previousRequests pr
JOIN previousResponses ps
  ON ps.requestId = pr.requestId
SET pr.responseStatus = ps.responseStatus,
    pr.responseDate   = ps.responseDate,
    pr.responseBody   = ps.responseBody;
   
SELECT * FROM previousRequests pr ORDER BY pr.requestId DESC;
DROP TABLE previousResponses;

ALTER TABLE refreshTokens ADD UNIQUE KEY UN_tokenHash (tokenHash);


-- userNotificationToken

-- 1) Add column to userConfiguration (if not already present)
ALTER TABLE userConfiguration
  ADD COLUMN IF NOT EXISTS userNotificationToken VARCHAR(256) NULL;

-- 2) Copy existing tokens from users → userConfiguration
UPDATE userConfiguration uc
JOIN users u ON u.userId = uc.userId
SET uc.userNotificationToken = u.userNotificationToken
WHERE u.userNotificationToken IS NOT NULL;

-- 3) Drop the column from users
ALTER TABLE users
  DROP COLUMN IF EXISTS userNotificationToken;

-- 4) Drop the column from previousUsers
ALTER TABLE previousUsers
  DROP COLUMN IF EXISTS userNotificationToken;
  
 
 -- schema things
ALTER TABLE transactions MODIFY autoRenewProductId VARCHAR(100) NOT NULL;
ALTER TABLE appStoreServerNotifications MODIFY transactionInfoBundleId VARCHAR(100) DEFAULT NULL;

-- remove family is locked
ALTER TABLE families DROP COLUMN familyIsLocked;
ALTER TABLE previousFamilies DROP COLUMN familyIsLocked;




-- transaction linking

ALTER TABLE transactions ADD COLUMN appAccountToken char(36) DEFAULT NULL;

UPDATE transactions t
JOIN appStoreServerNotifications assn ON assn.transactionInfoTransactionId = t.transactionId
SET t.appAccountToken = assn.transactionInfoAppAccountToken
WHERE assn.transactionInfoAppAccountToken IS NOT NULL AND t.appAccountToken IS NULL;

UPDATE transactions t
JOIN users u ON u.userId = t.userId
SET t.appAccountToken = u.userAppAccountToken
WHERE u.userAppAccountToken IS NOT NULL AND t.appAccountToken IS NULL;

-- Migration for transaction linking refactor
-- Remove userId from transactions table
ALTER TABLE transactions
  DROP COLUMN userId,
  DROP INDEX `INDEX_userId`;


-- Table to link transactions to users and families
CREATE TABLE transactionLinks (
  transactionId BIGINT(20) UNSIGNED NOT NULL PRIMARY KEY,
  userId CHAR(64) NOT NULL,
  familyId CHAR(64) NOT NULL,
  CONSTRAINT `FK_transactionLinks_transactions` FOREIGN KEY (`transactionId`) REFERENCES `transactions`(`transactionId`) ON DELETE CASCADE,
  CONSTRAINT `FK_transactionLinks_users` FOREIGN KEY (`userId`) REFERENCES `users`(`userId`) ON DELETE CASCADE,
  CONSTRAINT `FK_transactionLinks_families` FOREIGN KEY (`familyId`) REFERENCES `families`(`familyId`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

ALTER TABLE transactionLinks
  ADD INDEX IX_transactionLinks_familyId (familyId),
  ADD INDEX IX_transactionLinks_userId (userId),
  ADD UNIQUE KEY UQ_transactionLinks_pair (familyId, userId);
  
 
DELIMITER //

CREATE TRIGGER BEFORE_INSERT_tl_VALIDATE
BEFORE INSERT ON transactionLinks
FOR EACH ROW
BEGIN
  -- family must not be linked to a different user
  IF EXISTS (SELECT 1 FROM transactionLinks WHERE familyId = NEW.familyId AND userId <> NEW.userId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'familyId already linked to a different userId';
  END IF;

  -- user must not be linked to a different family
  IF EXISTS (SELECT 1 FROM transactionLinks WHERE userId = NEW.userId AND familyId <> NEW.familyId) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'userId already linked to a different familyId';
  END IF;
END//

CREATE TRIGGER BEFORE_UPDATE_tl_VALIDATE
BEFORE UPDATE ON transactionLinks
FOR EACH ROW
BEGIN
  -- If either side changes, re-check bijection
  IF (NEW.familyId <> OLD.familyId OR NEW.userId <> OLD.userId) THEN
    IF EXISTS (SELECT 1 FROM transactionLinks WHERE familyId = NEW.familyId AND userId <> NEW.userId AND transactionId <> OLD.transactionId) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'familyId already linked to a different userId';
    END IF;

    IF EXISTS (SELECT 1 FROM transactionLinks WHERE userId = NEW.userId AND familyId <> NEW.familyId AND transactionId <> OLD.transactionId) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'userId already linked to a different familyId';
    END IF;
  END IF;
END//

DELIMITER ;


 -- transaciton linsk migration
  -- transaciton linsk migration
  -- transaciton linsk migration
 
INSERT INTO transactionLinks (transactionId, userId, familyId)
SELECT
  t.transactionId,
  u.userId,
  f.familyId
FROM transactions AS t
JOIN users        AS u ON u.userAppAccountToken = t.appAccountToken
JOIN families     AS f ON f.familyHeadUserId    = u.userId
LEFT JOIN transactionLinks AS tl ON tl.transactionId = t.transactionId
WHERE tl.transactionId IS NULL;


-- schema fixes

-- schema fixes

-- schema fixes

-- schema fixes

-- schema fixes



-- dogLogLike
-- dogLogLike
-- dogLogLike
ALTER TABLE `dogLogLike`
  DROP INDEX `UNIQUE_logUUID_userId`,
  DROP INDEX `UQ_dogLogLike_log_user`,
  DROP INDEX `INDEX_logUUID`,
  DROP INDEX `IX_dogLogLike_userId`,
  DROP FOREIGN KEY `dll_FK_log`,
  DROP FOREIGN KEY `dll_FK_logs`;
 ALTER TABLE `dogLogLike`
  ADD CONSTRAINT `UN_logUUID_userId` UNIQUE (`logUUID`, `userId`),
  ADD INDEX `IX_userId` (`userId`),
  ADD CONSTRAINT `FK_logUUID`
      FOREIGN KEY (`logUUID`) REFERENCES `dogLogs` (`logUUID`)
      ON DELETE CASCADE ON UPDATE CASCADE;
-- undo changes
ALTER TABLE `dogLogLike`
  DROP FOREIGN KEY `FK_logUUID`;
ALTER TABLE `dogLogLike`
  DROP INDEX `UN_logUUID_userId`,
  DROP INDEX `IX_userId`;
ALTER TABLE `dogLogLike`
  ADD CONSTRAINT `dll_UN_logUUID_userId` UNIQUE (`logUUID`, `userId`),
  ADD INDEX `dll_IX_userId` (`userId`),
  ADD CONSTRAINT `dll_FK_logUUID_dogLogs`
    FOREIGN KEY (`logUUID`) REFERENCES `dogLogs` (`logUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE;
     
     
-- dogLogs
-- dogLogs
-- dogLogs
     
     

ALTER TABLE `dogLogs`
  DROP FOREIGN KEY `dl_FK_dogs`,
  DROP FOREIGN KEY `dl_FK_logActionType`,
  DROP FOREIGN KEY `dl_FK_logUnitType`;
ALTER TABLE `dogLogs`
  DROP INDEX `dl_FK_dogs`,
  DROP INDEX `dl_FK_logActionType`,
  DROP INDEX `dl_FK_logUnitType`,
  DROP INDEX `dl_FK_createdByReminder`,
  DROP CONSTRAINT `dl_CHECK_flags`,
  DROP CONSTRAINT `dl_CHECK_units`,
  DROP CONSTRAINT `dl_CHECK_dates`;
ALTER TABLE `dogLogs`
  ADD INDEX `IX_dogUUID` (`dogUUID`),
  ADD INDEX `IX_logActionTypeId` (`logActionTypeId`),
  ADD INDEX `IX_logUnitTypeId` (`logUnitTypeId`),
  ADD INDEX `IX_logCreatedByReminderUUID` (`logCreatedByReminderUUID`),
  ADD CONSTRAINT `FK_dogUUID`
    FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `FK_logActionTypeId`
    FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `FK_logUnitTypeId`
    FOREIGN KEY (`logUnitTypeId`) REFERENCES `logUnitType` (`logUnitTypeId`)
    ON UPDATE CASCADE,
  ADD CONSTRAINT `CHECK_logIsDeleted`
    CHECK (`logIsDeleted` IN (0,1)),
  ADD CONSTRAINT `CHECK_logNumberOfLogUnits`
    CHECK (`logNumberOfLogUnits` IS NULL OR `logNumberOfLogUnits` >= 0),
  ADD CONSTRAINT `CHECK_logEndDate`
    CHECK (`logEndDate` IS NULL OR `logStartDate` IS NULL OR `logEndDate` >= `logStartDate`);
-- undo changes
ALTER TABLE `dogLogs`
  DROP FOREIGN KEY `FK_dogUUID`,
  DROP FOREIGN KEY `FK_logActionTypeId`,
  DROP FOREIGN KEY `FK_logUnitTypeId`;
ALTER TABLE `dogLogs`
  DROP INDEX `IX_dogUUID`,
  DROP INDEX `IX_logActionTypeId`,
  DROP INDEX `IX_logUnitTypeId`,
  DROP INDEX `IX_logCreatedByReminderUUID`;
ALTER TABLE `dogLogs`
  DROP CONSTRAINT `CHECK_logIsDeleted`,
  DROP CONSTRAINT `CHECK_logNumberOfLogUnits`,
  DROP CONSTRAINT `CHECK_logEndDate`;
ALTER TABLE `dogLogs`
  ADD INDEX `dl_IX_dogUUID` (`dogUUID`),
  ADD INDEX `dl_IX_logActionTypeId` (`logActionTypeId`),
  ADD INDEX `dl_IX_logUnitTypeId` (`logUnitTypeId`),
  ADD INDEX `dl_IX_logCreatedByReminderUUID` (`logCreatedByReminderUUID`),
  ADD CONSTRAINT `dl_FK_dogUUID_dogs`
    FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dl_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dl_FK_logUnitTypeId_logUnitType`
    FOREIGN KEY (`logUnitTypeId`) REFERENCES `logUnitType` (`logUnitTypeId`)
    ON UPDATE CASCADE,
  ADD CONSTRAINT `dl_CHECK_logIsDeleted`
    CHECK (`logIsDeleted` IN (0,1)),
  ADD CONSTRAINT `dl_CHECK_logNumberOfLogUnits`
    CHECK (`logNumberOfLogUnits` IS NULL OR `logNumberOfLogUnits` >= 0),
  ADD CONSTRAINT `dl_CHECK_logEndDate`
    CHECK (`logEndDate` IS NULL OR `logStartDate` IS NULL OR `logEndDate` >= `logStartDate`);


DELIMITER //
DROP TRIGGER BEFORE_INSERT_dogLogs_CHECK_dogIsDeleted//

DROP TRIGGER BEFORE_UPDATE_dogLogs_CHECK_logIsDeleted//
CREATE TRIGGER BEFORE_UPDATE_dogLogs_VALIDATE
BEFORE UPDATE ON dogLogs
FOR EACH ROW
BEGIN
  IF OLD.logIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update log marked as deleted';
  END IF;
END//
DELIMITER ;



-- dogReminderRecipient
-- dogReminderRecipient
-- dogReminderRecipient



ALTER TABLE `dogReminderRecipient`
  DROP FOREIGN KEY `drr_FK_dogReminders`,
  DROP FOREIGN KEY `drr_FK_users`;
ALTER TABLE `dogReminderRecipient`
  DROP INDEX `drr_UN_reminderUUID_userId`,
  DROP INDEX `drr_FK_users`;
ALTER TABLE `dogReminderRecipient`
  ADD CONSTRAINT `UN_reminderUUID_userId` UNIQUE (`reminderUUID`, `userId`),
  ADD INDEX `IX_userId` (`userId`),
  ADD CONSTRAINT `FK_reminderUUID`
    FOREIGN KEY (`reminderUUID`) REFERENCES `dogReminders` (`reminderUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `FK_userId`
    FOREIGN KEY (`userId`) REFERENCES `users` (`userId`)
    ON DELETE CASCADE ON UPDATE CASCADE;
-- do undo those changes
 ALTER TABLE `dogReminderRecipient`
  DROP FOREIGN KEY `FK_reminderUUID`,
  DROP FOREIGN KEY `FK_userId`;
ALTER TABLE `dogReminderRecipient`
  ADD CONSTRAINT `drr_FK_reminderUUID_dogReminders`
    FOREIGN KEY (`reminderUUID`) REFERENCES `dogReminders` (`reminderUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `drr_FK_userId_users`
    FOREIGN KEY (`userId`) REFERENCES `users` (`userId`)
    ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE `dogReminderRecipient`
  DROP INDEX `IX_userId`,
  ADD INDEX `drr_IX_userId` (`userId`);
ALTER TABLE `dogReminderRecipient`
  DROP INDEX `UN_reminderUUID_userId`,
  ADD CONSTRAINT `drr_UN_reminderUUID_userId` UNIQUE (`reminderUUID`, `userId`);
    
 
 
 -- dogReminders
 -- dogReminders
 -- dogReminders

 
 
ALTER TABLE `dogReminders`
  DROP FOREIGN KEY `dr_FK_dogs`,
  DROP FOREIGN KEY `dr_FK_reminderActionType`;
ALTER TABLE `dogReminders`
  DROP INDEX `dr_FK_dogs`,
  DROP INDEX `dr_FK_reminderActionType`,
  DROP CONSTRAINT `dr_CHECK_weeklyZoned`,
  DROP CONSTRAINT `dr_CHECK_monthlyZoned`;
ALTER TABLE `dogReminders`
  ADD INDEX `dr_IX_dogUUID` (`dogUUID`),
  ADD INDEX `dr_IX_reminderActionTypeId` (`reminderActionTypeId`),
  ADD CONSTRAINT `dr_FK_dogUUID_dogs`
    FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dr_FK_reminderActionTypeId_reminderActionType`
    FOREIGN KEY (`reminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dr_CHECK_weeklyZoned`
    CHECK (
      `weeklyZonedHour` >= 0 AND `weeklyZonedHour` <= 23
      AND `weeklyZonedMinute` >= 0 AND `weeklyZonedMinute` <= 59
      AND (
        `weeklyZonedSunday` = 1 OR `weeklyZonedMonday` = 1 OR `weeklyZonedTuesday` = 1
        OR `weeklyZonedWednesday` = 1 OR `weeklyZonedThursday` = 1
        OR `weeklyZonedFriday` = 1 OR `weeklyZonedSaturday` = 1
      )
    ),
  ADD CONSTRAINT `dr_CHECK_monthlyZoned`
    CHECK (
      `monthlyZonedHour` BETWEEN 0 AND 23
      AND `monthlyZonedMinute` BETWEEN 0 AND 59
      AND `monthlyZonedDay` BETWEEN 1 AND 31
    );
   
DELIMITER //
DROP TRIGGER BEFORE_INSERT_dogReminders_CHECK_dogIsDeleted//

DROP TRIGGER BEFORE_UPDATE_dogReminders_CHECK_reminderIsDeleted//
CREATE TRIGGER BEFORE_UPDATE_dogReminders_VALIDATE
BEFORE UPDATE ON dogReminders
FOR EACH ROW
BEGIN
  IF OLD.reminderIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update reminder marked as deleted';
  END IF;
END//
DELIMITER ;



-- dogTriggerActivation
-- dogTriggerActivation
-- dogTriggerActivation



ALTER TABLE `dogTriggerActivation`
  DROP FOREIGN KEY `dta_FK_dogTriggers`;
ALTER TABLE `dogTriggerActivation`
  DROP INDEX `INDEX_triggerUUID`;
ALTER TABLE `dogTriggerActivation`
  ADD CONSTRAINT `dta_FK_triggerUUID_dogTriggers`
    FOREIGN KEY (`triggerUUID`) REFERENCES `dogTriggers` (`triggerUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE;
    
   
   
-- dogTriggerLogReaction
-- dogTriggerLogReaction
-- dogTriggerLogReaction

ALTER TABLE `dogTriggerLogReaction`
  DROP FOREIGN KEY `dtlr_FK_dogTriggers`,
  DROP FOREIGN KEY `dtlr_FK_logActionType`;

ALTER TABLE `dogTriggerLogReaction`
  DROP INDEX `dtlr_FK_logActionType`;

ALTER TABLE `dogTriggerLogReaction`
  ADD INDEX `dtlr_IX_logActionTypeId` (`logActionTypeId`),
  ADD CONSTRAINT `dtlr_FK_triggerUUID_dogTriggers`
    FOREIGN KEY (`triggerUUID`) REFERENCES `dogTriggers` (`triggerUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dtlr_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE;
   
   
   
-- dogTriggerReminderResult
-- dogTriggerReminderResult
-- dogTriggerReminderResult

ALTER TABLE `dogTriggerReminderResult`
  DROP FOREIGN KEY `dtrr_FK_dogTriggers`,
  DROP FOREIGN KEY `dtrr_FK_reminderActionType`;

ALTER TABLE `dogTriggerReminderResult`
  DROP INDEX `dtrr_FK_reminderActionType`;

ALTER TABLE `dogTriggerReminderResult`
  ADD INDEX `dtrr_IX_reminderActionTypeId` (`reminderActionTypeId`),
  ADD CONSTRAINT `dtrr_FK_triggerUUID_dogTriggers`
    FOREIGN KEY (`triggerUUID`) REFERENCES `dogTriggers` (`triggerUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dtrr_FK_reminderActionTypeId_reminderActionType`
    FOREIGN KEY (`reminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE;


   
   -- dogTriggers
-- dogTriggers
-- dogTriggers

ALTER TABLE `dogTriggers`
  DROP FOREIGN KEY `dt_FK_dog`,
  DROP FOREIGN KEY `dt_FK_dogs`,
  DROP FOREIGN KEY `dt_FK_reminderActionType`;

ALTER TABLE `dogTriggers`
  DROP INDEX `dt_FK_reminderActionType`,
  DROP INDEX `IX_dt_createdBy`,
  DROP INDEX `IX_dt_lastModifiedBy`,
  DROP INDEX `dt_FK_dog`,
  DROP CONSTRAINT `CHECK_timeDelay`,
  DROP CONSTRAINT `CHECK_fixedTime`;

ALTER TABLE `dogTriggers`
  ADD INDEX `dt_IX_resultReminderActionTypeId` (`resultReminderActionTypeId`),
  ADD INDEX `dt_IX_triggerCreatedBy` (`triggerCreatedBy`),
  ADD INDEX `dt_IX_triggerLastModifiedBy` (`triggerLastModifiedBy`),
  ADD INDEX `dt_IX_dogUUID` (`dogUUID`),

  ADD CONSTRAINT `dt_FK_dogUUID_dogs`
    FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dt_FK_resultReminderActionTypeId_reminderActionType`
    FOREIGN KEY (`resultReminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE,

  ADD CONSTRAINT `dt_CHECK_triggerTimeDelay`
    CHECK (`triggerTimeDelay` > 0),
  ADD CONSTRAINT `dt_CHECK_triggerFixedTime`
    CHECK (
      `triggerFixedTimeHour` >= 0 AND `triggerFixedTimeHour` <= 23
      AND `triggerFixedTimeMinute` >= 0 AND `triggerFixedTimeMinute` <= 59
      AND `triggerFixedTimeTypeAmount` >= 0
    );
   
DELIMITER //
DROP TRIGGER BEFORE_INSERT_dogTriggers_CHECK_dogIsDeleted//

DROP TRIGGER BEFORE_UPDATE_dogTriggers_CHECK_triggerIsDeleted//
CREATE TRIGGER BEFORE_UPDATE_dogTriggers_VALIDATE
BEFORE UPDATE ON dogTriggers
FOR EACH ROW
BEGIN
  IF OLD.triggerIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update trigger marked as deleted';
  END IF;
END//
DELIMITER ;



-- dogs
-- dogs
-- dogs



ALTER TABLE `dogs`
  DROP FOREIGN KEY `d_FK_families`;
ALTER TABLE `dogs`
  DROP INDEX `INDEX_familyId`;
ALTER TABLE `dogs`
  ADD INDEX `d_IX_familyId` (`familyId`),
  ADD CONSTRAINT `d_FK_familyId_families`
    FOREIGN KEY (`familyId`) REFERENCES `families` (`familyId`)
    ON DELETE CASCADE ON UPDATE CASCADE;
   
DELIMITER //
DROP TRIGGER BEFORE_UPDATE_dogs_CHECK_dogIsDeleted//
CREATE TRIGGER BEFORE_UPDATE_dogs_VALIDATE
BEFORE UPDATE ON dogs
FOR EACH ROW
BEGIN
  IF OLD.dogIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update dog marked as deleted';
  END IF;
END//
DELIMITER ;



-- families
-- families
-- families

ALTER TABLE `families`
  DROP FOREIGN KEY `f_FK_users`;

ALTER TABLE `families`
  DROP INDEX `UN_familyCode`,
  DROP INDEX `f_FK_users`,
  DROP CONSTRAINT `CHECK_familyCode`;

ALTER TABLE `families`
  ADD CONSTRAINT `f_UN_familyCode` UNIQUE (`familyCode`),
  ADD CONSTRAINT `f_UN_familyHeadUserId` UNIQUE (`familyHeadUserId`),
  ADD INDEX `f_IX_familyHeadUserId` (`familyHeadUserId`),
  ADD CONSTRAINT `f_FK_familyHeadUserId_users`
    FOREIGN KEY (`familyHeadUserId`) REFERENCES `users` (`userId`),
  ADD CONSTRAINT `f_CHECK_familyCode`
    CHECK (`familyCode` regexp '^[[:upper:][:digit:]]{8}' = 1);
   
   

-- familyMembers
-- familyMembers
-- familyMembers

ALTER TABLE `familyMembers`
  DROP FOREIGN KEY `fm_FK_families`,
  DROP FOREIGN KEY `fm_FK_users`;

ALTER TABLE `familyMembers`
  DROP INDEX `INDEX_familyId`;

ALTER TABLE `familyMembers`
  ADD INDEX `fm_IX_familyId` (`familyId`),
  ADD CONSTRAINT `fm_FK_familyId_families`
    FOREIGN KEY (`familyId`) REFERENCES `families` (`familyId`),
  ADD CONSTRAINT `fm_FK_userId_users`
    FOREIGN KEY (`userId`) REFERENCES `users` (`userId`);


 -- logActionType
-- logActionType
-- logActionType

ALTER TABLE `logActionType`
  DROP INDEX `logActionTypes_UN_sortOrder`,
  DROP INDEX `logActionTypes_UN_internalValue`;

ALTER TABLE `logActionType`
  ADD CONSTRAINT `lat_UN_sortOrder` UNIQUE (`sortOrder`),
  ADD CONSTRAINT `lat_UN_internalValue` UNIQUE (`internalValue`);

DROP TRIGGER BEFORE_INSERT_lat_CHECK_isDefault;
DROP TRIGGER BEFORE_UPDATE_lat_CHECK_isDefault;
ALTER TABLE logActionType
DROP COLUMN isDefault;



-- logAttributeOption
-- logAttributeOption
-- logAttributeOption

ALTER TABLE `logAttributeOption`
  DROP FOREIGN KEY `lao_FK_type`;

ALTER TABLE `logAttributeOption`
  DROP INDEX `lao_FK_type`;

ALTER TABLE `logAttributeOption`
  ADD INDEX `lao_IX_logAttributeTypeId` (`logAttributeTypeId`),
  ADD CONSTRAINT `lao_FK_logAttributeTypeId_logAttributeType`
    FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE;
   
   
   -- logAttributeType
-- logAttributeType
-- logAttributeType

ALTER TABLE `logAttributeType`
  DROP INDEX `latt_UN_internalValue`,
  DROP INDEX `latt_UN_sortOrder`;

ALTER TABLE `logAttributeType`
  ADD CONSTRAINT `lat_UN_internalValue` UNIQUE (`internalValue`),
  ADD CONSTRAINT `lat_UN_sortOrder` UNIQUE (`sortOrder`);
 
 
 -- logUnitType
-- logUnitType
-- logUnitType

ALTER TABLE `logUnitType`
  DROP INDEX `lut_UN_readableValue`,
  DROP INDEX `lut_UN_unitSymbol`,
  DROP INDEX `lut_UN_sortOrder`,
  DROP CONSTRAINT `lut_CHECK_oneDimensionOnly`,
  DROP CONSTRAINT `lut_CHECK_atLeastOneMeasurementSystem`;

ALTER TABLE `logUnitType`
  ADD CONSTRAINT `lut_UN_readableValue` UNIQUE (`readableValue`),
  ADD CONSTRAINT `lut_UN_unitSymbol` UNIQUE (`unitSymbol`),
  ADD CONSTRAINT `lut_UN_sortOrder` UNIQUE (`sortOrder`),
  ADD CONSTRAINT `lut_CHECK_isUnitDimension`
    CHECK (`isUnitMass` + `isUnitVolume` + `isUnitLength` <= 1),
  ADD CONSTRAINT `lut_CHECK_isMeasurementSystem`
    CHECK (`isImperial` + `isMetric` >= 1);



   
-- mappingLogActionTypeLogAttributeType
-- mappingLogActionTypeLogAttributeType
-- mappingLogActionTypeLogAttributeType

ALTER TABLE `mappingLogActionTypeLogAttributeType`
  DROP FOREIGN KEY `mlatlat_FK_actionType`,
  DROP FOREIGN KEY `mlatlat_FK_attrType`;

ALTER TABLE `mappingLogActionTypeLogAttributeType`
  DROP INDEX `mlatlat_UN_action_attribute`,
  DROP INDEX `mlatlat_FK_attrType`;

ALTER TABLE `mappingLogActionTypeLogAttributeType`
  ADD CONSTRAINT `mlatlat_UN_logActionTypeId_logAttributeTypeId` UNIQUE (`logActionTypeId`,`logAttributeTypeId`),
  ADD INDEX `mlatlat_IX_logAttributeTypeId` (`logAttributeTypeId`),
  ADD CONSTRAINT `mlatlat_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`)
    ON UPDATE CASCADE,
  ADD CONSTRAINT `mlatlat_FK_logAttributeTypeId_logAttributeType`
    FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`)
    ON DELETE CASCADE ON UPDATE CASCADE;

   
   
-- mappingLogActionTypeLogUnitType
-- mappingLogActionTypeLogUnitType
-- mappingLogActionTypeLogUnitType

ALTER TABLE `mappingLogActionTypeLogUnitType`
  DROP FOREIGN KEY `mlatlut_FK_logActionType`,
  DROP FOREIGN KEY `mlatlut_FK_logUnitType`;

ALTER TABLE `mappingLogActionTypeLogUnitType`
  DROP INDEX `mlatlut_UN_logActionTypeId_logUnitTypeId`,
  DROP INDEX `mlatlut_FK_logUnitType`;

ALTER TABLE `mappingLogActionTypeLogUnitType`
  ADD CONSTRAINT `mlatlut_UN_logActionTypeId_logUnitTypeId` UNIQUE (`logActionTypeId`,`logUnitTypeId`),
  ADD INDEX `mlatlut_IX_logUnitTypeId` (`logUnitTypeId`),
  ADD CONSTRAINT `mlatlut_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`),
  ADD CONSTRAINT `mlatlut_FK_logUnitTypeId_logUnitType`
    FOREIGN KEY (`logUnitTypeId`) REFERENCES `logUnitType` (`logUnitTypeId`);
   
   
-- mappingLogActionTypeReminderActionType
-- mappingLogActionTypeReminderActionType
-- mappingLogActionTypeReminderActionType

ALTER TABLE `mappingLogActionTypeReminderActionType`
  DROP FOREIGN KEY `mlatrat_FK_logActionTypes`,
  DROP FOREIGN KEY `mlatrat_FK_reminderActionTypes`;

ALTER TABLE `mappingLogActionTypeReminderActionType`
  DROP INDEX `mlatrat_UN_logActionTypeId_reminderActionTypeId`,
  DROP INDEX `mlatrat_FK_reminderActionTypes`;

ALTER TABLE `mappingLogActionTypeReminderActionType`
  ADD CONSTRAINT `mlatrat_UN_logActionTypeId_reminderActionTypeId` UNIQUE (`logActionTypeId`,`reminderActionTypeId`),
  ADD INDEX `mlatrat_IX_reminderActionTypeId` (`reminderActionTypeId`),
  ADD CONSTRAINT `mlatrat_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON UPDATE CASCADE,
  ADD CONSTRAINT `mlatrat_FK_reminderActionTypeId_reminderActionType`
    FOREIGN KEY (`reminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`) ON UPDATE CASCADE;
   
   
DROP TABLE IF EXISTS `previousFamilies`;



-- previousFamilyMembers
-- previousFamilyMembers
-- previousFamilyMembers

ALTER TABLE `previousFamilyMembers`
  DROP INDEX `INDEX_userId`,
  DROP INDEX `INDEX_familyId`;

ALTER TABLE `previousFamilyMembers`
  ADD INDEX `pfm_IX_userId` (`userId`),
  ADD INDEX `pfm_IX_familyId` (`familyId`);

 
 
 -- previousRequests
-- previousRequests
-- previousRequests

ALTER TABLE `previousRequests`
  DROP INDEX `IX_prevReq_requestDate`,
  DROP INDEX `IX_prevReq_user`,
  DROP INDEX `IX_prevReq_family`,
  DROP INDEX `IX_prevReq_method`,
  DROP INDEX `IX_responseStatus`;

ALTER TABLE `previousRequests`
  ADD INDEX `pr_IX_requestDate` (`requestDate`),
  ADD INDEX `pr_IX_requestUserId` (`requestUserId`),
  ADD INDEX `pr_IX_requestFamilyId` (`requestFamilyId`),
  ADD INDEX `pr_IX_requestMethod` (`requestMethod`),
  ADD INDEX `pr_IX_responseStatus` (`responseStatus`);


DROP TABLE IF EXISTS `previousUsers`;



-- refreshTokens
-- refreshTokens
-- refreshTokens

ALTER TABLE `refreshTokens`
  DROP INDEX `UN_tokenHash`,
  DROP INDEX `IX_userId`,
  DROP INDEX `IX_tokenHash`;

ALTER TABLE `refreshTokens`
  ADD CONSTRAINT `rt_UN_tokenHash` UNIQUE (`tokenHash`),
  ADD INDEX `rt_IX_userId` (`userId`);

 
 
 -- reminderActionType
-- reminderActionType
-- reminderActionType

ALTER TABLE `reminderActionType`
  DROP INDEX `rat_UN_sortOrder`,
  DROP INDEX `rat_UN_internalValue`;

ALTER TABLE `reminderActionType`
  ADD CONSTRAINT `rat_UN_sortOrder` UNIQUE (`sortOrder`),
  ADD CONSTRAINT `rat_UN_internalValue` UNIQUE (`internalValue`);
 
 
 DROP TRIGGER BEFORE_INSERT_rat_CHECK_isDefault;
DROP TRIGGER BEFORE_UPDATE_rat_CHECK_isDefault;
ALTER TABLE reminderActionType
DROP COLUMN isDefault;



-- surveyFeedbackAppExperience
-- surveyFeedbackAppExperience
-- surveyFeedbackAppExperience

ALTER TABLE `surveyFeedbackAppExperience`
  DROP FOREIGN KEY `sfae_FK_surveyFeedback`,
  DROP CONSTRAINT `surveyFeedbackAppExperience_CHECK`;

ALTER TABLE `surveyFeedbackAppExperience`
  ADD CONSTRAINT `sfae_FK_surveyFeedbackId_surveyFeedback`
    FOREIGN KEY (`surveyFeedbackId`) REFERENCES `surveyFeedback` (`surveyFeedbackId`),
  ADD CONSTRAINT `sfae_CHECK_numberOfStars`
    CHECK (`surveyFeedbackAppExperienceNumberOfStars` >= 1 AND `surveyFeedbackAppExperienceNumberOfStars` <= 5);
   
   
-- surveyFeedbackCancelSubscription
-- surveyFeedbackCancelSubscription
-- surveyFeedbackCancelSubscription

ALTER TABLE `surveyFeedbackCancelSubscription`
  DROP FOREIGN KEY `sfcs_FK_surveyFeedback`;

ALTER TABLE `surveyFeedbackCancelSubscription`
  ADD CONSTRAINT `sfcs_FK_surveyFeedbackId_surveyFeedback`
    FOREIGN KEY (`surveyFeedbackId`) REFERENCES `surveyFeedback` (`surveyFeedbackId`);


   
   
-- transactionLinks
-- transactionLinks
-- transactionLinks

ALTER TABLE `transactionLinks`
  DROP FOREIGN KEY `FK_transactionLinks_families`,
  DROP FOREIGN KEY `FK_transactionLinks_transactions`,
  DROP FOREIGN KEY `FK_transactionLinks_users`;

ALTER TABLE `transactionLinks`
  DROP INDEX `UQ_transactionLinks_pair`,
  DROP INDEX `IX_transactionLinks_familyId`,
  DROP INDEX `IX_transactionLinks_userId`;

ALTER TABLE `transactionLinks`
  ADD INDEX `tl_IX_familyId` (`familyId`),
  ADD INDEX `tl_IX_userId` (`userId`),

  ADD CONSTRAINT `tl_FK_familyId_families`
    FOREIGN KEY (`familyId`) REFERENCES `families` (`familyId`) ON DELETE CASCADE,
  ADD CONSTRAINT `tl_FK_transactionId_transactions`
    FOREIGN KEY (`transactionId`) REFERENCES `transactions` (`transactionId`) ON DELETE CASCADE,
  ADD CONSTRAINT `tl_FK_userId_families`
    FOREIGN KEY (`userId`) REFERENCES `families` (`familyHeadUserId`) ON DELETE CASCADE;
   
   
   
-- transactions
-- transactions
-- transactions

ALTER TABLE `transactions`
  DROP INDEX `INDEX_expiresDate`,
  DROP CONSTRAINT `CHECK_quantity`,
  DROP CONSTRAINT `CHECK_numberOfFamilyMembers`;

ALTER TABLE `transactions`
  ADD INDEX `t_IX_expiresDate` (`expiresDate`),
  ADD CONSTRAINT `t_CHECK_quantity`
    CHECK (`quantity` IS NULL OR `quantity` >= 1),
  ADD CONSTRAINT `t_CHECK_numberOfFamilyMembers`
    CHECK (`numberOfFamilyMembers` IS NULL OR `numberOfFamilyMembers` >= 1);


   
 -- userConfiguration
-- userConfiguration
-- userConfiguration

ALTER TABLE `userConfiguration`
  DROP FOREIGN KEY `uc_FK_users`,
  DROP CONSTRAINT `CHECK_interfaceStyle`,
  DROP CONSTRAINT `uc_CHECK_silentModeHour`,
  DROP CONSTRAINT `uc_CHECK_silentModeMinute`;

ALTER TABLE `userConfiguration`
  ADD CONSTRAINT `uc_FK_userId_users`
    FOREIGN KEY (`userId`) REFERENCES `users` (`userId`),
  ADD CONSTRAINT `uc_CHECK_interfaceStyle`
    CHECK (`userConfigurationInterfaceStyle` <= 2),
  ADD CONSTRAINT `uc_CHECK_silentModeHour`
    CHECK (`userConfigurationSilentModeStartHour` >= 0 AND `userConfigurationSilentModeStartHour` <= 23
           AND `userConfigurationSilentModeEndHour` >= 0 AND `userConfigurationSilentModeEndHour` <= 23),
  ADD CONSTRAINT `uc_CHECK_silentModeMinute`
    CHECK (`userConfigurationSilentModeStartMinute` >= 0 AND `userConfigurationSilentModeStartMinute` <= 59
           AND `userConfigurationSilentModeEndMinute` >= 0 AND `userConfigurationSilentModeEndMinute` <= 59);

          
          
          -- users
-- users
-- users

ALTER TABLE `users`
  DROP INDEX `UN_userIdentifier`,
  DROP INDEX `UN_userApplicationUsername`,
  DROP CONSTRAINT `CHECK_userEmail`,
  DROP CONSTRAINT `CHECK_sub_userIdentifier`;

ALTER TABLE `users`
  ADD CONSTRAINT `u_UN_userIdentifier` UNIQUE (`userIdentifier`),
  ADD CONSTRAINT `u_UN_sub` UNIQUE (`sub`),
  ADD CONSTRAINT `u_UN_userAppAccountToken` UNIQUE (`userAppAccountToken`),
  ADD CONSTRAINT `u_UN_userEmail` UNIQUE (`userEmail`),
  ADD CONSTRAINT `u_CHECK_userEmail` CHECK (`userEmail` <> ''),
  ADD CONSTRAINT `u_CHECK_sub_userIdentifier` CHECK (`sub` IS NOT NULL OR `userIdentifier` IS NOT NULL);
 
 
DROP TRIGGER BEFORE_INSERT_users_CHECK_userEmail;
DROP TRIGGER BEFORE_UPDATE_users_CHECK_userEmail;



-- appStoreServerNotifications
-- appStoreServerNotifications
-- appStoreServerNotifications

ALTER TABLE `appStoreServerNotifications`
  DROP CONSTRAINT `CHECK_renewalInfoAutoRenewStatus`,
  DROP CONSTRAINT `CHECK_renewalInfoExpirationIntent`,
  DROP CONSTRAINT `CHECK_renewalInfoOfferType`,
  DROP CONSTRAINT `CHECK_renewalInfoPriceIncreaseStatus`,
  DROP CONSTRAINT `CHECK_transactionInfoOfferType`,
  DROP CONSTRAINT `CHECK_transactionInfoQuantity`,
  DROP CONSTRAINT `CHECK_transactionInfoRevocationReason`;

ALTER TABLE `appStoreServerNotifications`
  ADD CONSTRAINT `asns_CHECK_renewalInfoAutoRenewStatus`
    CHECK (`renewalInfoAutoRenewStatus` IS NULL OR (`renewalInfoAutoRenewStatus` >= 0 AND `renewalInfoAutoRenewStatus` <= 1)),
  ADD CONSTRAINT `asns_CHECK_renewalInfoExpirationIntent`
    CHECK (`renewalInfoExpirationIntent` IS NULL OR (`renewalInfoExpirationIntent` >= 1 AND `renewalInfoExpirationIntent` <= 4)),
  ADD CONSTRAINT `asns_CHECK_renewalInfoOfferType`
    CHECK (`renewalInfoOfferType` IS NULL OR (`renewalInfoOfferType` >= 1 AND `renewalInfoOfferType` <= 3)),
  ADD CONSTRAINT `asns_CHECK_renewalInfoPriceIncreaseStatus`
    CHECK (`renewalInfoPriceIncreaseStatus` IS NULL OR (`renewalInfoPriceIncreaseStatus` >= 0 AND `renewalInfoPriceIncreaseStatus` <= 1)),
  ADD CONSTRAINT `asns_CHECK_transactionInfoOfferType`
    CHECK (`transactionInfoOfferType` IS NULL OR (`transactionInfoOfferType` >= 1 AND `transactionInfoOfferType` <= 3)),
  ADD CONSTRAINT `asns_CHECK_transactionInfoQuantity`
    CHECK (`transactionInfoQuantity` IS NULL OR `transactionInfoQuantity` >= 1),
  ADD CONSTRAINT `asns_CHECK_transactionInfoRevocationReason`
    CHECK (`transactionInfoRevocationReason` IS NULL OR `transactionInfoRevocationReason` IN (0,1,2));
   
   
   
-- dogLogAttributeValue
-- dogLogAttributeValue
-- dogLogAttributeValue

ALTER TABLE `dogLogAttributeValue`
  DROP FOREIGN KEY `dlav_FK_logs`,
  DROP FOREIGN KEY `dlav_FK_attrType`,
  DROP FOREIGN KEY `dlav_FK_option_type`;

ALTER TABLE `dogLogAttributeValue`
  DROP INDEX `dlav_FK_logs`,
  DROP INDEX `dlav_FK_attrType`,
  DROP INDEX `dlav_FK_attrOption`;

ALTER TABLE `dogLogAttributeValue`
  ADD INDEX `dlav_IX_logUUID` (`logUUID`),
  ADD INDEX `dlav_IX_logAttributeTypeId` (`logAttributeTypeId`),
  ADD INDEX `dlav_IX_logAttributeOptionId_logAttributeTypeId` (`logAttributeOptionId`,`logAttributeTypeId`),

  ADD CONSTRAINT `dlav_FK_logUUID_dogLogs`
    FOREIGN KEY (`logUUID`) REFERENCES `dogLogs` (`logUUID`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `dlav_FK_logAttributeTypeId_logAttributeType`
    FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`)
    ON UPDATE CASCADE,
  ADD CONSTRAINT `dlav_FK_logAttrOptionId_logAttrTypeId_logAttrOption`
    FOREIGN KEY (`logAttributeOptionId`, `logAttributeTypeId`)
      REFERENCES `logAttributeOption` (`logAttributeOptionId`, `logAttributeTypeId`)
    ON UPDATE CASCADE;
    
   
   
  -- foreign key fixes
   -- fk
   -- fk
   
   ALTER TABLE `dogLogs`
  DROP FOREIGN KEY `dl_FK_logActionTypeId_logActionType`;
ALTER TABLE `dogLogs`
  ADD CONSTRAINT `dl_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`)
    REFERENCES `logActionType` (`logActionTypeId`)
    ON UPDATE CASCADE;
    
   
ALTER TABLE `dogReminderRecipient`
  DROP FOREIGN KEY `drr_FK_userId_users`;
ALTER TABLE `dogReminderRecipient`
  ADD CONSTRAINT `drr_FK_userId_familyMembers`
    FOREIGN KEY (`userId`) REFERENCES `familyMembers` (`userId`)
    ON DELETE CASCADE ON UPDATE CASCADE;
    
   
ALTER TABLE `dogReminders`
  DROP FOREIGN KEY `dr_FK_reminderActionTypeId_reminderActionType`;
ALTER TABLE `dogReminders`
  ADD CONSTRAINT `dr_FK_reminderActionTypeId_reminderActionType`
    FOREIGN KEY (`reminderActionTypeId`)
    REFERENCES `reminderActionType` (`reminderActionTypeId`)
    ON UPDATE CASCADE;
    

ALTER TABLE `dogTriggerLogReaction`
  DROP FOREIGN KEY `dtlr_FK_logActionTypeId_logActionType`;
ALTER TABLE `dogTriggerLogReaction`
  ADD CONSTRAINT `dtlr_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`)
    REFERENCES `logActionType` (`logActionTypeId`)
    ON UPDATE CASCADE;
    
   
ALTER TABLE `dogTriggerReminderResult`
  DROP FOREIGN KEY `dtrr_FK_reminderActionTypeId_reminderActionType`;
ALTER TABLE `dogTriggerReminderResult`
  ADD CONSTRAINT `dtrr_FK_reminderActionTypeId_reminderActionType`
    FOREIGN KEY (`reminderActionTypeId`)
    REFERENCES `reminderActionType` (`reminderActionTypeId`)
    ON UPDATE CASCADE;
    
   
ALTER TABLE `dogTriggers`
  DROP FOREIGN KEY `dt_FK_resultReminderActionTypeId_reminderActionType`;
  
 
 ALTER TABLE `logAttributeOption`
  DROP FOREIGN KEY `lao_FK_logAttributeTypeId_logAttributeType`;
ALTER TABLE `logAttributeOption`
  ADD CONSTRAINT `lao_FK_logAttributeTypeId_logAttributeType`
    FOREIGN KEY (`logAttributeTypeId`)
    REFERENCES `logAttributeType` (`logAttributeTypeId`)
    ON UPDATE CASCADE;
    
   
ALTER TABLE `mappingLogActionTypeLogAttributeType`
  DROP FOREIGN KEY `mlatlat_FK_logAttributeTypeId_logAttributeType`;
ALTER TABLE `mappingLogActionTypeLogAttributeType`
  ADD CONSTRAINT `mlatlat_FK_logAttributeTypeId_logAttributeType`
    FOREIGN KEY (`logAttributeTypeId`)
    REFERENCES `logAttributeType` (`logAttributeTypeId`)
    ON UPDATE CASCADE;
    
   
ALTER TABLE `mappingLogActionTypeLogUnitType`
  DROP FOREIGN KEY `mlatlut_FK_logActionTypeId_logActionType`,
  DROP FOREIGN KEY `mlatlut_FK_logUnitTypeId_logUnitType`;
ALTER TABLE `mappingLogActionTypeLogUnitType`
  ADD CONSTRAINT `mlatlut_FK_logActionTypeId_logActionType`
    FOREIGN KEY (`logActionTypeId`)
    REFERENCES `logActionType` (`logActionTypeId`)
    ON UPDATE CASCADE,
  ADD CONSTRAINT `mlatlut_FK_logUnitTypeId_logUnitType`
    FOREIGN KEY (`logUnitTypeId`)
    REFERENCES `logUnitType` (`logUnitTypeId`)
    ON UPDATE CASCADE;
    
ALTER TABLE `transactionLinks`
  DROP FOREIGN KEY `tl_FK_familyId_families`,
  DROP FOREIGN KEY `tl_FK_transactionId_transactions`,
  DROP FOREIGN KEY `tl_FK_userId_families`;
ALTER TABLE `transactionLinks`
  ADD CONSTRAINT `tl_FK_familyId_families`
    FOREIGN KEY (`familyId`) REFERENCES `families` (`familyId`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `tl_FK_transactionId_transactions`
    FOREIGN KEY (`transactionId`) REFERENCES `transactions` (`transactionId`)
    ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `tl_FK_userId_families`
    FOREIGN KEY (`userId`) REFERENCES `families` (`familyHeadUserId`)
    ON DELETE CASCADE ON UPDATE CASCADE;
    
   
   
    -- new indexes
    -- new indexes
 -- new indexes
   
 ALTER TABLE `dogs`
  ADD INDEX `d_IX_dogCreated` (`dogCreated`),
  ADD INDEX `d_IX_dogLastModified` (`dogLastModified`);

ALTER TABLE `dogLogs`
  ADD INDEX `dl_IX_logCreated` (`logCreated`),
  ADD INDEX `dl_IX_logLastModified` (`logLastModified`);

ALTER TABLE `dogReminders`
  ADD INDEX `dr_IX_reminderCreated` (`reminderCreated`),
  ADD INDEX `dr_IX_reminderLastModified` (`reminderLastModified`);

ALTER TABLE `dogTriggers`
  ADD INDEX `dt_IX_triggerCreated` (`triggerCreated`),
  ADD INDEX `dt_IX_triggerLastModified` (`triggerLastModified`);
 
 
 -- changes to sub
  -- changes to sub
  -- changes to sub
 
ALTER TABLE users CHANGE COLUMN userIdentifier appleSub varchar(64) DEFAULT NULL;
ALTER TABLE users CHANGE COLUMN sub googleSub char(21) DEFAULT NULL;

ALTER TABLE users
  DROP INDEX u_UN_userIdentifier,
  DROP INDEX u_UN_sub;
ALTER TABLE users
  ADD UNIQUE KEY u_UN_appleSub (appleSub),
  ADD UNIQUE KEY u_UN_googleSub (googleSub);
 
 
 
 -- num queries
  -- num queries
  -- num queries
 
 ALTER TABLE `previousRequests` ADD COLUMN IF NOT EXISTS `numberOfQueries` SMALLINT UNSIGNED NULL AFTER `responseBody`;
  
ALTER TABLE developmentHound.familyMembers DROP FOREIGN KEY fm_FK_familyId_families;
ALTER TABLE developmentHound.familyMembers ADD CONSTRAINT fm_FK_familyId_families FOREIGN KEY (familyId) REFERENCES developmentHound.families(familyId) ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE developmentHound.familyMembers DROP FOREIGN KEY fm_FK_userId_users;
ALTER TABLE developmentHound.familyMembers ADD CONSTRAINT fm_FK_userId_users FOREIGN KEY (userId) REFERENCES developmentHound.users(userId) ON DELETE CASCADE ON UPDATE CASCADE;


-- Update: only when a newer child timestamp exists
-- Update: only when a newer child timestamp exists
-- Update only when a newer child timestamp exists (no CTE)
UPDATE dogs d
JOIN (
  SELECT d.dogUUID,
         GREATEST(lm.max_log_ts, rm.max_reminder_ts, tm.max_trigger_ts) AS latest_child_ts
  FROM dogs d
  LEFT JOIN (
    SELECT dogUUID, MAX(COALESCE(logLastModified, logCreated)) AS max_log_ts
    FROM dogLogs
    GROUP BY dogUUID
  ) AS lm ON lm.dogUUID = d.dogUUID
  LEFT JOIN (
    SELECT dogUUID, MAX(COALESCE(reminderLastModified, reminderCreated)) AS max_reminder_ts
    FROM dogReminders
    GROUP BY dogUUID
  ) AS rm ON rm.dogUUID = d.dogUUID
  LEFT JOIN (
    SELECT dogUUID, MAX(COALESCE(triggerLastModified, triggerCreated)) AS max_trigger_ts
    FROM dogTriggers
    GROUP BY dogUUID
  ) AS tm ON tm.dogUUID = d.dogUUID
) AS c ON c.dogUUID = d.dogUUID
SET d.dogLastModified = c.latest_child_ts
WHERE d.dogIsDeleted = 0
  AND c.latest_child_ts IS NOT NULL
  AND (d.dogLastModified IS NULL OR c.latest_child_ts > d.dogLastModified);
 
 
 
 -- logAttributeType
UPDATE logAttributeType
SET readableValue = 'Outcome'
WHERE internalValue = 'trainingOutcome';

-- userConfigurationIs24HourTime

ALTER TABLE `userConfiguration`
  ADD COLUMN `userConfigurationIs24HourTime` TINYINT(1) NOT NULL DEFAULT 0
    AFTER `userConfigurationSilentModeEndMinute`;
ALTER TABLE `userConfiguration`
  MODIFY COLUMN `userConfigurationIs24HourTime` TINYINT(1) NOT NULL;



