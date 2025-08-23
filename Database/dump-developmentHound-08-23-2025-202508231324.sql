/*M!999999\- enable the sandbox mode */ 
-- MariaDB dump 10.19-11.7.2-MariaDB, for osx10.19 (arm64)
--
-- Host: developmenthound.czbmbrfbsczi.us-east-2.rds.amazonaws.com    Database: developmentHound
-- ------------------------------------------------------
-- Server version	10.6.20-MariaDB-log

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*M!100616 SET @OLD_NOTE_VERBOSITY=@@NOTE_VERBOSITY, NOTE_VERBOSITY=0 */;

--
-- Table structure for table `appStoreServerNotifications`
--

DROP TABLE IF EXISTS `appStoreServerNotifications`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `appStoreServerNotifications` (
  `notificationType` varchar(100) DEFAULT NULL COMMENT 'The in-app purchase event for which the App Store sent this version 2 notification.',
  `subtype` varchar(100) DEFAULT NULL COMMENT 'Additional information that identifies the notification event, or an empty string. The subtype applies only to select version 2 notifications.',
  `notificationUUID` char(36) NOT NULL COMMENT 'A unique identifier for the notification. Use this value to identify a duplicate notification.',
  `version` varchar(3) DEFAULT NULL COMMENT 'A string that indicates the App Store Server Notification version number.',
  `signedDate` datetime(3) DEFAULT NULL COMMENT 'The UNIX time, in milliseconds, that the App Store signed the JSON Web Signature data.',
  `dataAppAppleId` varchar(100) DEFAULT NULL COMMENT 'The unique identifier of the app that the notification applies to. This property is available for apps that are downloaded from the App Store; it isn’t present in the sandbox environment.',
  `dataBundleId` varchar(100) DEFAULT NULL,
  `dataBundleVersion` smallint(5) unsigned DEFAULT NULL COMMENT 'The version of the build that identifies an iteration of the bundle.',
  `dataEnvironment` enum('Sandbox','Production') DEFAULT NULL COMMENT 'The server environment that the notification applies to, either sandbox or production.',
  `dataStatus` tinyint(3) unsigned DEFAULT NULL COMMENT 'The status of an auto-renewable subscription as of the signedDate in the responseBodyV2DecodedPayload. This field appears only for notifications sent for auto-renewable subscriptions.',
  `renewalInfoAutoRenewProductId` varchar(100) DEFAULT NULL,
  `renewalInfoAutoRenewStatus` tinyint(3) unsigned DEFAULT NULL COMMENT 'The renewal status for an auto-renewable subscription.',
  `renewalInfoEnvironment` enum('Sandbox','Production') DEFAULT NULL COMMENT 'The server environment, either sandbox or production.',
  `renewalInfoExpirationIntent` tinyint(3) unsigned DEFAULT NULL COMMENT 'The reason a subscription expired.',
  `renewalInfoGracePeriodExpiresDate` datetime(3) DEFAULT NULL COMMENT 'The time when the billing grace period for subscription renewals expires.',
  `renewalInfoIsInBillingRetryPeriod` tinyint(1) DEFAULT NULL COMMENT 'The Boolean value that indicates whether the App Store is attempting to automatically renew an expired subscription.',
  `renewalInfoOfferIdentifier` varchar(100) DEFAULT NULL COMMENT 'The offer code or the promotional offer identifier.',
  `renewalInfoOfferType` tinyint(3) unsigned DEFAULT NULL COMMENT 'The type of subscription offer.',
  `renewalInfoOriginalTransactionId` bigint(20) unsigned DEFAULT NULL COMMENT 'The original transaction identifier of a purchase.',
  `renewalInfoPriceIncreaseStatus` tinyint(3) unsigned DEFAULT NULL COMMENT 'The status that indicates whether the auto-renewable subscription is subject to a price increase.',
  `renewalInfoProductId` varchar(100) DEFAULT NULL,
  `renewalInfoRecentSubscriptionStartDate` datetime(3) DEFAULT NULL COMMENT 'The earliest start date of an auto-renewable subscription in a series of subscription purchases that ignores all lapses of paid service that are 60 days or less.',
  `renewalInfoRenewalDate` datetime(3) DEFAULT NULL COMMENT '// The UNIX time, in milliseconds, that the most recent auto-renewable subscription purchase expires.',
  `renewalInfoSignedDate` datetime(3) DEFAULT NULL COMMENT 'The UNIX time, in milliseconds, that the App Store signed the JSON Web Signature data.',
  `transactionInfoAppAccountToken` char(36) DEFAULT NULL COMMENT 'A UUID that associates the transaction with a user on your own service. If your app doesn’t provide an appAccountToken, this string is empty. For more information, see appAccountToken(_:).',
  `transactionInfoBundleId` varchar(100) DEFAULT NULL,
  `transactionInfoEnvironment` enum('Sandbox','Production') DEFAULT NULL COMMENT 'The server environment, either sandbox or production.',
  `transactionInfoExpiresDate` datetime(3) DEFAULT NULL COMMENT 'The UNIX time, in milliseconds, the subscription expires or renews.',
  `transactionInfoInAppOwnershipType` varchar(32) DEFAULT NULL,
  `transactionInfoIsUpgraded` tinyint(1) DEFAULT NULL COMMENT 'A Boolean value that indicates whether the user upgraded to another subscription.',
  `transactionInfoOfferIdentifier` varchar(100) DEFAULT NULL COMMENT 'The identifier that contains the promo code or the promotional offer identifier.',
  `transactionInfoOfferType` tinyint(3) unsigned DEFAULT NULL COMMENT 'A value that represents the promotional offer type.',
  `transactionInfoOriginalPurchaseDate` datetime(3) DEFAULT NULL COMMENT 'The UNIX time, in milliseconds, that represents the purchase date of the original transaction identifier.',
  `transactionInfoOriginalTransactionId` bigint(20) unsigned DEFAULT NULL COMMENT 'The transaction identifier of the original purchase.',
  `transactionInfoProductId` varchar(100) DEFAULT NULL,
  `transactionInfoPurchaseDate` datetime(3) DEFAULT NULL COMMENT 'The UNIX time, in milliseconds, that the App Store charged the user’s account for a purchase, restored product, subscription, or subscription renewal after a lapse.',
  `transactionInfoQuantity` tinyint(3) unsigned DEFAULT NULL COMMENT 'The number of consumable products the user purchased.',
  `transactionInfoRevocationDate` datetime(3) DEFAULT NULL COMMENT 'The UNIX time, in milliseconds, that the App Store refunded the transaction or revoked it from Family Sharing.',
  `transactionInfoRevocationReason` tinyint(3) unsigned DEFAULT NULL COMMENT 'The reason that the App Store refunded the transaction or revoked it from Family Sharing.',
  `transactionInfoSignedDate` datetime(3) DEFAULT NULL COMMENT 'The UNIX time, in milliseconds, that the App Store signed the JSON Web Signature (JWS) data.',
  `transactionInfoSubscriptionGroupIdentifier` int(10) unsigned DEFAULT NULL COMMENT 'The identifier of the subscription group the subscription belongs to.',
  `transactionInfoTransactionId` bigint(20) unsigned DEFAULT NULL COMMENT 'The unique identifier of the transaction.',
  `transactionInfoType` varchar(32) DEFAULT NULL,
  `transactionInfoWebOrderLineItemId` bigint(20) unsigned DEFAULT NULL COMMENT 'The unique identifier of subscription purchase events across devices, including subscription renewals.',
  PRIMARY KEY (`notificationUUID`),
  CONSTRAINT `CHECK_renewalInfoAutoRenewStatus` CHECK (`renewalInfoAutoRenewStatus` is null or `renewalInfoAutoRenewStatus` >= 0 and `renewalInfoAutoRenewStatus` <= 1),
  CONSTRAINT `CHECK_renewalInfoExpirationIntent` CHECK (`renewalInfoExpirationIntent` is null or `renewalInfoExpirationIntent` >= 1 and `renewalInfoExpirationIntent` <= 4),
  CONSTRAINT `CHECK_renewalInfoOfferType` CHECK (`renewalInfoOfferType` is null or `renewalInfoOfferType` >= 1 and `renewalInfoOfferType` <= 3),
  CONSTRAINT `CHECK_renewalInfoPriceIncreaseStatus` CHECK (`renewalInfoPriceIncreaseStatus` is null or `renewalInfoPriceIncreaseStatus` >= 0 and `renewalInfoPriceIncreaseStatus` <= 1),
  CONSTRAINT `CHECK_transactionInfoOfferType` CHECK (`transactionInfoOfferType` is null or `transactionInfoOfferType` >= 1 and `transactionInfoOfferType` <= 3),
  CONSTRAINT `CHECK_transactionInfoQuantity` CHECK (`transactionInfoQuantity` is null or `transactionInfoQuantity` >= 1),
  CONSTRAINT `CHECK_transactionInfoRevocationReason` CHECK (`transactionInfoRevocationReason` is null or `transactionInfoRevocationReason` in (0,1,2))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dogLogAttributeValue`
--

DROP TABLE IF EXISTS `dogLogAttributeValue`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogLogAttributeValue` (
  `attributeValueId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logUUID` char(36) NOT NULL,
  `logAttributeTypeId` bigint(20) unsigned NOT NULL,
  `valueType` enum('option','text','number','boolean','datetime') NOT NULL,
  `logAttributeOptionId` bigint(20) unsigned DEFAULT NULL,
  `valueText` varchar(500) DEFAULT NULL,
  `valueNumber` double DEFAULT NULL,
  `valueBoolean` tinyint(1) DEFAULT NULL,
  `valueDateTime` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`attributeValueId`),
  KEY `dlav_FK_logs` (`logUUID`),
  KEY `dlav_FK_attrType` (`logAttributeTypeId`),
  KEY `dlav_FK_attrOption` (`logAttributeOptionId`,`logAttributeTypeId`),
  CONSTRAINT `dlav_FK_attrType` FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`) ON UPDATE CASCADE,
  CONSTRAINT `dlav_FK_logs` FOREIGN KEY (`logUUID`) REFERENCES `dogLogs` (`logUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dlav_FK_option_type` FOREIGN KEY (`logAttributeOptionId`, `logAttributeTypeId`) REFERENCES `logAttributeOption` (`logAttributeOptionId`, `logAttributeTypeId`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER `BEFORE_INSERT_dlav_VALIDATE`
BEFORE INSERT ON `dogLogAttributeValue`
FOR EACH ROW
BEGIN
  DECLARE attrVT VARCHAR(16);

  -- Attribute type must exist and match
  SELECT valueType INTO attrVT
  FROM logAttributeType
  WHERE logAttributeTypeId = NEW.logAttributeTypeId;

  IF attrVT IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown logAttributeTypeId';
  END IF;
  IF NEW.valueType <> attrVT THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Value type does not match attribute type';
  END IF;

  -- Exactly one correctly-typed value
  IF NEW.valueType = 'option' THEN
    IF NEW.logAttributeOptionId IS NULL
       OR NEW.valueText IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For option, only logAttributeOptionId must be set';
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM logAttributeOption
      WHERE logAttributeOptionId = NEW.logAttributeOptionId
        AND logAttributeTypeId = NEW.logAttributeTypeId
    ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Option does not belong to the attribute type';
    END IF;
  ELSEIF NEW.valueType = 'text' THEN
    IF NEW.valueText IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For text, only valueText must be set';
    END IF;
  ELSEIF NEW.valueType = 'number' THEN
    IF NEW.valueNumber IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For number, only valueNumber must be set';
    END IF;
  ELSEIF NEW.valueType = 'boolean' THEN
    IF NEW.valueBoolean IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For boolean, only valueBoolean must be set';
    END IF;
  ELSEIF NEW.valueType = 'datetime' THEN
    IF NEW.valueDateTime IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueBoolean IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For datetime, only valueDateTime must be set';
    END IF;
  END IF;

  -- Attribute must be allowed for the log's action type
  IF NOT EXISTS (
    SELECT 1
      FROM dogLogs dl
      JOIN mappingLogActionTypeLogAttributeType m
        ON m.logActionTypeId = dl.logActionTypeId
     WHERE dl.logUUID = NEW.logUUID
       AND m.logAttributeTypeId = NEW.logAttributeTypeId
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attribute not allowed for this log action';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER `BEFORE_UPDATE_dlav_VALIDATE`
BEFORE UPDATE ON `dogLogAttributeValue`
FOR EACH ROW
BEGIN
  DECLARE attrVT VARCHAR(16);

  SELECT valueType INTO attrVT
  FROM logAttributeType
  WHERE logAttributeTypeId = NEW.logAttributeTypeId;

  IF attrVT IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown logAttributeTypeId';
  END IF;
  IF NEW.valueType <> attrVT THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Value type does not match attribute type';
  END IF;

  IF NEW.valueType = 'option' THEN
    IF NEW.logAttributeOptionId IS NULL
       OR NEW.valueText IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For option, only logAttributeOptionId must be set';
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM logAttributeOption
      WHERE logAttributeOptionId = NEW.logAttributeOptionId
        AND logAttributeTypeId = NEW.logAttributeTypeId
    ) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Option does not belong to the attribute type';
    END IF;
  ELSEIF NEW.valueType = 'text' THEN
    IF NEW.valueText IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueNumber IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For text, only valueText must be set';
    END IF;
  ELSEIF NEW.valueType = 'number' THEN
    IF NEW.valueNumber IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueBoolean IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For number, only valueNumber must be set';
    END IF;
  ELSEIF NEW.valueType = 'boolean' THEN
    IF NEW.valueBoolean IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueDateTime IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For boolean, only valueBoolean must be set';
    END IF;
  ELSEIF NEW.valueType = 'datetime' THEN
    IF NEW.valueDateTime IS NULL
       OR NEW.logAttributeOptionId IS NOT NULL OR NEW.valueText IS NOT NULL
       OR NEW.valueNumber IS NOT NULL OR NEW.valueBoolean IS NOT NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'For datetime, only valueDateTime must be set';
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1
      FROM dogLogs dl
      JOIN mappingLogActionTypeLogAttributeType m
        ON m.logActionTypeId = dl.logActionTypeId
     WHERE dl.logUUID = NEW.logUUID
       AND m.logAttributeTypeId = NEW.logAttributeTypeId
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Attribute not allowed for this log action';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `dogLogLike`
--

DROP TABLE IF EXISTS `dogLogLike`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogLogLike` (
  `logLikeId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logUUID` char(36) NOT NULL,
  `userId` char(64) NOT NULL,
  `likeCreated` datetime(3) NOT NULL,
  PRIMARY KEY (`logLikeId`),
  UNIQUE KEY `UNIQUE_logUUID_userId` (`logUUID`,`userId`),
  UNIQUE KEY `UQ_dogLogLike_log_user` (`logUUID`,`userId`),
  KEY `INDEX_logUUID` (`logUUID`),
  KEY `IX_dogLogLike_userId` (`userId`),
  CONSTRAINT `dll_FK_log` FOREIGN KEY (`logUUID`) REFERENCES `dogLogs` (`logUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dll_FK_logs` FOREIGN KEY (`logUUID`) REFERENCES `dogLogs` (`logUUID`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=151 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dogLogs`
--

DROP TABLE IF EXISTS `dogLogs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogLogs` (
  `logId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logUUID` char(36) NOT NULL,
  `dogUUID` char(36) NOT NULL,
  `logStartDate` datetime(3) NOT NULL,
  `logEndDate` datetime(3) DEFAULT NULL,
  `logNote` varchar(500) NOT NULL,
  `logCreated` datetime(3) NOT NULL,
  `logCreatedBy` char(64) NOT NULL,
  `logLastModified` datetime(3) DEFAULT NULL,
  `logLastModifiedBy` char(64) DEFAULT NULL,
  `logActionTypeId` bigint(20) unsigned NOT NULL,
  `logCustomActionName` varchar(32) NOT NULL,
  `logUnitTypeId` bigint(20) unsigned DEFAULT NULL,
  `logNumberOfLogUnits` double DEFAULT NULL,
  `logIsDeleted` tinyint(1) NOT NULL,
  `logCreatedByReminderUUID` char(36) DEFAULT NULL,
  PRIMARY KEY (`logId`),
  UNIQUE KEY `dl_UN_logUUID` (`logUUID`),
  KEY `dl_FK_dogs` (`dogUUID`),
  KEY `dl_FK_logActionType` (`logActionTypeId`),
  KEY `dl_FK_logUnitType` (`logUnitTypeId`),
  KEY `dl_FK_createdByReminder` (`logCreatedByReminderUUID`),
  CONSTRAINT `dl_FK_dogs` FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dl_FK_logActionType` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dl_FK_logUnitType` FOREIGN KEY (`logUnitTypeId`) REFERENCES `logUnitType` (`logUnitTypeId`) ON UPDATE CASCADE,
  CONSTRAINT `dl_CHECK_flags` CHECK (`logIsDeleted` in (0,1)),
  CONSTRAINT `dl_CHECK_units` CHECK (`logNumberOfLogUnits` is null or `logNumberOfLogUnits` >= 0),
  CONSTRAINT `dl_CHECK_dates` CHECK (`logEndDate` is null or `logStartDate` is null or `logEndDate` >= `logStartDate`)
) ENGINE=InnoDB AUTO_INCREMENT=1131 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_INSERT_dogLogs_CHECK_dogIsDeleted
	BEFORE INSERT
	ON dogLogs FOR EACH ROW
BEGIN
	IF EXISTS (SELECT 1 FROM dogs WHERE dogUUID = NEW.dogUUID AND dogIsDeleted = 1) THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to insert log to dog marked as deleted';
	END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_dogLogs_CHECK_logIsDeleted
BEFORE UPDATE ON dogLogs
FOR EACH ROW
BEGIN
  IF OLD.logIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update log marked as deleted';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;

--
-- Table structure for table `dogReminderRecipient`
--

DROP TABLE IF EXISTS `dogReminderRecipient`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogReminderRecipient` (
  `recipientId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `reminderUUID` char(36) NOT NULL,
  `userId` char(64) NOT NULL,
  PRIMARY KEY (`recipientId`),
  UNIQUE KEY `drr_UN_reminderUUID_userId` (`reminderUUID`,`userId`),
  KEY `drr_FK_users` (`userId`),
  CONSTRAINT `drr_FK_dogReminders` FOREIGN KEY (`reminderUUID`) REFERENCES `dogReminders` (`reminderUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `drr_FK_users` FOREIGN KEY (`userId`) REFERENCES `users` (`userId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=115 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dogReminders`
--

DROP TABLE IF EXISTS `dogReminders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogReminders` (
  `reminderId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `reminderUUID` char(36) NOT NULL,
  `dogUUID` char(36) NOT NULL,
  `reminderActionTypeId` bigint(20) unsigned DEFAULT NULL,
  `reminderCustomActionName` varchar(32) NOT NULL,
  `reminderType` enum('countdown','weekly','monthly','oneTime') NOT NULL,
  `reminderIsTriggerResult` tinyint(1) NOT NULL,
  `reminderIsEnabled` tinyint(1) NOT NULL,
  `reminderExecutionBasis` datetime(3) NOT NULL,
  `reminderExecutionDate` datetime(3) DEFAULT NULL,
  `reminderCreated` datetime(3) NOT NULL,
  `reminderCreatedBy` char(64) NOT NULL,
  `reminderLastModified` datetime(3) DEFAULT NULL,
  `reminderLastModifiedBy` char(64) DEFAULT NULL,
  `reminderIsDeleted` tinyint(1) NOT NULL DEFAULT 0,
  `snoozeExecutionInterval` mediumint(8) unsigned DEFAULT NULL,
  `countdownExecutionInterval` mediumint(8) unsigned NOT NULL,
  `weeklyZonedHour` tinyint(3) unsigned NOT NULL,
  `weeklyZonedMinute` tinyint(3) unsigned NOT NULL,
  `weeklyZonedSunday` tinyint(1) NOT NULL,
  `weeklyZonedMonday` tinyint(1) NOT NULL,
  `weeklyZonedTuesday` tinyint(1) NOT NULL,
  `weeklyZonedWednesday` tinyint(1) NOT NULL,
  `weeklyZonedThursday` tinyint(1) NOT NULL,
  `weeklyZonedFriday` tinyint(1) NOT NULL,
  `weeklyZonedSaturday` tinyint(1) NOT NULL,
  `weeklySkippedDate` datetime(3) DEFAULT NULL,
  `monthlyZonedDay` tinyint(3) unsigned NOT NULL,
  `monthlyZonedHour` tinyint(3) unsigned NOT NULL,
  `monthlyZonedMinute` tinyint(3) unsigned NOT NULL,
  `monthlySkippedDate` datetime(3) DEFAULT NULL,
  `oneTimeDate` datetime(3) NOT NULL,
  `reminderTimeZone` varchar(100) NOT NULL,
  PRIMARY KEY (`reminderId`),
  UNIQUE KEY `dr_UN_reminderUUID` (`reminderUUID`),
  KEY `dr_FK_dogs` (`dogUUID`),
  KEY `dr_FK_reminderActionType` (`reminderActionTypeId`),
  CONSTRAINT `dr_FK_dogs` FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dr_FK_reminderActionType` FOREIGN KEY (`reminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dr_CHECK_weeklyZoned` CHECK (`weeklyZonedHour` >= 0 and `weeklyZonedHour` <= 23 and `weeklyZonedMinute` >= 0 and `weeklyZonedMinute` <= 59 and (`weeklyZonedSunday` = 1 or `weeklyZonedMonday` = 1 or `weeklyZonedTuesday` = 1 or `weeklyZonedWednesday` = 1 or `weeklyZonedThursday` = 1 or `weeklyZonedFriday` = 1 or `weeklyZonedSaturday` = 1)),
  CONSTRAINT `dr_CHECK_monthlyZoned` CHECK (`monthlyZonedHour` between 0 and 23 and `monthlyZonedMinute` between 0 and 59 and `monthlyZonedDay` between 1 and 31)
) ENGINE=InnoDB AUTO_INCREMENT=247 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_INSERT_dogReminders_CHECK_dogIsDeleted
	BEFORE INSERT
	ON dogReminders FOR EACH ROW
BEGIN
	IF EXISTS (SELECT 1 FROM dogs WHERE dogUUID = NEW.dogUUID AND dogIsDeleted = 1) THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to insert reminder to dog marked as deleted';
	END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_dogReminders_CHECK_reminderIsDeleted
BEFORE UPDATE ON dogReminders
FOR EACH ROW
BEGIN
  IF OLD.reminderIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update reminder marked as deleted';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;

--
-- Table structure for table `dogTriggerActivation`
--

DROP TABLE IF EXISTS `dogTriggerActivation`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogTriggerActivation` (
  `activationId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `triggerUUID` char(36) NOT NULL,
  `activationDate` datetime(3) NOT NULL,
  PRIMARY KEY (`activationId`),
  UNIQUE KEY `dta_UN_triggerUUID_activationDate` (`triggerUUID`,`activationDate`),
  KEY `INDEX_triggerUUID` (`triggerUUID`),
  CONSTRAINT `dta_FK_dogTriggers` FOREIGN KEY (`triggerUUID`) REFERENCES `dogTriggers` (`triggerUUID`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=39 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dogTriggerLogReaction`
--

DROP TABLE IF EXISTS `dogTriggerLogReaction`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogTriggerLogReaction` (
  `reactionId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `triggerUUID` char(36) NOT NULL,
  `logActionTypeId` bigint(20) unsigned NOT NULL,
  `logCustomActionName` varchar(32) NOT NULL,
  PRIMARY KEY (`reactionId`),
  UNIQUE KEY `dtlr_UN_triggerUUID_logActionTypeId_logCustomActionName` (`triggerUUID`,`logActionTypeId`,`logCustomActionName`),
  KEY `dtlr_FK_logActionType` (`logActionTypeId`),
  CONSTRAINT `dtlr_FK_dogTriggers` FOREIGN KEY (`triggerUUID`) REFERENCES `dogTriggers` (`triggerUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dtlr_FK_logActionType` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=22 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dogTriggerReminderResult`
--

DROP TABLE IF EXISTS `dogTriggerReminderResult`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogTriggerReminderResult` (
  `reactionId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `triggerUUID` char(36) NOT NULL,
  `reminderActionTypeId` bigint(20) unsigned NOT NULL,
  `reminderCustomActionName` varchar(32) NOT NULL,
  PRIMARY KEY (`reactionId`),
  UNIQUE KEY `dtrr_UN_tUUID_rActionTypeId_rCustomActionName` (`triggerUUID`,`reminderActionTypeId`,`reminderCustomActionName`),
  KEY `dtrr_FK_reminderActionType` (`reminderActionTypeId`),
  CONSTRAINT `dtrr_FK_dogTriggers` FOREIGN KEY (`triggerUUID`) REFERENCES `dogTriggers` (`triggerUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dtrr_FK_reminderActionType` FOREIGN KEY (`reminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `dogTriggers`
--

DROP TABLE IF EXISTS `dogTriggers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogTriggers` (
  `triggerId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `triggerUUID` char(36) NOT NULL,
  `dogUUID` char(36) NOT NULL,
  `resultReminderActionTypeId` bigint(20) unsigned DEFAULT NULL,
  `triggerType` enum('timeDelay','fixedTime') NOT NULL,
  `triggerTimeDelay` double NOT NULL,
  `triggerFixedTimeType` enum('day','week','month') NOT NULL,
  `triggerFixedTimeTypeAmount` tinyint(3) unsigned NOT NULL,
  `triggerFixedTimeHour` tinyint(3) unsigned NOT NULL,
  `triggerFixedTimeMinute` tinyint(3) unsigned NOT NULL,
  `triggerCreated` datetime(3) NOT NULL,
  `triggerCreatedBy` char(64) NOT NULL,
  `triggerLastModified` datetime(3) DEFAULT NULL,
  `triggerLastModifiedBy` char(64) DEFAULT NULL,
  `triggerIsDeleted` tinyint(1) NOT NULL DEFAULT 0,
  `triggerManualCondition` tinyint(1) NOT NULL,
  `triggerAlarmCreatedCondition` tinyint(1) NOT NULL,
  PRIMARY KEY (`triggerId`),
  UNIQUE KEY `dt_UN_triggerUUID` (`triggerUUID`),
  KEY `dt_FK_reminderActionType` (`resultReminderActionTypeId`),
  KEY `IX_dt_createdBy` (`triggerCreatedBy`),
  KEY `IX_dt_lastModifiedBy` (`triggerLastModifiedBy`),
  KEY `dt_FK_dog` (`dogUUID`),
  CONSTRAINT `dt_FK_dog` FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dt_FK_dogs` FOREIGN KEY (`dogUUID`) REFERENCES `dogs` (`dogUUID`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `dt_FK_reminderActionType` FOREIGN KEY (`resultReminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `CHECK_timeDelay` CHECK (`triggerTimeDelay` > 0),
  CONSTRAINT `CHECK_fixedTime` CHECK (`triggerFixedTimeHour` >= 0 and `triggerFixedTimeHour` <= 23 and `triggerFixedTimeMinute` >= 0 and `triggerFixedTimeMinute` <= 59 and `triggerFixedTimeTypeAmount` >= 0)
) ENGINE=InnoDB AUTO_INCREMENT=20 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_INSERT_dogTriggers_CHECK_dogIsDeleted
	BEFORE INSERT
	ON dogTriggers FOR EACH ROW
BEGIN
	IF EXISTS (SELECT 1 FROM dogs WHERE dogUUID = NEW.dogUUID AND dogIsDeleted = 1) THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to insert trigger to dog marked as deleted';
	END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_dogTriggers_CHECK_triggerIsDeleted
BEFORE UPDATE ON dogTriggers
FOR EACH ROW
BEGIN
  IF OLD.triggerIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update trigger marked as deleted';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;

--
-- Table structure for table `dogs`
--

DROP TABLE IF EXISTS `dogs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogs` (
  `dogId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `dogUUID` char(36) NOT NULL,
  `familyId` char(64) NOT NULL,
  `dogName` varchar(32) NOT NULL,
  `dogCreated` datetime(3) NOT NULL,
  `dogCreatedBy` char(64) NOT NULL,
  `dogLastModified` datetime(3) DEFAULT NULL,
  `dogLastModifiedBy` char(64) DEFAULT NULL,
  `dogIsDeleted` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`dogId`),
  UNIQUE KEY `dogs_UN_dogUUID` (`dogUUID`),
  KEY `INDEX_familyId` (`familyId`),
  CONSTRAINT `d_FK_families` FOREIGN KEY (`familyId`) REFERENCES `families` (`familyId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=60 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_dogs_CHECK_dogIsDeleted
BEFORE UPDATE ON dogs
FOR EACH ROW
BEGIN
  IF OLD.dogIsDeleted = 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update dog marked as deleted';
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;

--
-- Table structure for table `families`
--

DROP TABLE IF EXISTS `families`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `families` (
  `familyId` char(64) NOT NULL,
  `familyHeadUserId` char(64) NOT NULL COMMENT 'familyHead userId',
  `familyCode` char(8) NOT NULL,
  `familyAccountCreationDate` datetime(3) NOT NULL,
  PRIMARY KEY (`familyId`),
  UNIQUE KEY `UN_familyCode` (`familyCode`,`familyHeadUserId`),
  KEY `f_FK_users` (`familyHeadUserId`),
  CONSTRAINT `f_FK_users` FOREIGN KEY (`familyHeadUserId`) REFERENCES `users` (`userId`),
  CONSTRAINT `CHECK_familyCode` CHECK (`familyCode` regexp '^[[:upper:][:digit:]]{8}' = 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `familyMembers`
--

DROP TABLE IF EXISTS `familyMembers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `familyMembers` (
  `familyId` char(64) NOT NULL,
  `userId` char(64) NOT NULL,
  `familyMemberJoinDate` datetime(3) NOT NULL,
  PRIMARY KEY (`userId`),
  KEY `INDEX_familyId` (`familyId`),
  CONSTRAINT `fm_FK_families` FOREIGN KEY (`familyId`) REFERENCES `families` (`familyId`),
  CONSTRAINT `fm_FK_users` FOREIGN KEY (`userId`) REFERENCES `users` (`userId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `logActionType`
--

DROP TABLE IF EXISTS `logActionType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `logActionType` (
  `logActionTypeId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `internalValue` varchar(32) NOT NULL,
  `readableValue` varchar(32) NOT NULL,
  `emoji` varchar(32) NOT NULL,
  `sortOrder` smallint(5) unsigned NOT NULL,
  `isDefault` tinyint(1) NOT NULL DEFAULT 0,
  `allowsCustom` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`logActionTypeId`),
  UNIQUE KEY `logActionTypes_UN_sortOrder` (`sortOrder`),
  UNIQUE KEY `logActionTypes_UN_internalValue` (`internalValue`)
) ENGINE=InnoDB AUTO_INCREMENT=22 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_INSERT_lat_CHECK_isDefault
BEFORE INSERT ON logActionType
FOR EACH ROW
BEGIN
  IF NEW.isDefault = 1 THEN
    IF (SELECT COUNT(*) FROM logActionType WHERE isDefault = 1) > 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only one default row allowed';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_lat_CHECK_isDefault
BEFORE UPDATE ON logActionType
FOR EACH ROW
BEGIN
  IF OLD.isDefault = 0 AND NEW.isDefault = 1 THEN
    IF (SELECT COUNT(*) FROM logActionType
         WHERE isDefault = 1 AND logActionTypeId <> OLD.logActionTypeId) > 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only one default row allowed';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;

--
-- Table structure for table `logAttributeOption`
--

DROP TABLE IF EXISTS `logAttributeOption`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `logAttributeOption` (
  `logAttributeOptionId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logAttributeTypeId` bigint(20) unsigned NOT NULL,
  `internalValue` varchar(64) NOT NULL,
  `readableValue` varchar(100) NOT NULL,
  `sortOrder` smallint(5) unsigned NOT NULL,
  PRIMARY KEY (`logAttributeOptionId`),
  UNIQUE KEY `lao_UN_type_internal` (`logAttributeTypeId`,`internalValue`),
  UNIQUE KEY `lao_UN_type_sortOrder` (`logAttributeTypeId`,`sortOrder`),
  UNIQUE KEY `lao_UN_id_type` (`logAttributeOptionId`,`logAttributeTypeId`),
  KEY `lao_FK_type` (`logAttributeTypeId`),
  CONSTRAINT `lao_FK_type` FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=87 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `logAttributeType`
--

DROP TABLE IF EXISTS `logAttributeType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `logAttributeType` (
  `logAttributeTypeId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `internalValue` varchar(32) NOT NULL,
  `readableValue` varchar(100) NOT NULL,
  `valueType` enum('option','text','number','boolean','datetime') NOT NULL DEFAULT 'option',
  `sortOrder` smallint(5) unsigned NOT NULL,
  PRIMARY KEY (`logAttributeTypeId`),
  UNIQUE KEY `latt_UN_internalValue` (`internalValue`),
  UNIQUE KEY `latt_UN_sortOrder` (`sortOrder`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `logUnitType`
--

DROP TABLE IF EXISTS `logUnitType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `logUnitType` (
  `logUnitTypeId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `unitSymbol` varchar(100) NOT NULL,
  `readableValue` varchar(100) NOT NULL,
  `isImperial` tinyint(1) NOT NULL,
  `isMetric` tinyint(1) NOT NULL,
  `isUnitMass` tinyint(1) NOT NULL,
  `isUnitVolume` tinyint(1) NOT NULL,
  `isUnitLength` tinyint(1) NOT NULL,
  `sortOrder` smallint(5) unsigned NOT NULL,
  PRIMARY KEY (`logUnitTypeId`),
  UNIQUE KEY `lut_UN_readableValue` (`readableValue`),
  UNIQUE KEY `lut_UN_unitSymbol` (`unitSymbol`),
  UNIQUE KEY `lut_UN_sortOrder` (`sortOrder`),
  CONSTRAINT `lut_CHECK_oneDimensionOnly` CHECK (`isUnitMass` + `isUnitVolume` + `isUnitLength` <= 1),
  CONSTRAINT `lut_CHECK_atLeastOneMeasurementSystem` CHECK (`isImperial` + `isMetric` >= 1)
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `mappingLogActionTypeLogAttributeType`
--

DROP TABLE IF EXISTS `mappingLogActionTypeLogAttributeType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `mappingLogActionTypeLogAttributeType` (
  `mappingId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logActionTypeId` bigint(20) unsigned NOT NULL,
  `logAttributeTypeId` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`mappingId`),
  UNIQUE KEY `mlatlat_UN_action_attribute` (`logActionTypeId`,`logAttributeTypeId`),
  KEY `mlatlat_FK_attrType` (`logAttributeTypeId`),
  CONSTRAINT `mlatlat_FK_actionType` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON UPDATE CASCADE,
  CONSTRAINT `mlatlat_FK_attrType` FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `mappingLogActionTypeLogUnitType`
--

DROP TABLE IF EXISTS `mappingLogActionTypeLogUnitType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `mappingLogActionTypeLogUnitType` (
  `mappingId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logActionTypeId` bigint(20) unsigned NOT NULL,
  `logUnitTypeId` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`mappingId`),
  UNIQUE KEY `mlatlut_UN_logActionTypeId_logUnitTypeId` (`logActionTypeId`,`logUnitTypeId`),
  KEY `mlatlut_FK_logUnitType` (`logUnitTypeId`),
  CONSTRAINT `mlatlut_FK_logActionType` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`),
  CONSTRAINT `mlatlut_FK_logUnitType` FOREIGN KEY (`logUnitTypeId`) REFERENCES `logUnitType` (`logUnitTypeId`)
) ENGINE=InnoDB AUTO_INCREMENT=40 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `mappingLogActionTypeReminderActionType`
--

DROP TABLE IF EXISTS `mappingLogActionTypeReminderActionType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `mappingLogActionTypeReminderActionType` (
  `mappingId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logActionTypeId` bigint(20) unsigned NOT NULL,
  `reminderActionTypeId` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`mappingId`),
  UNIQUE KEY `mlatrat_UN_logActionTypeId_reminderActionTypeId` (`logActionTypeId`,`reminderActionTypeId`),
  KEY `mlatrat_FK_reminderActionTypes` (`reminderActionTypeId`),
  CONSTRAINT `mlatrat_FK_logActionTypes` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON UPDATE CASCADE,
  CONSTRAINT `mlatrat_FK_reminderActionTypes` FOREIGN KEY (`reminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `previousFamilies`
--

DROP TABLE IF EXISTS `previousFamilies`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `previousFamilies` (
  `familyId` char(64) NOT NULL,
  `familyHeadUserId` char(64) NOT NULL,
  `familyCode` char(8) NOT NULL,
  `familyAccountCreationDate` datetime(3) NOT NULL,
  `familyAccountDeletionDate` datetime(3) NOT NULL,
  KEY `INDEX_familyId` (`familyId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `previousFamilyMembers`
--

DROP TABLE IF EXISTS `previousFamilyMembers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `previousFamilyMembers` (
  `familyId` char(64) NOT NULL,
  `userId` char(64) NOT NULL,
  `familyMemberJoinDate` datetime(3) NOT NULL,
  `userFirstName` varchar(32) DEFAULT NULL,
  `userLastName` varchar(32) DEFAULT NULL,
  `familyMemberLeaveDate` datetime(3) NOT NULL,
  `familyMemberLeaveReason` enum('userLeft','userKicked','familyDeleted') NOT NULL,
  KEY `INDEX_userId` (`userId`),
  KEY `INDEX_familyId` (`familyId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `previousRequests`
--

DROP TABLE IF EXISTS `previousRequests`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `previousRequests` (
  `requestId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `requestIP` varchar(45) DEFAULT NULL,
  `requestDate` datetime(3) NOT NULL,
  `requestMethod` enum('GET','PATCH','POST','PUT','DELETE') NOT NULL,
  `requestOriginalURL` varchar(500) NOT NULL,
  `requestBody` varchar(2000) DEFAULT NULL,
  `requestUserId` varchar(64) DEFAULT NULL,
  `requestFamilyId` varchar(64) DEFAULT NULL,
  `requestAppVersion` varchar(10) DEFAULT NULL,
  `responseStatus` smallint(6) DEFAULT NULL,
  `responseDate` datetime(3) DEFAULT NULL,
  `responseBody` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`requestId`),
  KEY `IX_prevReq_requestDate` (`requestDate`),
  KEY `IX_prevReq_user` (`requestUserId`),
  KEY `IX_prevReq_family` (`requestFamilyId`),
  KEY `IX_prevReq_method` (`requestMethod`),
  KEY `IX_responseStatus` (`responseStatus`)
) ENGINE=InnoDB AUTO_INCREMENT=1316343 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `previousServerErrors`
--

DROP TABLE IF EXISTS `previousServerErrors`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `previousServerErrors` (
  `errorId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `errorDate` datetime(3) DEFAULT NULL,
  `errorSourceFunctions` varchar(500) DEFAULT NULL,
  `errorName` varchar(500) DEFAULT NULL,
  `errorMessage` varchar(500) DEFAULT NULL,
  `errorCode` varchar(500) DEFAULT NULL,
  `errorStack` varchar(2500) DEFAULT NULL,
  `errorDebugInfo` varchar(2500) DEFAULT NULL,
  PRIMARY KEY (`errorId`)
) ENGINE=InnoDB AUTO_INCREMENT=1946 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `previousUsers`
--

DROP TABLE IF EXISTS `previousUsers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `previousUsers` (
  `userId` char(64) NOT NULL,
  `userIdentifier` varchar(64) DEFAULT NULL,
  `sub` char(21) DEFAULT NULL,
  `userApplicationUsername` varchar(36) NOT NULL,
  `userEmail` varchar(254) DEFAULT NULL,
  `userEmailVerified` tinyint(1) NOT NULL DEFAULT 0,
  `userFirstName` varchar(32) DEFAULT NULL,
  `userLastName` varchar(32) DEFAULT NULL,
  `userAccountCreationDate` datetime(3) NOT NULL,
  `userLatestRequestDate` datetime(3) NOT NULL,
  `userAccountDeletionDate` datetime(3) NOT NULL,
  KEY `INDEX_userId` (`userId`),
  CONSTRAINT `CHECK_sub_userIdentifier` CHECK (`sub` is not null or `userIdentifier` is not null)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `refreshTokens`
--

DROP TABLE IF EXISTS `refreshTokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `refreshTokens` (
  `refreshTokenId` char(36) NOT NULL,
  `userId` char(64) NOT NULL,
  `tokenHash` char(64) NOT NULL,
  `createdAt` datetime(3) NOT NULL,
  `expiresAt` datetime(3) NOT NULL,
  `revokedAt` datetime(3) DEFAULT NULL,
  `replacedBy` char(36) DEFAULT NULL,
  `userAgent` varchar(255) DEFAULT NULL,
  `ip` varbinary(16) DEFAULT NULL,
  PRIMARY KEY (`refreshTokenId`),
  UNIQUE KEY `UN_tokenHash` (`tokenHash`),
  KEY `IX_userId` (`userId`),
  KEY `IX_tokenHash` (`tokenHash`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `reminderActionType`
--

DROP TABLE IF EXISTS `reminderActionType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `reminderActionType` (
  `reminderActionTypeId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `internalValue` varchar(32) NOT NULL,
  `readableValue` varchar(32) NOT NULL,
  `emoji` varchar(32) NOT NULL,
  `sortOrder` smallint(5) unsigned NOT NULL,
  `isDefault` tinyint(1) NOT NULL DEFAULT 0,
  `allowsCustom` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`reminderActionTypeId`),
  UNIQUE KEY `rat_UN_sortOrder` (`sortOrder`),
  UNIQUE KEY `rat_UN_internalValue` (`internalValue`)
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_INSERT_rat_CHECK_isDefault
BEFORE INSERT ON reminderActionType
FOR EACH ROW
BEGIN
  IF NEW.isDefault = 1 THEN
    IF (SELECT COUNT(*) FROM reminderActionType WHERE isDefault = 1) > 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only one default row allowed';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_rat_CHECK_isDefault
BEFORE UPDATE ON reminderActionType
FOR EACH ROW
BEGIN
  IF OLD.isDefault = 0 AND NEW.isDefault = 1 THEN
    IF (SELECT COUNT(*) FROM reminderActionType
         WHERE isDefault = 1 AND reminderActionTypeId <> OLD.reminderActionTypeId) > 0 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only one default row allowed';
    END IF;
  END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;

--
-- Table structure for table `surveyFeedback`
--

DROP TABLE IF EXISTS `surveyFeedback`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `surveyFeedback` (
  `surveyFeedbackId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `userId` char(64) NOT NULL,
  `familyId` char(64) NOT NULL,
  `surveyFeedbackDate` datetime(3) NOT NULL,
  `surveyFeedbackType` enum('cancelSubscription','appExperience') NOT NULL,
  `surveyFeedbackDeviceMetricModel` varchar(100) NOT NULL,
  `surveyFeedbackDeviceMetricSystemVersion` varchar(10) NOT NULL,
  `surveyFeedbackDeviceMetricAppVersion` varchar(10) NOT NULL,
  `surveyFeedbackDeviceMetricLocale` varchar(100) NOT NULL,
  PRIMARY KEY (`surveyFeedbackId`)
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `surveyFeedbackAppExperience`
--

DROP TABLE IF EXISTS `surveyFeedbackAppExperience`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `surveyFeedbackAppExperience` (
  `surveyFeedbackId` bigint(20) unsigned NOT NULL,
  `surveyFeedbackAppExperienceNumberOfStars` tinyint(3) unsigned NOT NULL,
  `surveyFeedbackAppExperienceFeedback` varchar(1000) NOT NULL,
  PRIMARY KEY (`surveyFeedbackId`),
  CONSTRAINT `sfae_FK_surveyFeedback` FOREIGN KEY (`surveyFeedbackId`) REFERENCES `surveyFeedback` (`surveyFeedbackId`),
  CONSTRAINT `surveyFeedbackAppExperience_CHECK` CHECK (`surveyFeedbackAppExperienceNumberOfStars` >= 1 and `surveyFeedbackAppExperienceNumberOfStars` <= 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `surveyFeedbackCancelSubscription`
--

DROP TABLE IF EXISTS `surveyFeedbackCancelSubscription`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `surveyFeedbackCancelSubscription` (
  `surveyFeedbackId` bigint(20) unsigned NOT NULL,
  `activeSubscriptionTransactionId` bigint(20) unsigned DEFAULT NULL,
  `surveyFeedbackUserCancellationReason` enum('tooExpensive','lackingKeyFeatures','foundBetterAlternative','puppyOutgrewApp','notUseful','tooManyBugs','updateMadeThingsWorse','somethingElse') DEFAULT NULL,
  `surveyFeedbackUserCancellationFeedback` varchar(1000) NOT NULL,
  PRIMARY KEY (`surveyFeedbackId`),
  CONSTRAINT `sfcs_FK_surveyFeedback` FOREIGN KEY (`surveyFeedbackId`) REFERENCES `surveyFeedback` (`surveyFeedbackId`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `transactionLinks`
--

DROP TABLE IF EXISTS `transactionLinks`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `transactionLinks` (
  `transactionId` bigint(20) unsigned NOT NULL,
  `userId` char(64) NOT NULL,
  `familyId` char(64) NOT NULL,
  PRIMARY KEY (`transactionId`),
  UNIQUE KEY `UQ_transactionLinks_pair` (`familyId`,`userId`),
  KEY `IX_transactionLinks_familyId` (`familyId`),
  KEY `IX_transactionLinks_userId` (`userId`),
  CONSTRAINT `FK_transactionLinks_families` FOREIGN KEY (`familyId`) REFERENCES `families` (`familyId`) ON DELETE CASCADE,
  CONSTRAINT `FK_transactionLinks_transactions` FOREIGN KEY (`transactionId`) REFERENCES `transactions` (`transactionId`) ON DELETE CASCADE,
  CONSTRAINT `FK_transactionLinks_users` FOREIGN KEY (`userId`) REFERENCES `users` (`userId`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_INSERT_tl_VALIDATE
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_tl_VALIDATE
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
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `transactions`
--

DROP TABLE IF EXISTS `transactions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `transactions` (
  `numberOfFamilyMembers` tinyint(3) unsigned NOT NULL COMMENT 'The number of family members this transaction, if its a subscription, gives the family access to',
  `autoRenewProductId` varchar(100) NOT NULL,
  `autoRenewStatus` tinyint(1) NOT NULL COMMENT 'The renewal status for an auto-renewable subscription.',
  `didUtilizeOfferIdentifier` tinyint(1) DEFAULT 0 COMMENT 'True if transaction had an offerIdentifier and a family member joined the family. False otherwise',
  `environment` enum('Sandbox','Production') NOT NULL COMMENT 'The server environment, either Sandbox or Production.',
  `expiresDate` datetime(3) NOT NULL COMMENT 'The UNIX time, in milliseconds, the subscription expires or renews.',
  `inAppOwnershipType` enum('FAMILY_SHARED','PURCHASED') NOT NULL COMMENT 'A string that describes whether the transaction was purchased by the user, or is available to them through Family Sharing.',
  `offerIdentifier` varchar(64) DEFAULT NULL COMMENT 'The reference name of a subscription offer that you configured in App Store Connect. This field is present when a customer redeems a subscription offer code. For more information about offer codes, see Set Up Offer Codes, and Implementing Offer Codes in Your App.',
  `offerType` tinyint(1) DEFAULT NULL COMMENT 'A value that represents the promotional offer type. The offer types 2 and 3 have an offerIdentifier.',
  `originalTransactionId` bigint(20) unsigned NOT NULL COMMENT 'The transaction identifier of the original purchase.',
  `productId` enum('com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly','com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly','com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly','com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly','com.jonathanxakellis.hound.sixfamilymembers.onemonth','com.jonathanxakellis.hound.sixfamilymembers.sixmonth','com.jonathanxakellis.hound.sixfamilymembers.oneyear') NOT NULL COMMENT 'The product identifier of the in-app purchase.',
  `purchaseDate` datetime(3) NOT NULL COMMENT 'The UNIX time, in milliseconds, that the App Store charged the user’s account for a purchase, restored product, subscription, or subscription renewal after a lapse.',
  `quantity` tinyint(3) unsigned NOT NULL COMMENT 'The number of consumable products the user purchased.',
  `revocationReason` tinyint(3) unsigned DEFAULT NULL COMMENT 'The revocation status for a transaction that has been refunded by the App Store or revoked from family sharing',
  `subscriptionGroupIdentifier` int(10) unsigned NOT NULL COMMENT 'The identifier of the subscription group the subscription belongs to.',
  `transactionId` bigint(20) unsigned NOT NULL COMMENT 'The unique identifier of the transaction.',
  `transactionReason` enum('PURCHASE','RENEWAL') DEFAULT NULL COMMENT 'The cause of a purchase transaction, which indicates whether it’s a customer’s purchase or a renewal for an auto-renewable subscription that the system initiates.',
  `webOrderLineItemId` bigint(20) unsigned NOT NULL COMMENT 'The unique identifier of subscription purchase events across devices, including subscription renewals.',
  PRIMARY KEY (`transactionId`),
  KEY `INDEX_expiresDate` (`expiresDate`),
  CONSTRAINT `CHECK_quantity` CHECK (`quantity` is null or `quantity` >= 1),
  CONSTRAINT `CHECK_numberOfFamilyMembers` CHECK (`numberOfFamilyMembers` is null or `numberOfFamilyMembers` >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `userConfiguration`
--

DROP TABLE IF EXISTS `userConfiguration`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `userConfiguration` (
  `userId` char(64) NOT NULL,
  `userConfigurationIsNotificationEnabled` tinyint(1) NOT NULL,
  `userConfigurationIsLoudNotificationEnabled` tinyint(1) NOT NULL,
  `userConfigurationIsLogNotificationEnabled` tinyint(1) NOT NULL,
  `userConfigurationIsReminderNotificationEnabled` tinyint(1) NOT NULL,
  `userConfigurationMeasurementSystem` tinyint(3) unsigned NOT NULL,
  `userConfigurationInterfaceStyle` tinyint(3) unsigned NOT NULL,
  `userConfigurationSnoozeLength` mediumint(8) unsigned NOT NULL,
  `userConfigurationNotificationSound` enum('Radar','Circuit','Illuminate','Presto','Sencha','Signal','Silk','Stargaze','Twinkle','Waves') NOT NULL,
  `userConfigurationIsSilentModeEnabled` tinyint(1) NOT NULL,
  `userConfigurationSilentModeStartHour` tinyint(3) unsigned NOT NULL,
  `userConfigurationSilentModeEndHour` tinyint(3) unsigned NOT NULL,
  `userConfigurationSilentModeStartMinute` tinyint(3) unsigned NOT NULL,
  `userConfigurationSilentModeEndMinute` tinyint(3) unsigned NOT NULL,
  `userConfigurationIsHapticsEnabled` tinyint(1) NOT NULL,
  `userConfigurationUsesDeviceTimeZone` tinyint(1) NOT NULL,
  `userConfigurationUserTimeZone` varchar(100) DEFAULT NULL,
  `userConfigurationDeviceTimeZone` varchar(100) NOT NULL,
  `userNotificationToken` varchar(256) DEFAULT NULL,
  PRIMARY KEY (`userId`),
  CONSTRAINT `uc_FK_users` FOREIGN KEY (`userId`) REFERENCES `users` (`userId`),
  CONSTRAINT `CHECK_interfaceStyle` CHECK (`userConfigurationInterfaceStyle` <= 2),
  CONSTRAINT `uc_CHECK_silentModeHour` CHECK (`userConfigurationSilentModeStartHour` >= 0 and `userConfigurationSilentModeStartHour` <= 23 and `userConfigurationSilentModeEndHour` >= 0 and `userConfigurationSilentModeEndHour` <= 23),
  CONSTRAINT `uc_CHECK_silentModeMinute` CHECK (`userConfigurationSilentModeStartMinute` >= 0 and `userConfigurationSilentModeStartMinute` <= 59 and `userConfigurationSilentModeEndMinute` >= 0 and `userConfigurationSilentModeEndMinute` <= 59)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `users`
--

DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `userId` char(64) NOT NULL,
  `userIdentifier` varchar(64) DEFAULT NULL,
  `sub` char(21) DEFAULT NULL,
  `userAppAccountToken` varchar(36) NOT NULL,
  `userEmail` varchar(254) DEFAULT NULL,
  `userEmailVerified` tinyint(1) NOT NULL DEFAULT 0,
  `userFirstName` varchar(32) DEFAULT NULL,
  `userLastName` varchar(32) DEFAULT NULL,
  `userAccountCreationDate` datetime(3) NOT NULL,
  `userLatestRequestDate` datetime(3) NOT NULL,
  PRIMARY KEY (`userId`),
  UNIQUE KEY `UN_userIdentifier` (`userIdentifier`),
  UNIQUE KEY `UN_userApplicationUsername` (`userAppAccountToken`),
  CONSTRAINT `CHECK_userEmail` CHECK (`userEmail` <> ''),
  CONSTRAINT `CHECK_sub_userIdentifier` CHECK (`sub` is not null or `userIdentifier` is not null)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_INSERT_users_CHECK_userEmail
BEFORE INSERT
ON users FOR EACH ROW
BEGIN
	IF NEW.userEmail IS NOT NULL 
	AND EXISTS (SELECT 1 FROM users WHERE userEmail = NEW.userEmail) THEN 
		SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to insert user with a non-null, non-unique userEmail';
	END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;
ALTER DATABASE `developmentHound` CHARACTER SET latin1 COLLATE latin1_swedish_ci ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'IGNORE_SPACE,STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`admin`@`%`*/ /*!50003 TRIGGER BEFORE_UPDATE_users_CHECK_userEmail
BEFORE UPDATE
ON users FOR EACH ROW
BEGIN
	IF NEW.userEmail IS NOT NULL 
	AND NEW.userEmail != OLD.userEmail
	AND EXISTS (SELECT 1 FROM users WHERE userEmail = NEW.userEmail) THEN 
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unable to update user to a non-null, non-unique userEmail';
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
ALTER DATABASE `developmentHound` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci ;

--
-- Dumping routines for database 'developmentHound'
--
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*M!100616 SET NOTE_VERBOSITY=@OLD_NOTE_VERBOSITY */;

-- Dump completed on 2025-08-23 13:24:46
