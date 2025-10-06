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
  `allowsCustom` tinyint(1) NOT NULL DEFAULT 0,
  `supportsEndDate` tinyint(1) NOT NULL,
  `lightModeColorHex` varchar(9) NOT NULL DEFAULT '#8E8E93',
  `darkModeColorHex` varchar(9) NOT NULL DEFAULT '#8E8E93',
  PRIMARY KEY (`logActionTypeId`),
  UNIQUE KEY `lat_UN_sortOrder` (`sortOrder`),
  UNIQUE KEY `lat_UN_internalValue` (`internalValue`)
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `logActionType`
--

LOCK TABLES `logActionType` WRITE;
/*!40000 ALTER TABLE `logActionType` DISABLE KEYS */;
INSERT INTO `logActionType` VALUES
(1,'feed','Feed','🍗',30,0,0,'#FF9500','#FF9F0A'),
(2,'water','Fresh Water','🚰',40,0,0,'#007AFF','#0A84FF'),
(3,'treat','Treat','🦴',45,0,0,'#FF2D55','#FF375F'),
(4,'pee','Pee','💦',5,0,0,'#5AC8FA','#64D2FF'),
(5,'poo','Poo','💩',10,0,0,'#A2845E','#AC8E68'),
(6,'both','Pee & Poo','🧻',15,0,0,'#AF52DE','#BF5AF2'),
(7,'neither','Didn\'t Go Potty','🚫',20,0,0,'#AEAEB2','#636366'),
(8,'accident','Accident','🚨',25,0,0,'#FF3B30','#FF453A'),
(9,'walk','Walk','🦮',55,0,1,'#34C759','#30D158'),
(10,'brush','Brush','💈',85,0,0,'#FFCC00','#FFD60A'),
(11,'bathe','Bathe','🛁',90,0,0,'#00C7BE','#66D4CF'),
(12,'medicine','Medicine','💊',60,1,0,'#5856D6','#5E5CE6'),
(13,'vaccine','Vaccine','💉',62,1,1,'#32ADE6','#40C8E0'),
(14,'weight','Weight','⚖️',95,0,1,'#ACB5FD','#5B67D4'),
(15,'wakeUp','Wake Up','☀️',75,0,0,'#FF9E80','#FF8A65'),
(16,'sleep','Sleep','💤',70,0,1,'#4A4E9A','#2D2F6C'),
(17,'crate','Crate','🏡',66,0,1,'#8D8B64','#6E6C48'),
(18,'trainingSession','Training Session','🎓',80,1,1,'#274690','#1B2A4A'),
(19,'doctor','Doctor Visit','🩺',64,1,1,'#E95A86','#C23A66'),
(20,'custom','Custom','📝',105,1,1,'#8E8E93','#8E8E93'),
(22,'temperature','Temperature','🌡️',100,0,0,'#FF6B6B','#E63946');
/*!40000 ALTER TABLE `logActionType` ENABLE KEYS */;
UNLOCK TABLES;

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
  `isUnitTemperature` tinyint(1) NOT NULL,
  `sortOrder` smallint(5) unsigned NOT NULL,
  `supportsPlural` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`logUnitTypeId`),
  UNIQUE KEY `lut_UN_readableValue` (`readableValue`),
  UNIQUE KEY `lut_UN_unitSymbol` (`unitSymbol`),
  UNIQUE KEY `lut_UN_sortOrder` (`sortOrder`),
  CONSTRAINT `lut_CHECK_isMeasurementSystem` CHECK (`isImperial` + `isMetric` >= 1),
  CONSTRAINT `lut_CHECK_isUnitDimension` CHECK (`isUnitMass` + `isUnitVolume` + `isUnitLength` + `isUnitTemperature` <= 1)
) ENGINE=InnoDB AUTO_INCREMENT=19 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `logUnitType`
--

