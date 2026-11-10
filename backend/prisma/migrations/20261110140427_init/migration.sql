-- CreateTable
CREATE TABLE "User" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "firebaseUid" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "photoUrl" TEXT,
    "bio" TEXT,
    "dateOfBirth" DATETIME,
    "budget" TEXT,
    "verificationStatus" TEXT NOT NULL DEFAULT 'UNVERIFIED',
    "lat" REAL,
    "lng" REAL,
    "radiusKm" REAL NOT NULL DEFAULT 5,
    "alertsEnabled" BOOLEAN NOT NULL DEFAULT true,
    "onboardedAt" DATETIME,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL
);

-- CreateTable
CREATE TABLE "UserFavouriteCategory" (
    "userId" TEXT NOT NULL,
    "category" TEXT NOT NULL,

    PRIMARY KEY ("userId", "category"),
    CONSTRAINT "UserFavouriteCategory_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "UserFavouriteBrand" (
    "userId" TEXT NOT NULL,
    "brand" TEXT NOT NULL,

    PRIMARY KEY ("userId", "brand"),
    CONSTRAINT "UserFavouriteBrand_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Venue" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "name" TEXT NOT NULL,
    "type" TEXT NOT NULL,
    "area" TEXT,
    "lat" REAL NOT NULL,
    "lng" REAL NOT NULL,
    "verified" BOOLEAN NOT NULL DEFAULT false,
    "createdById" TEXT,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,
    CONSTRAINT "Venue_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "User" ("id") ON DELETE SET NULL ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "VenuePrice" (
    "id" TEXT NOT NULL PRIMARY KEY,
    "venueId" TEXT NOT NULL,
    "drinkName" TEXT NOT NULL,
    "category" TEXT NOT NULL,
    "sizeMl" INTEGER NOT NULL,
    "priceMwk" INTEGER NOT NULL,
    "verified" BOOLEAN NOT NULL DEFAULT false,
    "createdById" TEXT,
    "confirmedAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,
    CONSTRAINT "VenuePrice_venueId_fkey" FOREIGN KEY ("venueId") REFERENCES "Venue" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "VenuePrice_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "User" ("id") ON DELETE SET NULL ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "PriceConfirmation" (
    "priceId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY ("priceId", "userId"),
    CONSTRAINT "PriceConfirmation_priceId_fkey" FOREIGN KEY ("priceId") REFERENCES "VenuePrice" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "PriceConfirmation_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Pool" (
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
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,
    CONSTRAINT "Pool_hostId_fkey" FOREIGN KEY ("hostId") REFERENCES "User" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Pool_venuePriceId_fkey" FOREIGN KEY ("venuePriceId") REFERENCES "VenuePrice" ("id") ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT "Pool_buyAtVenueId_fkey" FOREIGN KEY ("buyAtVenueId") REFERENCES "Venue" ("id") ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT "Pool_meetAtVenueId_fkey" FOREIGN KEY ("meetAtVenueId") REFERENCES "Venue" ("id") ON DELETE SET NULL ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "PoolMember" (
    "poolId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'MEMBER',
    "status" TEXT NOT NULL DEFAULT 'ACTIVE',
    "pledgeMwk" INTEGER NOT NULL,
    "leftLate" BOOLEAN NOT NULL DEFAULT false,
    "joinedAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "leftAt" DATETIME,
    "paidAt" DATETIME,
    "updatedAt" DATETIME NOT NULL,

    PRIMARY KEY ("poolId", "userId"),
    CONSTRAINT "PoolMember_poolId_fkey" FOREIGN KEY ("poolId") REFERENCES "Pool" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "PoolMember_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "PoolSkip" (
    "poolId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "skippedAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY ("poolId", "userId"),
    CONSTRAINT "PoolSkip_poolId_fkey" FOREIGN KEY ("poolId") REFERENCES "Pool" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "PoolSkip_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateTable
CREATE TABLE "Block" (
    "blockerId" TEXT NOT NULL,
    "blockedId" TEXT NOT NULL,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY ("blockerId", "blockedId"),
    CONSTRAINT "Block_blockerId_fkey" FOREIGN KEY ("blockerId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "Block_blockedId_fkey" FOREIGN KEY ("blockedId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateIndex
CREATE UNIQUE INDEX "User_firebaseUid_key" ON "User"("firebaseUid");

-- CreateIndex
CREATE INDEX "UserFavouriteCategory_category_idx" ON "UserFavouriteCategory"("category");

-- CreateIndex
CREATE INDEX "Venue_lat_lng_idx" ON "Venue"("lat", "lng");

-- CreateIndex
CREATE UNIQUE INDEX "VenuePrice_venueId_drinkName_sizeMl_key" ON "VenuePrice"("venueId", "drinkName", "sizeMl");

-- CreateIndex
CREATE INDEX "Pool_status_meetupAt_idx" ON "Pool"("status", "meetupAt");

-- CreateIndex
CREATE INDEX "Pool_lat_lng_idx" ON "Pool"("lat", "lng");

-- CreateIndex
CREATE INDEX "PoolMember_userId_status_idx" ON "PoolMember"("userId", "status");
