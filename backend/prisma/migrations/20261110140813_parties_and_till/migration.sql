-- CreateTable
CREATE TABLE "Party" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "originPoolId" TEXT NOT NULL,
    "hostId" TEXT NOT NULL,
    "venueId" TEXT,
    "openToJoin" BOOLEAN NOT NULL DEFAULT false,
    "startedAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "endedAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,
    CONSTRAINT "Party_originPoolId_fkey" FOREIGN KEY ("originPoolId") REFERENCES "Pool" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "Party_hostId_fkey" FOREIGN KEY ("hostId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "PartyMember" (
    "partyId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'MEMBER',
    "status" TEXT NOT NULL DEFAULT 'ACTIVE',
    "joinedAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "leftAt" DATETIME,

    PRIMARY KEY ("partyId", "userId"),
    CONSTRAINT "PartyMember_partyId_fkey" FOREIGN KEY ("partyId") REFERENCES "Party" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "PartyMember_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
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
INSERT INTO "new_Pool" ("buyAtVenueId", "category", "createdAt", "drinkName", "hostId", "id", "lat", "lng", "maxPeople", "meetAtPrivate", "meetAtVenueId", "meetupAt", "priceMwk", "privateAddress", "sizeMl", "status", "stopReason", "stoppedAt", "updatedAt", "venuePriceId", "verifiedOnly") SELECT "buyAtVenueId", "category", "createdAt", "drinkName", "hostId", "id", "lat", "lng", "maxPeople", "meetAtPrivate", "meetAtVenueId", "meetupAt", "priceMwk", "privateAddress", "sizeMl", "status", "stopReason", "stoppedAt", "updatedAt", "venuePriceId", "verifiedOnly" FROM "Pool";
DROP TABLE "Pool";
ALTER TABLE "new_Pool" RENAME TO "Pool";
CREATE INDEX "Pool_status_meetupAt_idx" ON "Pool"("status", "meetupAt");
CREATE INDEX "Pool_lat_lng_idx" ON "Pool"("lat", "lng");
CREATE INDEX "Pool_partyId_idx" ON "Pool"("partyId");
CREATE TABLE "new_PoolMember" (
    "poolId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'MEMBER',
    "status" TEXT NOT NULL DEFAULT 'ACTIVE',
    "pledgeMwk" INTEGER NOT NULL,
    "leftLate" BOOLEAN NOT NULL DEFAULT false,
    "joinedAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "leftAt" DATETIME,
    "arrivedAt" DATETIME,
    "noShow" BOOLEAN NOT NULL DEFAULT false,
    "paidAt" DATETIME,
    "paidMwk" INTEGER,
    "updatedAt" DATETIME NOT NULL,

    PRIMARY KEY ("poolId", "userId"),
    CONSTRAINT "PoolMember_poolId_fkey" FOREIGN KEY ("poolId") REFERENCES "Pool" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "PoolMember_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);
INSERT INTO "new_PoolMember" ("joinedAt", "leftAt", "leftLate", "paidAt", "pledgeMwk", "poolId", "role", "status", "updatedAt", "userId") SELECT "joinedAt", "leftAt", "leftLate", "paidAt", "pledgeMwk", "poolId", "role", "status", "updatedAt", "userId" FROM "PoolMember";
DROP TABLE "PoolMember";
ALTER TABLE "new_PoolMember" RENAME TO "PoolMember";
CREATE INDEX "PoolMember_userId_status_idx" ON "PoolMember"("userId", "status");
PRAGMA foreign_keys=ON;
PRAGMA defer_foreign_keys=OFF;

-- CreateIndex
CREATE UNIQUE INDEX "Party_originPoolId_key" ON "Party"("originPoolId");

-- CreateIndex
CREATE INDEX "Party_endedAt_idx" ON "Party"("endedAt");

-- CreateIndex
CREATE INDEX "PartyMember_userId_status_idx" ON "PartyMember"("userId", "status");
