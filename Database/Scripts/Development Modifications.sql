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