-- CreateTable
CREATE TABLE "DeviceToken" (
    "token" TEXT NOT NULL PRIMARY KEY,
    "userId" TEXT NOT NULL,
    "platform" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "lastSeenAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "DeviceToken_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Notification" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "userId" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "title" TEXT NOT NULL,
    "body" TEXT NOT NULL,
    "poolId" TEXT,
    "partyId" TEXT,
    "readAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "Notification_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- RedefineTables
PRAGMA defer_foreign_keys=ON;
PRAGMA foreign_keys=OFF;
CREATE TABLE "new_Pool" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "hostId" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'OPEN',
    "venuePriceId" TEXT,
    "drinkName" TEXT NOT NULL,
    "category" TEXT NOT NULL,
    "sizeMl" INTEGER NOT NULL,
    "priceMwk" INTEGER NOT NULL,
    "buyAtVenueId" TEXT NOT NULL,
    "meetAtVenueId" TEXT,
    "meetAtPrivate" BOOLEAN NOT NULL DEFAULT false,
    "privateAddress" TEXT,
    "meetupAt" DATETIME NOT NULL,
    "maxPeople" INTEGER NOT NULL,
    "verifiedOnly" BOOLEAN NOT NULL DEFAULT false,
    "lat" REAL NOT NULL,
    "lng" REAL NOT NULL,
    "stopReason" TEXT,
    "stoppedAt" DATETIME,
    "partyId" TEXT,
    "roundNumber" INTEGER,
    "proposedById" TEXT,
    "shareCode" TEXT,
    "publicSpots" INTEGER,
    "reminderSentAt" DATETIME,
    "cutoffSentAt" DATETIME,
    "checkinPromptSentAt" DATETIME,
    "alertStage" INTEGER NOT NULL DEFAULT 0,
    "tillPriceMwk" INTEGER,
    "tillWaitUntil" DATETIME,
    "paidAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,
    CONSTRAINT "Pool_hostId_fkey" FOREIGN KEY ("hostId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Pool_partyId_fkey" FOREIGN KEY ("partyId") REFERENCES "Party" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "Pool_proposedById_fkey" FOREIGN KEY ("proposedById") REFERENCES "User" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "Pool_venuePriceId_fkey" FOREIGN KEY ("venuePriceId") REFERENCES "VenuePrice" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "Pool_buyAtVenueId_fkey" FOREIGN KEY ("buyAtVenueId") REFERENCES "Venue" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Pool_meetAtVenueId_fkey" FOREIGN KEY ("meetAtVenueId") REFERENCES "Venue" ("id") ON DELETE SET NULL ON UPDATE CASCADE
);
INSERT INTO "new_Pool" ("buyAtVenueId", "category", "createdAt", "drinkName", "hostId", "id", "lat", "lng", "maxPeople", "meetAtPrivate", "meetAtVenueId", "meetupAt", "paidAt", "partyId", "priceMwk", "privateAddress", "proposedById", "publicSpots", "roundNumber", "shareCode", "sizeMl", "status", "stopReason", "stoppedAt", "tillPriceMwk", "tillWaitUntil", "updatedAt", "venuePriceId", "verifiedOnly") SELECT "buyAtVenueId", "category", "createdAt", "drinkName", "hostId", "id", "lat", "lng", "maxPeople", "meetAtPrivate", "meetAtVenueId", "meetupAt", "paidAt", "partyId", "priceMwk", "privateAddress", "proposedById", "publicSpots", "roundNumber", "shareCode", "sizeMl", "status", "stopReason", "stoppedAt", "tillPriceMwk", "tillWaitUntil", "updatedAt", "venuePriceId", "verifiedOnly" FROM "Pool";
DROP TABLE "Pool";
ALTER TABLE "new_Pool" RENAME TO "Pool";
CREATE UNIQUE INDEX "Pool_shareCode_key" ON "Pool"("shareCode");
CREATE INDEX "Pool_status_meetupAt_idx" ON "Pool"("status", "meetupAt");
CREATE INDEX "Pool_lat_lng_idx" ON "Pool"("lat", "lng");
CREATE INDEX "Pool_partyId_idx" ON "Pool"("partyId");
PRAGMA foreign_keys=ON;
PRAGMA defer_foreign_keys=OFF;

-- CreateIndex
CREATE INDEX "DeviceToken_userId_idx" ON "DeviceToken"("userId");

-- CreateIndex
CREATE INDEX "Notification_userId_createdAt_idx" ON "Notification"("userId", "createdAt");

-- CreateIndex
CREATE INDEX "Notification_userId_type_createdAt_idx" ON "Notification"("userId", "type", "createdAt");
