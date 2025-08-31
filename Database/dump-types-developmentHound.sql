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
  CONSTRAINT `lut_CHECK_isUnitDimension` CHECK (`isUnitMass` + `isUnitVolume` + `isUnitLength` <= 1),
  CONSTRAINT `lut_CHECK_isMeasurementSystem` CHECK (`isImperial` + `isMetric` >= 1)
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `logUnitType`
--

LOCK TABLES `logUnitType` WRITE;
/*!40000 ALTER TABLE `logUnitType` DISABLE KEYS */;
INSERT INTO `logUnitType` VALUES
(1,'mg','milligram',0,1,1,0,0,1),
(2,'g','gram',0,1,1,0,0,2),
(3,'oz','ounce',1,0,1,0,0,3),
(4,'lb','pound',1,0,1,0,0,4),
(5,'kg','kilogram',0,1,1,0,0,5),
(6,'mL','milliliter',0,1,0,1,0,6),
(7,'tsp','teaspoon',1,0,0,1,0,7),
(8,'tbsp','tablespoon',1,0,0,1,0,8),
(9,'fl oz','fluid ounce',1,0,0,1,0,9),
(10,'cup','cup',1,0,0,1,0,10),
(11,'L','liter',0,1,0,1,0,11),
(12,'km','kilometer',0,1,0,0,1,12),
(13,'mi','mile',1,0,0,0,1,13),
(14,'pill','pill',1,1,0,0,0,14),
(15,'treat','treat',1,1,0,0,0,15),
(16,'calorie','calorie',1,1,0,0,0,16);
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
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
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
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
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
(6,'appetiteAmount','Appetite','option',90),
(7,'trainingOutcome','Training Outcome','option',130);
/*!40000 ALTER TABLE `logAttributeType` ENABLE KEYS */;
UNLOCK TABLES;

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
  PRIMARY KEY (`logActionTypeId`),
  UNIQUE KEY `lat_UN_sortOrder` (`sortOrder`),
  UNIQUE KEY `lat_UN_internalValue` (`internalValue`)
) ENGINE=InnoDB AUTO_INCREMENT=22 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `logActionType`
--

LOCK TABLES `logActionType` WRITE;
/*!40000 ALTER TABLE `logActionType` DISABLE KEYS */;
INSERT INTO `logActionType` VALUES
(1,'feed','Feed','🍗',5,0),
(2,'water','Fresh Water','🚰',10,0),
(3,'treat','Treat','🦴',15,0),
(4,'pee','Pee','💦',20,0),
(5,'poo','Poo','💩',25,0),
(6,'both','Pee & Poo','🧻',30,0),
(7,'neither','Didn\'t Go Potty','🚫',35,0),
(8,'accident','Accident','🚨',40,0),
(9,'walk','Walk','🦮',45,0),
(10,'brush','Brush','💈',50,0),
(11,'bathe','Bathe','🛁',55,0),
(12,'medicine','Medicine','💊',60,1),
(13,'vaccine','Vaccine','💉',65,1),
(14,'weight','Weight','⚖️',70,0),
(15,'wakeUp','Wake Up','☀️',75,0),
(16,'sleep','Sleep','💤',80,0),
(17,'crate','Crate','🏡',85,0),
(18,'trainingSession','Training Session','🎓',90,1),
(19,'doctor','Doctor Visit','🩺',95,1),
(20,'custom','Custom','📝',100,1),
(21,'didNotEat','Didn\'t Eat','🍽️',7,0);
/*!40000 ALTER TABLE `logActionType` ENABLE KEYS */;
UNLOCK TABLES;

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
  KEY `lao_IX_logAttributeTypeId` (`logAttributeTypeId`),
  CONSTRAINT `lao_FK_logAttributeTypeId_logAttributeType` FOREIGN KEY (`logAttributeTypeId`) REFERENCES `logAttributeType` (`logAttributeTypeId`) ON UPDATE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=87 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `logAttributeOption`
--

LOCK TABLES `logAttributeOption` WRITE;
/*!40000 ALTER TABLE `logAttributeOption` DISABLE KEYS */;
INSERT INTO `logAttributeOption` VALUES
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
(81,6,'refused','Refused',50),
(82,7,'great','Great',10),
(83,7,'good','Good',20),
(84,7,'someProgress','Some progress',30),
(85,7,'struggled','Struggled',40),
(86,7,'refused','Refused',50);
/*!40000 ALTER TABLE `logAttributeOption` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*M!100616 SET NOTE_VERBOSITY=@OLD_NOTE_VERBOSITY */;

-- Dump completed on 2025-08-31 11:20:44