LOCK TABLES `logUnitType` WRITE;
/*!40000 ALTER TABLE `logUnitType` DISABLE KEYS */;
INSERT INTO `logUnitType` VALUES
(1,'mg','milligram',0,1,1,0,0,0,1,1),
(2,'g','gram',0,1,1,0,0,0,2,1),
(3,'oz','ounce',1,0,1,0,0,0,3,1),
(4,'lb','pound',1,0,1,0,0,0,4,1),
(5,'kg','kilogram',0,1,1,0,0,0,5,1),
(6,'mL','milliliter',0,1,0,1,0,0,6,1),
(7,'tsp','teaspoon',1,0,0,1,0,0,7,1),
(8,'tbsp','tablespoon',1,0,0,1,0,0,8,1),
(9,'fl oz','fluid ounce',1,0,0,1,0,0,9,1),
(10,'cup','cup',1,0,0,1,0,0,10,1),
(11,'L','liter',0,1,0,1,0,0,11,1),
(12,'km','kilometer',0,1,0,0,1,0,12,1),
(13,'mi','mile',1,0,0,0,1,0,13,1),
(14,'pill','pill',1,1,0,0,0,0,14,1),
(15,'treat','treat',1,1,0,0,0,0,15,1),
(16,'calorie','calorie',1,1,0,0,0,0,16,1),
(17,'°F','°F',1,0,0,0,0,1,17,0),
(18,'°C','°C',0,1,0,0,0,1,18,0);
/*!40000 ALTER TABLE `logUnitType` ENABLE KEYS */;
UNLOCK TABLES;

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
  `allowsCustom` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`reminderActionTypeId`),
  UNIQUE KEY `rat_UN_sortOrder` (`sortOrder`),
  UNIQUE KEY `rat_UN_internalValue` (`internalValue`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `reminderActionType`
--

LOCK TABLES `reminderActionType` WRITE;
/*!40000 ALTER TABLE `reminderActionType` DISABLE KEYS */;
INSERT INTO `reminderActionType` VALUES
(1,'feed','Feed','🍗',5,0),
(2,'water','Fresh Water','🚰',10,0),
(3,'potty','Potty','🚽',15,0),
(4,'walk','Walk','🦮',20,0),
(5,'brush','Brush','💈',25,0),
(6,'bathe','Bathe','🛁',28,0),
(7,'medicine','Medicine','💊',30,1),
(8,'sleep','Sleep','💤',35,0),
(9,'trainingSession','Training Session','🎓',40,1),
(10,'doctor','Doctor Visit','🩺',45,1),
(11,'custom','Custom','📝',50,1);
/*!40000 ALTER TABLE `reminderActionType` ENABLE KEYS */;
UNLOCK TABLES;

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
  KEY `mlatlut_IX_logUnitTypeId` (`logUnitTypeId`),
  CONSTRAINT `mlatlut_FK_logActionTypeId_logActionType` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON UPDATE CASCADE,
  CONSTRAINT `mlatlut_FK_logUnitTypeId_logUnitType` FOREIGN KEY (`logUnitTypeId`) REFERENCES `logUnitType` (`logUnitTypeId`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=44 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mappingLogActionTypeLogUnitType`
--

LOCK TABLES `mappingLogActionTypeLogUnitType` WRITE;
/*!40000 ALTER TABLE `mappingLogActionTypeLogUnitType` DISABLE KEYS */;
INSERT INTO `mappingLogActionTypeLogUnitType` VALUES
(1,1,2),
(2,1,3),
(3,1,4),
(4,1,5),
(5,1,10),
(6,1,16),
(7,2,6),
(8,2,9),
(9,2,10),
(10,2,11),
(11,3,15),
(12,3,16),
(13,9,12),
(14,9,13),
(15,12,1),
(16,12,6),
(17,12,7),
(18,12,8),
(19,12,14),
(20,14,2),
(21,14,3),
(22,14,4),
(23,14,5),
(24,20,1),
(25,20,2),
(26,20,3),
(27,20,4),
(28,20,5),
(29,20,6),
(30,20,7),
(31,20,8),
(32,20,9),
(33,20,10),
(34,20,11),
(35,20,12),
(36,20,13),
(37,20,14),
(38,20,15),
(39,20,16),
(40,20,17),
(41,20,18),
(42,22,17),
(43,22,18);
/*!40000 ALTER TABLE `mappingLogActionTypeLogUnitType` ENABLE KEYS */;
UNLOCK TABLES;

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
  UNIQUE KEY `mlatlat_UN_logActionTypeId_logAttributeTypeId` (`logActionTypeId`,`logAttributeTypeId`),
  KEY `mlatlat_IX_logAttributeTypeId` (`logAttributeTypeId`),
  CONSTRAINT `mlatlat_FK_logActionTypeId_logActionType` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON UPDATE CASCADE,
  CONSTRAINT `mlatlat_FK_logAttributeTypeId_logAttributeType` FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mappingLogActionTypeLogAttributeType`
--

LOCK TABLES `mappingLogActionTypeLogAttributeType` WRITE;
/*!40000 ALTER TABLE `mappingLogActionTypeLogAttributeType` DISABLE KEYS */;
INSERT INTO `mappingLogActionTypeLogAttributeType` VALUES
(1,1,2),
(2,1,6),
(13,4,9),
(3,5,1),
(4,6,1),
(14,6,9),
(12,8,8),
(5,12,5),
(6,13,4),
(7,18,3),
(8,18,7),
(9,19,4),
(10,19,5);
/*!40000 ALTER TABLE `mappingLogActionTypeLogAttributeType` ENABLE KEYS */;
UNLOCK TABLES;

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
  KEY `mlatrat_IX_reminderActionTypeId` (`reminderActionTypeId`),
  CONSTRAINT `mlatrat_FK_logActionTypeId_logActionType` FOREIGN KEY (`logActionTypeId`) REFERENCES `logActionType` (`logActionTypeId`) ON UPDATE CASCADE,
  CONSTRAINT `mlatrat_FK_reminderActionTypeId_reminderActionType` FOREIGN KEY (`reminderActionTypeId`) REFERENCES `reminderActionType` (`reminderActionTypeId`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `mappingLogActionTypeReminderActionType`
--

LOCK TABLES `mappingLogActionTypeReminderActionType` WRITE;
/*!40000 ALTER TABLE `mappingLogActionTypeReminderActionType` DISABLE KEYS */;
INSERT INTO `mappingLogActionTypeReminderActionType` VALUES
(1,1,1),
(2,2,2),
(6,4,3),
(7,5,3),
(4,6,3),
(5,7,3),
(3,8,3),
(15,9,4),
(9,10,5),
(8,11,6),
(12,12,7),
(13,16,8),
(14,18,9),
(11,19,10),
(10,20,11);
/*!40000 ALTER TABLE `mappingLogActionTypeReminderActionType` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `logAttributeOptionType`
--

DROP TABLE IF EXISTS `logAttributeOptionType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `logAttributeOptionType` (
  `logAttributeOptionTypeId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `logAttributeTypeId` bigint(20) unsigned NOT NULL,
  `internalValue` varchar(64) NOT NULL,
  `readableValue` varchar(100) NOT NULL,
  `sortOrder` smallint(5) unsigned NOT NULL,
  PRIMARY KEY (`logAttributeOptionTypeId`),
  UNIQUE KEY `lao_UN_type_internal` (`logAttributeTypeId`,`internalValue`),
  UNIQUE KEY `lao_UN_type_sortOrder` (`logAttributeTypeId`,`sortOrder`),
  UNIQUE KEY `laot_UN_id_type` (`logAttributeOptionTypeId`,`logAttributeTypeId`),
  KEY `lao_IX_logAttributeTypeId` (`logAttributeTypeId`),
  CONSTRAINT `lao_FK_logAttributeTypeId_logAttributeType` FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=99 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `logAttributeOptionType`
--

LOCK TABLES `logAttributeOptionType` WRITE;
/*!40000 ALTER TABLE `logAttributeOptionType` DISABLE KEYS */;
INSERT INTO `logAttributeOptionType` VALUES
(1,1,'watery','Watery',10),
(2,1,'loose','Loose',20),
(3,1,'normal','Normal',30),
(4,1,'firm','Firm',40),
(5,1,'hard','Hard/Constipated',50),
(6,2,'dry','Dry',10),
(7,2,'wet','Wet',20),
(8,2,'fresh','Fresh',30),
(9,2,'raw','Raw',40),
(10,2,'homeCooked','Home-cooked',50),
(11,4,'adenovirus','Adenovirus (CAV-2 / Hepatitis)',10),
(12,4,'bordetella','Bordetella (Kennel Cough)',20),
(13,4,'influenzaH3N2','Canine Influenza (H3N2)',30),
(14,4,'influenzaH3N8','Canine Influenza (H3N8)',40),
(15,4,'influenzaBivalent','Canine Influenza (H3N2/H3N8) - Bivalent',50),
(16,4,'dappCombo','DAPP (Distemper/Adenovirus/Parvo/Parainfluenza)',60),
(17,4,'dappLeptoCombo','DA2PP + Leptospirosis (5-in-1 / 6-in-1)',70),
(18,4,'distemper','Distemper (CDV)',80),
(19,4,'kennelCoughCombo','Kennel Cough combo (Bordetella + Parainfluenza ± CAV-2)',90),
(20,4,'leptospirosis','Leptospirosis',100),
(21,4,'lyme','Lyme (Borrelia)',110),
(22,4,'parainfluenza','Parainfluenza (CPiV)',120),
(23,4,'parvovirus','Parvovirus (CPV)',130),
(24,4,'rabies','Rabies',140),
(25,4,'rattlesnakeCrotalusAtrox','Rattlesnake (Crotalus atrox) toxoid',150),
(26,5,'afoxolaner','Afoxolaner (NexGard)',10),
(27,5,'amoxicillinClavulanate','Amoxicillin/Clavulanate (Clavamox)',20),
(28,5,'benazepril','Benazepril',30),
(29,5,'carprofen','Carprofen (Rimadyl)',40),
(30,5,'cefpodoxime','Cefpodoxime',50),
(31,5,'cephalexin','Cephalexin',60),
(32,5,'claro','Claro (ear)',70),
(33,5,'clindamycin','Clindamycin',80),
(34,5,'cyclosporineOphthalmic','Cyclosporine Ophthalmic (Optimmune)',90),
(35,5,'deracoxib','Deracoxib (Deramaxx)',100),
(36,5,'doxycycline','Doxycycline',110),
(37,5,'enalapril','Enalapril',120),
(38,5,'enrofloxacin','Enrofloxacin (Baytril)',130),
(39,5,'famotidine','Famotidine (Pepcid)',140),
(40,5,'fenbendazole','Fenbendazole',150),
(41,5,'firocoxib','Firocoxib (Previcox)',160),
(42,5,'fluralaner','Fluralaner (Bravecto)',170),
(43,5,'fluoxetine','Fluoxetine (Prozac)',180),
(44,5,'furosemide','Furosemide (Lasix)',190),
(45,5,'gabapentin','Gabapentin',200),
(46,5,'grapiprant','Grapiprant (Galliprant)',210),
(47,5,'insulinNPH','Insulin (NPH)',220),
(48,5,'insulinVetsulin','Insulin (Vetsulin/Lente)',230),
(49,5,'ivermectin','Ivermectin',240),
(50,5,'levetiracetam','Levetiracetam (Keppra)',250),
(51,5,'levothyroxine','Levothyroxine',260),
(52,5,'lokivetmab','Lokivetmab (Cytopoint)',270),
(53,5,'lotilaner','Lotilaner (Credelio)',280),
(54,5,'maropitant','Maropitant (Cerenia)',290),
(55,5,'meloxicam','Meloxicam (Metacam)',300),
(56,5,'metoclopramide','Metoclopramide',310),
(57,5,'metronidazole','Metronidazole',320),
(58,5,'milbemycinOxime','Milbemycin Oxime (Interceptor)',330),
(59,5,'mometamax','Mometamax (ear)',340),
(60,5,'moxidectin','Moxidectin',350),
(61,5,'oclacitinib','Oclacitinib (Apoquel)',360),
(62,5,'omeprazole','Omeprazole',370),
(63,5,'ondansetron','Ondansetron',380),
(64,5,'osurnia','Osurnia (ear)',390),
(65,5,'phenobarbital','Phenobarbital',400),
(66,5,'pimobendan','Pimobendan (Vetmedin)',410),
(67,5,'potassiumBromide','Potassium Bromide',420),
(68,5,'praziquantel','Praziquantel',430),
(69,5,'pyrantelPamoate','Pyrantel Pamoate',440),
(70,5,'sarolaner','Sarolaner (Simparica)',450),
(71,5,'selamectin','Selamectin (Revolution)',460),
(72,5,'spinosad','Spinosad (Comfortis)',470),
(73,5,'spironolactone','Spironolactone',480),
(74,5,'sucralfate','Sucralfate',490),
(75,5,'trazodone','Trazodone',500),
(76,5,'trimethoprimSulfamethoxazole','Trimethoprim-Sulfamethoxazole',510),
(77,6,'ateAll','Ate all',10),
(78,6,'ateMost','Ate most (~75%)',20),
(79,6,'ateSome','Ate some (25–50%)',30),
(80,6,'pickedAt','Picked at (<25%)',40),
(81,6,'refused','Didn\'t Eat',50),
(82,7,'great','Great',10),
(83,7,'good','Good',20),
(84,7,'someProgress','Some progress',30),
(85,7,'struggled','Struggled',40),
(86,7,'refused','Didn\'t Eat',50),
(87,8,'pee','Pee',10),
(88,8,'poo','Poo',20),
(89,8,'peeAndPoo','Pee & Poo',30),
(90,8,'vomit','Throw Up',40),
(91,8,'other','Other',50),
(92,9,'clear','Clear',10),
(93,9,'paleYellow','Pale Yellow',20),
(94,9,'darkYellow','Dark Yellow',30),
(95,9,'orange','Orange',40),
(96,9,'pinkRed','Pink or Red',50),
(97,9,'brown','Brown',60),
(98,9,'cloudy','Cloudy',70);
/*!40000 ALTER TABLE `logAttributeOptionType` ENABLE KEYS */;
UNLOCK TABLES;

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
  UNIQUE KEY `lat_UN_internalValue` (`internalValue`),
  UNIQUE KEY `lat_UN_sortOrder` (`sortOrder`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `logAttributeType`
--

LOCK TABLES `logAttributeType` WRITE;
/*!40000 ALTER TABLE `logAttributeType` DISABLE KEYS */;
INSERT INTO `logAttributeType` VALUES
(1,'stoolQuality','Stool Quality','option',10),
(2,'foodType','Food Type','option',20),
(3,'trainingSkill','Training Skill','text',30),
(4,'vaccineType','Vaccine Type','option',40),
(5,'medicineName','Medicine Type','option',50),
(6,'appetiteAmount','Appetite','option',15),
(7,'trainingOutcome','Outcome','option',130),
(8,'accidentType','Type','option',12),
(9,'urine','Urine Color','option',14);
/*!40000 ALTER TABLE `logAttributeType` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `dogContactType`
--

DROP TABLE IF EXISTS `dogContactType`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `dogContactType` (
  `contactTypeId` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `internalValue` varchar(32) NOT NULL,
  `readableValue` varchar(64) NOT NULL,
  `policyNumberEnabled` tinyint(1) NOT NULL DEFAULT 0,
  `addressEnabled` tinyint(1) NOT NULL DEFAULT 1,
  `phoneEnabled` tinyint(1) NOT NULL DEFAULT 1,
  `emailEnabled` tinyint(1) NOT NULL DEFAULT 1,
  `websiteEnabled` tinyint(1) NOT NULL DEFAULT 0,
  `notesEnabled` tinyint(1) NOT NULL DEFAULT 1,
  `sortOrder` smallint(5) unsigned NOT NULL,
  `emoji` varchar(32) NOT NULL,
  PRIMARY KEY (`contactTypeId`),
  UNIQUE KEY `dct_UN_internalValue` (`internalValue`),
  UNIQUE KEY `dct_UN_sortOrder` (`sortOrder`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `dogContactType`
--

LOCK TABLES `dogContactType` WRITE;
/*!40000 ALTER TABLE `dogContactType` DISABLE KEYS */;
INSERT INTO `dogContactType` VALUES
(1,'insurance','Insurance',1,1,1,1,1,1,10,'🛡️'),
(2,'vet','Vet',0,1,1,1,1,1,5,'🩺'),
(3,'groomer','Groomer',0,1,1,1,1,1,15,'💈'),
(4,'sitter','Sitter',0,1,1,1,0,1,20,'🛋️'),
(5,'walker','Walker',0,0,1,1,0,1,25,'🦮'),
(6,'other','Other',0,1,1,1,0,1,30,'📁');
/*!40000 ALTER TABLE `dogContactType` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*M!100616 SET NOTE_VERBOSITY=@OLD_NOTE_VERBOSITY */;

-- Dump completed on 2025-10-06 16:24:06
